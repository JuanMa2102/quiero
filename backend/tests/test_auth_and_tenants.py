"""Pruebas de autenticación, multi-tenant por empresa, multi-tienda e invitaciones."""

from __future__ import annotations

from fastapi.testclient import TestClient

from app.core.rate_limit import rate_limiter


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def test_health_and_security_headers(client: TestClient) -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}
    assert resp.headers["x-content-type-options"] == "nosniff"
    assert resp.headers["x-frame-options"] == "DENY"


def test_register_company_and_create_multiple_stores(client: TestClient) -> None:
    reg = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "JuanMa",
            "password": "MiPasswordSegura#2026",
            "full_name": "Juan Manuel",
            "company_name": "Abarrotes El Sol",
            "initial_store_name": "Sucursal Centro",
            "initial_store_code": "cen-01",
        },
    )
    assert reg.status_code == 201, reg.text
    data = reg.json()
    assert data["user"]["username"] == "juanma"
    assert data["company"]["name"] == "Abarrotes El Sol"
    assert data["company"]["role"] == "owner"
    assert len(data["stores"]) == 1
    assert data["stores"][0]["code"] == "CEN-01"

    token = data["access_token"]
    second_store = client.post(
        "/api/v1/company/stores",
        headers=_auth_header(token),
        json={"name": "Sucursal Norte", "code": "nor-02", "address": "Av. Norte 12"},
    )
    assert second_store.status_code == 201, second_store.text
    assert second_store.json()["code"] == "NOR-02"

    me = client.get("/api/v1/auth/me", headers=_auth_header(token))
    assert me.status_code == 200
    assert len(me.json()["stores"]) == 2


def test_invite_flow_multi_store_and_isolation(client: TestClient) -> None:
    # Empresa A
    owner_a = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "owner_a",
            "password": "PasswordFuerteA1!",
            "full_name": "Dueño A",
            "company_name": "Empresa A",
            "initial_store_name": "Tienda A1",
            "initial_store_code": "A1",
        },
    ).json()
    token_a = owner_a["access_token"]
    store_a1_id = owner_a["stores"][0]["id"]

    store_a2 = client.post(
        "/api/v1/company/stores",
        headers=_auth_header(token_a),
        json={"name": "Tienda A2", "code": "A2"},
    ).json()
    store_a2_id = store_a2["id"]

    # Empresa B (otro tenant independiente)
    owner_b = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "owner_b",
            "password": "PasswordFuerteB1!",
            "full_name": "Dueño B",
            "company_name": "Empresa B",
            "initial_store_name": "Tienda B1",
            "initial_store_code": "B1",
        },
    ).json()
    token_b = owner_b["access_token"]

    # Owner A no puede invitar a una tienda de Empresa B
    bad_invite = client.post(
        "/api/v1/invitations",
        headers=_auth_header(token_a),
        json={
            "company_role": "staff",
            "store_role": "cashier",
            "store_ids": [owner_b["stores"][0]["id"]],
        },
    )
    assert bad_invite.status_code == 400

    # Owner A genera invitación para ambas tiendas (A1 y A2)
    inv_resp = client.post(
        "/api/v1/invitations",
        headers=_auth_header(token_a),
        json={
            "company_role": "staff",
            "store_role": "cashier",
            "store_ids": [store_a1_id, store_a2_id],
            "max_uses": 1,
            "expires_in_hours": 24,
        },
    )
    assert inv_resp.status_code == 201, inv_resp.text
    inv = inv_resp.json()
    invite_token = inv["invite_token"]

    # Preview público de la liga de invitación
    preview = client.get(f"/api/v1/invitations/{invite_token}/preview")
    assert preview.status_code == 200
    assert preview.json()["company_name"] == "Empresa A"
    assert len(preview.json()["stores"]) == 2

    # Usuario cajero se registra mediante la liga de invitación
    staff_reg = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": invite_token,
            "username": "cajero1",
            "password": "ClaveCajeroSuperSegura",
            "full_name": "Cajero Uno",
        },
    )
    assert staff_reg.status_code == 201, staff_reg.text
    staff_data = staff_reg.json()
    assert staff_data["company"]["id"] == owner_a["company"]["id"]
    assert {s["id"] for s in staff_data["stores"]} == {store_a1_id, store_a2_id}

    # Reutilizar la invitación de 1 solo uso falla
    reused = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": invite_token,
            "username": "cajero2",
            "password": "ClaveCajeroSuperSegura2",
            "full_name": "Cajero Dos",
        },
    )
    assert reused.status_code == 400

    # Empresa B no ve tiendas ni miembros de Empresa A
    stores_b = client.get("/api/v1/company/stores", headers=_auth_header(token_b)).json()
    assert [s["code"] for s in stores_b] == ["B1"]
    members_b = client.get(
        "/api/v1/company/members", headers=_auth_header(token_b)
    ).json()
    assert [m["username"] for m in members_b] == ["owner_b"]


def test_login_refresh_logout_and_member_removal_revokes_tokens(
    client: TestClient,
) -> None:
    owner = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "admin_sol",
            "password": "AdminPassword2026!",
            "full_name": "Admin Sol",
            "company_name": "Sol Comercial",
            "initial_store_name": "Matriz",
            "initial_store_code": "MAT-1",
        },
    ).json()
    owner_token = owner["access_token"]
    store_id = owner["stores"][0]["id"]

    inv = client.post(
        "/api/v1/invitations",
        headers=_auth_header(owner_token),
        json={"store_ids": [store_id], "max_uses": 1},
    ).json()

    staff = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv["invite_token"],
            "username": "vendedor1",
            "password": "VendedorPassword123",
            "full_name": "Vendedor Uno",
        },
    ).json()
    staff_id = staff["user"]["id"]

    # Login con credenciales válidas
    login_ok = client.post(
        "/api/v1/auth/login",
        json={"username": "vendedor1", "password": "VendedorPassword123"},
    )
    assert login_ok.status_code == 200
    tokens = login_ok.json()

    # Refresh rotation funciona una vez y el refresh anterior ya no sirve
    refreshed = client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert refreshed.status_code == 200
    new_tokens = refreshed.json()
    assert new_tokens["refresh_token"] != tokens["refresh_token"]

    reuse_attempt = client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert reuse_attempt.status_code == 401

    # Re-login para validar logout
    login_again = client.post(
        "/api/v1/auth/login",
        json={"username": "vendedor1", "password": "VendedorPassword123"},
    ).json()
    assert (
        client.post(
            "/api/v1/auth/logout",
            headers=_auth_header(login_again["access_token"]),
        ).status_code
        == 204
    )
    assert (
        client.get(
            "/api/v1/auth/me",
            headers=_auth_header(login_again["access_token"]),
        ).status_code
        == 401
    )

    # Login nuevo y posterior remoción del miembro por el owner -> invalida acceso inmediatamente
    active_session = client.post(
        "/api/v1/auth/login",
        json={"username": "vendedor1", "password": "VendedorPassword123"},
    ).json()
    del_resp = client.delete(
        f"/api/v1/company/members/{staff_id}",
        headers=_auth_header(owner_token),
    )
    assert del_resp.status_code == 204

    assert (
        client.get(
            "/api/v1/auth/me",
            headers=_auth_header(active_session["access_token"]),
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"username": "vendedor1", "password": "VendedorPassword123"},
        ).status_code
        == 403
    )


def test_weak_password_and_rate_limit(client: TestClient) -> None:
    weak = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "usuario_debil",
            "password": "123",
            "full_name": "Usuario",
            "company_name": "Mi Tienda",
            "initial_store_name": "Principal",
        },
    )
    assert weak.status_code == 422

    # Verifica respuesta 429 cuando excede el límite configurado
    rate_limiter.reset()
    for _ in range(100):
        client.post(
            "/api/v1/auth/login",
            json={"username": "nadie", "password": "incorrecta"},
        )
    blocked = client.post(
        "/api/v1/auth/login",
        json={"username": "nadie", "password": "incorrecta"},
    )
    assert blocked.status_code == 429


def test_assign_multiple_stores_rbac_and_revoke_invitation(client: TestClient) -> None:
    owner = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "jefe_tienda",
            "password": "ClaveJefeSegura2026!",
            "full_name": "Jefe Tienda",
            "company_name": "Grupo Comercio",
            "initial_store_name": "Sucursal 1",
            "initial_store_code": "S1",
        },
    ).json()
    owner_token = owner["access_token"]
    store_1 = owner["stores"][0]["id"]

    store_2 = client.post(
        "/api/v1/company/stores",
        headers=_auth_header(owner_token),
        json={"name": "Sucursal 2", "code": "S2"},
    ).json()["id"]

    # Invitación inicial solo a Sucursal 1
    inv_one = client.post(
        "/api/v1/invitations",
        headers=_auth_header(owner_token),
        json={"store_ids": [store_1], "max_uses": 2},
    ).json()

    staff = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv_one["invite_token"],
            "username": "operador1",
            "password": "OperadorPassword123!",
            "full_name": "Operador Uno",
        },
    ).json()
    staff_token = staff["access_token"]
    staff_id = staff["user"]["id"]
    assert [s["id"] for s in staff["stores"]] == [store_1]

    # Staff no puede crear tiendas ni invitaciones (403)
    assert (
        client.post(
            "/api/v1/company/stores",
            headers=_auth_header(staff_token),
            json={"name": "Sucursal Ilegal", "code": "S99"},
        ).status_code
        == 403
    )
    assert (
        client.post(
            "/api/v1/invitations",
            headers=_auth_header(staff_token),
            json={"store_ids": [store_1]},
        ).status_code
        == 403
    )

    # Owner asigna al operador también a Sucursal 2
    assigned = client.post(
        f"/api/v1/company/stores/{store_2}/members",
        headers=_auth_header(owner_token),
        json={"user_id": staff_id, "role": "manager"},
    )
    assert assigned.status_code == 200
    assert assigned.json()["role"] == "manager"

    staff_stores = client.get(
        "/api/v1/company/stores", headers=_auth_header(staff_token)
    ).json()
    assert {s["id"] for s in staff_stores} == {store_1, store_2}

    # Revocar invitación impide usarla
    revoke_resp = client.post(
        f"/api/v1/invitations/{inv_one['id']}/revoke",
        headers=_auth_header(owner_token),
    )
    assert revoke_resp.status_code == 204
    assert (
        client.get(f"/api/v1/invitations/{inv_one['invite_token']}/preview").status_code
        == 404
    )
    assert (
        client.post(
            "/api/v1/auth/register-invite",
            json={
                "invite_token": inv_one["invite_token"],
                "username": "operador2",
                "password": "OperadorPassword123!",
                "full_name": "Operador Dos",
            },
        ).status_code
        == 400
    )


def test_change_password_and_admin_recovery_code_flow(client: TestClient) -> None:
    rate_limiter.reset()
    owner_a = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "dueno_rec",
            "password": "ClaveInicial2026!",
            "full_name": "Dueño Recuperación",
            "company_name": "Abarrotes Central",
            "initial_store_name": "Matriz",
            "initial_store_code": "MAT",
        },
    ).json()
    owner_a_token = owner_a["access_token"]
    store_a = owner_a["stores"][0]["id"]

    owner_b = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "otro_dueno",
            "password": "ClaveOtraEmpresa2026!",
            "full_name": "Otro Dueño",
            "company_name": "Tienda Vecina",
            "initial_store_name": "Vecina",
            "initial_store_code": "VEC",
        },
    ).json()

    inv = client.post(
        "/api/v1/invitations",
        headers=_auth_header(owner_a_token),
        json={"store_ids": [store_a], "max_uses": 1},
    ).json()
    staff = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv["invite_token"],
            "username": "cajero_rec",
            "password": "CajeroPassword123!",
            "full_name": "Cajero Recuperación",
        },
    ).json()
    staff_id = staff["user"]["id"]
    staff_old_access = staff["access_token"]
    staff_old_refresh = staff["refresh_token"]

    # 1. Cambio de contraseña autenticado rechaza clave actual errónea o repetida
    bad_current = client.post(
        "/api/v1/auth/change-password",
        headers=_auth_header(staff_old_access),
        json={
            "current_password": "ClaveEquivocada!",
            "new_password": "NuevaPassword123!",
        },
    )
    assert bad_current.status_code == 401

    same_pwd = client.post(
        "/api/v1/auth/change-password",
        headers=_auth_header(staff_old_access),
        json={
            "current_password": "CajeroPassword123!",
            "new_password": "CajeroPassword123!",
        },
    )
    assert same_pwd.status_code == 400

    changed = client.post(
        "/api/v1/auth/change-password",
        headers=_auth_header(staff_old_access),
        json={
            "current_password": "CajeroPassword123!",
            "new_password": "CajeroPassword456!",
        },
    )
    assert changed.status_code == 200
    changed_data = changed.json()
    assert (
        client.get("/api/v1/auth/me", headers=_auth_header(staff_old_access)).status_code
        == 401
    )
    assert (
        client.get(
            "/api/v1/auth/me", headers=_auth_header(changed_data["access_token"])
        ).status_code
        == 200
    )

    # 2. Solo owner/admin de la misma empresa pueden emitir código temporal
    assert (
        client.post(
            f"/api/v1/company/members/{staff_id}/password-reset",
            headers=_auth_header(changed_data["access_token"]),
        ).status_code
        == 403
    )
    assert (
        client.post(
            f"/api/v1/company/members/{staff_id}/password-reset",
            headers=_auth_header(owner_b["access_token"]),
        ).status_code
        == 404
    )

    first_code_resp = client.post(
        f"/api/v1/company/members/{staff_id}/password-reset",
        headers=_auth_header(owner_a_token),
    )
    assert first_code_resp.status_code == 201
    first_code = first_code_resp.json()["reset_code"]

    # Emitir un segundo código revoca automáticamente el primero
    second_code_resp = client.post(
        f"/api/v1/company/members/{staff_id}/password-reset",
        headers=_auth_header(owner_a_token),
    )
    assert second_code_resp.status_code == 201
    second_code = second_code_resp.json()["reset_code"]
    assert second_code != first_code

    assert (
        client.post(
            "/api/v1/auth/reset-password-with-code",
            json={
                "username": "cajero_rec",
                "reset_code": first_code,
                "new_password": "OtraClaveNueva2026!",
            },
        ).status_code
        == 400
    )

    # El código válido (aceptando minúsculas y sin guion) restablece, revoca sesión previa y autentica
    compact_code = second_code.replace("-", "").lower()
    reset_ok = client.post(
        "/api/v1/auth/reset-password-with-code",
        json={
            "username": "cajero_rec",
            "reset_code": compact_code,
            "new_password": "ClaveFinalRecuperada99!",
        },
    )
    assert reset_ok.status_code == 200
    reset_data = reset_ok.json()
    assert (
        client.get(
            "/api/v1/auth/me", headers=_auth_header(changed_data["access_token"])
        ).status_code
        == 401
    )
    assert (
        client.get(
            "/api/v1/auth/me", headers=_auth_header(reset_data["access_token"])
        ).status_code
        == 200
    )

    # No se puede reutilizar el código
    assert (
        client.post(
            "/api/v1/auth/reset-password-with-code",
            json={
                "username": "cajero_rec",
                "reset_code": second_code,
                "new_password": "ReusoInvalido2026!",
            },
        ).status_code
        == 400
    )

    # Login con nueva contraseña funciona; contraseña vieja rechazada
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"username": "cajero_rec", "password": "CajeroPassword456!"},
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"username": "cajero_rec", "password": "ClaveFinalRecuperada99!"},
        ).status_code
        == 200
    )

    # 5 intentos fallidos invalidan el código activo
    third_code = client.post(
        f"/api/v1/company/members/{staff_id}/password-reset",
        headers=_auth_header(owner_a_token),
    ).json()["reset_code"]
    for _ in range(5):
        assert (
            client.post(
                "/api/v1/auth/reset-password-with-code",
                json={
                    "username": "cajero_rec",
                    "reset_code": "ZZZZ-ZZZZ",
                    "new_password": "OtroIntentoPassword12!",
                },
            ).status_code
            == 400
        )
    assert (
        client.post(
            "/api/v1/auth/reset-password-with-code",
            json={
                "username": "cajero_rec",
                "reset_code": third_code,
                "new_password": "OtroIntentoPassword12!",
            },
        ).status_code
        == 400
    )

    # Un código emitido antes de eliminar al miembro se revoca y no puede usarse tras eliminarlo
    fourth_code = client.post(
        f"/api/v1/company/members/{staff_id}/password-reset",
        headers=_auth_header(owner_a_token),
    ).json()["reset_code"]
    assert (
        client.delete(
            f"/api/v1/company/members/{staff_id}",
            headers=_auth_header(owner_a_token),
        ).status_code
        == 204
    )
    assert (
        client.post(
            "/api/v1/auth/reset-password-with-code",
            json={
                "username": "cajero_rec",
                "reset_code": fourth_code,
                "new_password": "ClaveTrasEliminar2026!",
            },
        ).status_code
        == 400
    )

