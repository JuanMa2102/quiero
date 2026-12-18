"""Pruebas de catálogo por tienda, reglas de integridad y sincronización offline/online."""

from __future__ import annotations

import uuid

from fastapi.testclient import TestClient


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _setup_owner_with_two_stores(client: TestClient) -> dict[str, str]:
    owner = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "dueno_catalogo",
            "password": "ClaveSeguraCatalogo#1",
            "full_name": "Dueño Catálogo",
            "company_name": "Abarrotes La Palma",
            "initial_store_name": "Tienda 1",
            "initial_store_code": "T1",
        },
    ).json()
    token = owner["access_token"]
    store_1 = owner["stores"][0]["id"]
    store_2 = client.post(
        "/api/v1/company/stores",
        headers=_auth_header(token),
        json={"name": "Tienda 2", "code": "T2"},
    ).json()["id"]
    return {
        "token": token,
        "store_1": store_1,
        "store_2": store_2,
        "company_id": owner["company"]["id"],
    }


def test_restock_sync_adds_quantity_once_per_operation(client: TestClient) -> None:
    ctx = _setup_owner_with_two_stores(client)
    headers = _auth_header(ctx["token"])
    store_path = f'/api/v1/stores/{ctx["store_1"]}'
    created = client.post(
        f"{store_path}/products",
        headers=headers,
        json={
            "name": "Maíz",
            "sku": "MZ-100",
            "unit": "kg",
            "quantity_scale": 1000,
            "sale_price_cents": 1000,
            "initial_stock_qty": 2000,
        },
    )
    assert created.status_code == 201, created.text
    product_id = created.json()["id"]
    entry = {
        "operation_id": str(uuid.uuid4()),
        "entity_type": "product_restock",
        "entity_id": product_id,
        "payload": {"quantity": 1500, "quantity_scale": 1000},
    }
    second_entry = {**entry, "operation_id": str(uuid.uuid4())}
    invalid_entry = {
        **entry,
        "operation_id": str(uuid.uuid4()),
        "payload": {"quantity": 0, "quantity_scale": 1000},
    }
    response = client.post(
        f"{store_path}/sync/push",
        headers=headers,
        json={"mutations": [entry, second_entry, entry, invalid_entry]},
    )
    assert response.status_code == 200, response.text
    results = response.json()["results"]
    assert [r["status"] for r in results] == ["applied", "applied", "duplicate", "rejected"]
    assert [r["product"]["stock_qty"] for r in results[:3]] == [3500, 5000, 5000]


def test_categories_and_products_crud_search_and_store_isolation(
    client: TestClient,
) -> None:
    ctx = _setup_owner_with_two_stores(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]
    store_2 = ctx["store_2"]

    # Categoría en Tienda 1
    cat_resp = client.post(
        f"/api/v1/stores/{store_1}/categories",
        headers=_auth_header(token),
        json={"name": "Granos y Semillas"},
    )
    assert cat_resp.status_code == 201, cat_resp.text
    cat_id = cat_resp.json()["id"]

    # Producto sin código de barras (MZ-100) con stock inicial
    maiz_resp = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "category_id": cat_id,
            "name": "Bulto de Maíz Blanco",
            "sku": " mz-100 ",
            "unit": "bulto",
            "quantity_scale": 1,
            "sale_price_cents": 15600,
            "cost_price_cents": 12000,
            "initial_stock_qty": 50,
            "min_stock_qty": 5,
        },
    )
    assert maiz_resp.status_code == 201, maiz_resp.text
    maiz = maiz_resp.json()
    assert maiz["sku"] == "MZ-100"
    assert maiz["barcode"] is None
    assert maiz["stock_qty"] == 50

    # Producto con código de barras con ceros iniciales en Tienda 1
    leche_resp = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Leche Entera 1L",
            "sku": "lec-01",
            "barcode": " 00750105530001 ",
            "unit": "pieza",
            "quantity_scale": 1,
            "sale_price_cents": 2850,
            "initial_stock_qty": 0,
        },
    )
    assert leche_resp.status_code == 201, leche_resp.text
    leche = leche_resp.json()
    assert leche["sku"] == "LEC-01"
    assert leche["barcode"] == "00750105530001"

    # Búsqueda case-insensitive por nombre, SKU y código de barras
    by_sku = client.get(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        params={"q": "mz-100"},
    )
    assert by_sku.status_code == 200
    assert [p["id"] for p in by_sku.json()] == [maiz["id"]]

    by_barcode = client.get(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        params={"q": "0075010553"},
    )
    assert [p["id"] for p in by_barcode.json()] == [leche["id"]]

    # El mismo SKU puede existir en Tienda 2 porque el catálogo es independiente por tienda
    maiz_t2 = client.post(
        f"/api/v1/stores/{store_2}/products",
        headers=_auth_header(token),
        json={
            "name": "Bulto de Maíz Tienda 2",
            "sku": "MZ-100",
            "unit": "bulto",
            "quantity_scale": 1,
            "sale_price_cents": 16200,
        },
    )
    assert maiz_t2.status_code == 201

    # No se puede cambiar unidad/escala de un producto con movimiento histórico (stock inicial)
    bad_unit = client.patch(
        f"/api/v1/stores/{store_1}/products/{maiz['id']}",
        headers=_auth_header(token),
        json={"unit": "kg", "quantity_scale": 1000},
    )
    assert bad_unit.status_code == 400

    # Desactivación lógica conserva el registro cuando se consulta include_inactive=true
    deact = client.post(
        f"/api/v1/stores/{store_1}/products/{leche['id']}/deactivate",
        headers=_auth_header(token),
    )
    assert deact.status_code == 200
    assert deact.json()["is_active"] is False

    active_only = client.get(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
    ).json()
    assert [p["id"] for p in active_only] == [maiz["id"]]

    with_inactive = client.get(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        params={"include_inactive": "true"},
    ).json()
    assert len(with_inactive) == 2

    # Soft delete de categoría desasocia productos de forma segura
    del_cat = client.delete(
        f"/api/v1/stores/{store_1}/categories/{cat_id}",
        headers=_auth_header(token),
    )
    assert del_cat.status_code == 200
    assert del_cat.json()["deleted_at"] is not None

    refreshed_maiz = client.get(
        f"/api/v1/stores/{store_1}/products/{maiz['id']}",
        headers=_auth_header(token),
    ).json()
    assert refreshed_maiz["category_id"] is None


def test_sku_and_barcode_uniqueness_and_anti_ambiguity(client: TestClient) -> None:
    ctx = _setup_owner_with_two_stores(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]

    first = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Refresco 600ml",
            "sku": "REF-600",
            "barcode": "7501055300001",
            "unit": "pieza",
            "sale_price_cents": 1800,
        },
    )
    assert first.status_code == 201

    # SKU duplicado
    dup_sku = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Otro",
            "sku": "ref-600",
            "unit": "pieza",
            "sale_price_cents": 1000,
        },
    )
    assert dup_sku.status_code == 409

    # Barcode duplicado
    dup_barcode = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Otro 2",
            "sku": "OTR-02",
            "barcode": "7501055300001",
            "unit": "pieza",
            "sale_price_cents": 1000,
        },
    )
    assert dup_barcode.status_code == 409

    # Ambigüedad: SKU nuevo igual al barcode de otro producto
    ambig_1 = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Ambiguo 1",
            "sku": "7501055300001",
            "unit": "pieza",
            "sale_price_cents": 1000,
        },
    )
    assert ambig_1.status_code == 409

    # Ambigüedad: Barcode nuevo igual al SKU de otro producto
    ambig_2 = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Ambiguo 2",
            "sku": "OTR-03",
            "barcode": "REF-600",
            "unit": "pieza",
            "sale_price_cents": 1000,
        },
    )
    assert ambig_2.status_code == 409


def test_sync_push_idempotency_conflict_and_pull_delta(client: TestClient) -> None:
    ctx = _setup_owner_with_two_stores(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]
    store_2 = ctx["store_2"]

    # Invitar un cajero únicamente a Tienda 1
    inv = client.post(
        "/api/v1/invitations",
        headers=_auth_header(token),
        json={"store_ids": [store_1], "max_uses": 1},
    ).json()
    staff = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv["invite_token"],
            "username": "cajero_sync",
            "password": "PasswordSync123!",
            "full_name": "Cajero Sync",
        },
    ).json()
    staff_token = staff["access_token"]

    # Cajero de Tienda 1 NO puede sincronizar Tienda 2
    forbidden = client.get(
        f"/api/v1/stores/{store_2}/sync/pull",
        headers=_auth_header(staff_token),
    )
    assert forbidden.status_code == 403

    cat_id = str(uuid.uuid4())
    prod_id = str(uuid.uuid4())
    op_cat = f"op-{uuid.uuid4()}"
    op_prod = f"op-{uuid.uuid4()}"

    push_payload = {
        "mutations": [
            {
                "operation_id": op_cat,
                "entity_type": "category_create",
                "entity_id": cat_id,
                "payload": {"name": "Abarrotes"},
            },
            {
                "operation_id": op_prod,
                "entity_type": "product_create",
                "entity_id": prod_id,
                "payload": {
                    "category_id": cat_id,
                    "name": "Frijol Negro 1kg",
                    "sku": "FRJ-1KG",
                    "unit": "kg",
                    "quantity_scale": 1000,
                    "sale_price_cents": 4200,
                    "initial_stock_qty": 25000,
                },
            },
        ]
    }

    push_1 = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(staff_token),
        json=push_payload,
    )
    assert push_1.status_code == 200, push_1.text
    res_1 = push_1.json()["results"]
    assert [r["status"] for r in res_1] == ["applied", "applied"]
    assert res_1[1]["product"]["stock_qty"] == 25000

    # Reintentar exactamente las mismas operaciones (idempotente) -> status duplicate
    push_2 = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(staff_token),
        json=push_payload,
    )
    assert push_2.status_code == 200
    res_2 = push_2.json()["results"]
    assert [r["status"] for r in res_2] == ["duplicate", "duplicate"]

    # Pull completo devuelve la categoría y producto creados
    pull_all = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(token),
    )
    assert pull_all.status_code == 200
    pull_data = pull_all.json()
    assert len(pull_data["categories"]) == 1
    assert len(pull_data["products"]) == 1
    checkpoint = pull_data["server_time"]

    # Actualización desde el dueño sube versión a 2
    upd = client.patch(
        f"/api/v1/stores/{store_1}/products/{prod_id}",
        headers=_auth_header(token),
        json={"sale_price_cents": 4500},
    )
    assert upd.status_code == 200
    assert upd.json()["version"] == 2

    # Otro dispositivo intenta push con expected_version=1 desactualizado -> conflict
    stale_push = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(staff_token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "product_update",
                    "entity_id": prod_id,
                    "payload": {
                        "sale_price_cents": 4300,
                        "expected_version": 1,
                    },
                }
            ]
        },
    )
    assert stale_push.status_code == 200
    stale_res = stale_push.json()["results"][0]
    assert stale_res["status"] == "conflict"
    assert stale_res["product"]["version"] == 2
    assert stale_res["product"]["sale_price_cents"] == 4500

    # Pull incremental con since=checkpoint trae solo el producto modificado, no la categoría intacta
    pull_delta = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(staff_token),
        params={"since": checkpoint},
    )
    assert pull_delta.status_code == 200
    delta_data = pull_delta.json()
    assert len(delta_data["categories"]) == 0
    assert [p["id"] for p in delta_data["products"]] == [prod_id]


def test_quick_sale_sync_shares_sections_and_products_but_isolates_favorites_by_user(
    client: TestClient,
) -> None:
    ctx = _setup_owner_with_two_stores(client)
    owner_token = ctx["token"]
    store_1 = ctx["store_1"]

    inv = client.post(
        "/api/v1/invitations",
        headers=_auth_header(owner_token),
        json={"store_ids": [store_1], "max_uses": 1},
    ).json()
    cashier = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv["invite_token"],
            "username": "cajero_fav",
            "password": "PasswordFav123!",
            "full_name": "Cajero Fav",
        },
    ).json()
    cashier_token = cashier["access_token"]
    owner_id = client.get("/api/v1/auth/me", headers=_auth_header(owner_token)).json()["user"]["id"]
    cashier_id = cashier["user"]["id"]

    sec_id = str(uuid.uuid4())
    prod_a = str(uuid.uuid4())
    prod_b = str(uuid.uuid4())

    # Owner crea sección con emoji, dos productos, configura Venta rápida y marca prod_a como favorito
    push_owner = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(owner_token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "quick_sale_section_create",
                    "entity_id": sec_id,
                    "payload": {"name": "Dulces", "icon_emoji": "🍬", "sort_order": 0},
                },
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "product_create",
                    "entity_id": prod_a,
                    "payload": {
                        "name": "Chicle",
                        "sku": "CH-1",
                        "unit": "pieza",
                        "quantity_scale": 1,
                        "sale_price_cents": 100,
                        "initial_stock_qty": 20,
                    },
                },
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "product_create",
                    "entity_id": prod_b,
                    "payload": {
                        "name": "Mazapán",
                        "sku": "MZ-1",
                        "unit": "pieza",
                        "quantity_scale": 1,
                        "sale_price_cents": 500,
                        "initial_stock_qty": 20,
                    },
                },
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "quick_sale_product_set",
                    "entity_id": prod_a,
                    "payload": {"is_quick_sale": True, "section_id": sec_id},
                },
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "quick_sale_favorite_set",
                    "entity_id": prod_a,
                    "payload": {
                        "user_id": owner_id,
                        "is_favorite": True,
                        "applied_count": 3,
                    },
                },
            ]
        },
    )
    assert push_owner.status_code == 200, push_owner.text
    assert [r["status"] for r in push_owner.json()["results"]] == ["applied"] * 5

    # Cajero hace pull: recibe la sección Dulces 🍬 y configuración de Venta rápida, pero NO los favoritos del owner
    pull_cashier = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(cashier_token),
    )
    assert pull_cashier.status_code == 200
    data_cashier = pull_cashier.json()
    assert len(data_cashier["quick_sale_sections"]) == 1
    assert data_cashier["quick_sale_sections"][0]["name"] == "Dulces"
    assert data_cashier["quick_sale_sections"][0]["icon_emoji"] == "🍬"
    assert len(data_cashier["quick_sale_products"]) == 1
    assert data_cashier["quick_sale_products"][0]["product_id"] == prod_a
    assert data_cashier["quick_sale_products"][0]["is_quick_sale"] is True
    assert data_cashier["quick_sale_products"][0]["section_id"] == sec_id
    assert data_cashier["quick_sale_user_favorites"] == []

    # Cajero marca prod_b como SU favorito
    push_cashier = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(cashier_token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "quick_sale_favorite_set",
                    "entity_id": prod_b,
                    "payload": {"user_id": cashier_id, "is_favorite": True},
                }
            ]
        },
    )
    assert push_cashier.status_code == 200
    assert push_cashier.json()["results"][0]["status"] == "applied"

    # Owner hace pull y solo ve su propio favorito (prod_a), mientras cajero solo ve prod_b
    pull_owner = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(owner_token),
    ).json()
    assert [f["product_id"] for f in pull_owner["quick_sale_user_favorites"]] == [prod_a]

    pull_cashier_2 = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(cashier_token),
    ).json()
    assert [f["product_id"] for f in pull_cashier_2["quick_sale_user_favorites"]] == [prod_b]

    # Eliminar la sección sincroniza soft-delete y limpia section_id en quick_sale_products
    del_push = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(owner_token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "quick_sale_section_delete",
                    "entity_id": sec_id,
                    "payload": {},
                }
            ]
        },
    )
    assert del_push.status_code == 200
    assert del_push.json()["results"][0]["quick_sale_section"]["deleted_at"] is not None

    pull_cashier_3 = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(cashier_token),
    ).json()
    assert pull_cashier_3["quick_sale_sections"][0]["deleted_at"] is not None
    assert pull_cashier_3["quick_sale_products"][0]["section_id"] is None

