"""Pruebas de sincronización offline/online de ventas e integridad de inventario."""

from __future__ import annotations

import uuid

from fastapi.testclient import TestClient


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _setup_store_with_products(client: TestClient) -> dict[str, str]:
    owner = client.post(
        "/api/v1/auth/register-company",
        json={
            "username": "dueno_ventas",
            "password": "ClaveSeguraVentas#1",
            "full_name": "Dueño Ventas",
            "company_name": "Abarrotes El Sur",
            "initial_store_name": "Sucursal Centro",
            "initial_store_code": "CTR",
        },
    ).json()
    token = owner["access_token"]
    store_1 = owner["stores"][0]["id"]
    store_2 = client.post(
        "/api/v1/company/stores",
        headers=_auth_header(token),
        json={"name": "Sucursal Norte", "code": "NTE"},
    ).json()["id"]

    maiz = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Bulto de Maíz Blanco",
            "sku": "MZ-100",
            "unit": "bulto",
            "quantity_scale": 1,
            "sale_price_cents": 15600,
            "cost_price_cents": 12000,
            "initial_stock_qty": 50,
        },
    ).json()

    frijol = client.post(
        f"/api/v1/stores/{store_1}/products",
        headers=_auth_header(token),
        json={
            "name": "Frijol Peruano",
            "sku": "FRJ-KG",
            "unit": "kg",
            "quantity_scale": 1000,
            "sale_price_cents": 4205,
            "initial_stock_qty": 1500,
        },
    ).json()

    return {
        "token": token,
        "store_1": store_1,
        "store_2": store_2,
        "maiz_id": maiz["id"],
        "frijol_id": frijol["id"],
    }


def test_sales_sync_push_deducts_stock_and_is_idempotent(client: TestClient) -> None:
    ctx = _setup_store_with_products(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]
    maiz_id = ctx["maiz_id"]

    sale_id = str(uuid.uuid4())
    item_id = str(uuid.uuid4())
    op_id = f"sale-{uuid.uuid4()}"

    push_payload = {
        "mutations": [
            {
                "operation_id": op_id,
                "entity_type": "sale_create",
                "entity_id": sale_id,
                "payload": {
                    "folio": "V-20261203-A1B2C3",
                    "total_cents": 46800,
                    "notes": "Compra Don Pedro",
                    "items": [
                        {
                            "id": item_id,
                            "product_id": maiz_id,
                            "product_name_snapshot": "Bulto de Maíz Blanco",
                            "sku_snapshot": "MZ-100",
                            "unit_snapshot": "bulto",
                            "quantity": 3,
                            "quantity_scale": 1,
                            "unit_price_cents": 15600,
                            "unit_cost_cents": 12000,
                            "subtotal_cents": 46800,
                        }
                    ],
                },
            }
        ]
    }

    push_1 = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(token),
        json=push_payload,
    )
    assert push_1.status_code == 200, push_1.text
    res_1 = push_1.json()["results"][0]
    assert res_1["status"] == "applied"
    assert res_1["sale"]["folio"] == "V-20261203-A1B2C3"
    assert res_1["sale"]["payment_method"] == "cash"
    assert res_1["sale"]["created_by_user_name"] == "Dueño Ventas"
    assert res_1["sale"]["total_cents"] == 46800
    assert res_1["sale"]["notes"] == "Compra Don Pedro"
    assert len(res_1["sale"]["items"]) == 1
    assert res_1["products"][0]["stock_qty"] == 47
    assert res_1["products"][0]["needs_stock_review"] is False

    # Reintento idempotente con mismo operation_id no vuelve a descontar stock
    push_2 = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(token),
        json=push_payload,
    )
    assert push_2.status_code == 200, push_2.text
    res_2 = push_2.json()["results"][0]
    assert res_2["status"] == "duplicate"
    assert res_2["products"][0]["stock_qty"] == 47

    sales_list = client.get(
        f"/api/v1/stores/{store_1}/sales",
        headers=_auth_header(token),
    )
    assert sales_list.status_code == 200
    assert len(sales_list.json()) == 1
    assert sales_list.json()[0]["created_by_user_name"] == "Dueño Ventas"


def test_sales_sync_fractional_kg_and_negative_stock_review(
    client: TestClient,
) -> None:
    ctx = _setup_store_with_products(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]
    frijol_id = ctx["frijol_id"]

    pull_before = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(token),
    ).json()
    checkpoint = pull_before["server_time"]

    # Venta 1: 1.250 kg * 4205 = 5256250 -> half-up 5256 centavos
    sale_1_res = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "sale_create",
                    "entity_id": str(uuid.uuid4()),
                    "payload": {
                        "folio": "V-20261203-000001",
                        "total_cents": 5256,
                        "items": [
                            {
                                "id": str(uuid.uuid4()),
                                "product_id": frijol_id,
                                "product_name_snapshot": "Frijol Peruano",
                                "sku_snapshot": "FRJ-KG",
                                "unit_snapshot": "kg",
                                "quantity": 1250,
                                "quantity_scale": 1000,
                                "unit_price_cents": 4205,
                                "subtotal_cents": 5256,
                            }
                        ],
                    },
                }
            ]
        },
    )
    assert sale_1_res.status_code == 200, sale_1_res.text
    assert sale_1_res.json()["results"][0]["status"] == "applied"
    assert sale_1_res.json()["results"][0]["products"][0]["stock_qty"] == 250

    # Venta 2 desde otro dispositivo offline (1.000 kg): deja saldo -750 y activa needs_stock_review
    sale_2_res = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "sale_create",
                    "entity_id": str(uuid.uuid4()),
                    "payload": {
                        "folio": "V-20261203-000001",
                        "total_cents": 4205,
                        "items": [
                            {
                                "id": str(uuid.uuid4()),
                                "product_id": frijol_id,
                                "product_name_snapshot": "Frijol Peruano",
                                "sku_snapshot": "FRJ-KG",
                                "unit_snapshot": "kg",
                                "quantity": 1000,
                                "quantity_scale": 1000,
                                "unit_price_cents": 4205,
                                "subtotal_cents": 4205,
                            }
                        ],
                    },
                }
            ]
        },
    )
    assert sale_2_res.status_code == 200, sale_2_res.text
    r2 = sale_2_res.json()["results"][0]
    assert r2["status"] == "applied"
    assert r2["sale"]["folio"] != "V-20261203-000001"
    assert r2["products"][0]["stock_qty"] == -750
    assert r2["products"][0]["needs_stock_review"] is True

    # Pull incremental refleja saldo negativo y bandera needs_stock_review
    pull_after = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(token),
        params={"since": checkpoint},
    ).json()
    frijol_after = [p for p in pull_after["products"] if p["id"] == frijol_id][0]
    assert frijol_after["stock_qty"] == -750
    assert frijol_after["needs_stock_review"] is True


def test_sales_sync_rejects_bad_totals_and_cross_store(client: TestClient) -> None:
    ctx = _setup_store_with_products(client)
    token = ctx["token"]
    store_1 = ctx["store_1"]
    store_2 = ctx["store_2"]
    maiz_id = ctx["maiz_id"]

    # Subtotal adulterado es rechazado sin modificar stock
    bad_push = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "sale_create",
                    "entity_id": str(uuid.uuid4()),
                    "payload": {
                        "folio": "V-BAD-01",
                        "total_cents": 100,
                        "items": [
                            {
                                "id": str(uuid.uuid4()),
                                "product_id": maiz_id,
                                "product_name_snapshot": "Bulto de Maíz Blanco",
                                "sku_snapshot": "MZ-100",
                                "unit_snapshot": "bulto",
                                "quantity": 1,
                                "quantity_scale": 1,
                                "unit_price_cents": 15600,
                                "subtotal_cents": 100,
                            }
                        ],
                    },
                }
            ]
        },
    )
    assert bad_push.status_code == 200
    assert bad_push.json()["results"][0]["status"] == "rejected"

    # Producto de Tienda 1 no puede venderse en Tienda 2
    cross_store = client.post(
        f"/api/v1/stores/{store_2}/sync/push",
        headers=_auth_header(token),
        json={
            "mutations": [
                {
                    "operation_id": f"op-{uuid.uuid4()}",
                    "entity_type": "sale_create",
                    "entity_id": str(uuid.uuid4()),
                    "payload": {
                        "folio": "V-CROSS-01",
                        "total_cents": 15600,
                        "items": [
                            {
                                "id": str(uuid.uuid4()),
                                "product_id": maiz_id,
                                "product_name_snapshot": "Bulto de Maíz Blanco",
                                "sku_snapshot": "MZ-100",
                                "unit_snapshot": "bulto",
                                "quantity": 1,
                                "quantity_scale": 1,
                                "unit_price_cents": 15600,
                                "subtotal_cents": 15600,
                            }
                        ],
                    },
                }
            ]
        },
    )
    assert cross_store.status_code == 200
    assert cross_store.json()["results"][0]["status"] == "rejected"


def test_sales_sync_across_company_members_and_incremental_pull(
    client: TestClient,
) -> None:
    ctx = _setup_store_with_products(client)
    owner_token = ctx["token"]
    store_1 = ctx["store_1"]
    maiz_id = ctx["maiz_id"]

    # Invitar a un cajero a la misma tienda de la empresa
    inv = client.post(
        "/api/v1/invitations",
        headers=_auth_header(owner_token),
        json={"store_ids": [store_1], "max_uses": 1},
    ).json()
    staff = client.post(
        "/api/v1/auth/register-invite",
        json={
            "invite_token": inv["invite_token"],
            "username": "cajero_empresa",
            "password": "ClaveCajeroEmpresa#1",
            "full_name": "Cajero Empresa",
        },
    ).json()
    staff_token = staff["access_token"]

    # El dueño ya tenía un checkpoint previo antes de existir ventas
    owner_pull_1 = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(owner_token),
    ).json()
    owner_checkpoint = owner_pull_1["server_time"]
    assert owner_pull_1["sales"] == []

    # El cajero registra una venta offline y la sincroniza
    sale_id = str(uuid.uuid4())
    item_id = str(uuid.uuid4())
    staff_push = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(staff_token),
        json={
            "mutations": [
                {
                    "operation_id": f"sale-{uuid.uuid4()}",
                    "entity_type": "sale_create",
                    "entity_id": sale_id,
                    "payload": {
                        "folio": "V-20261205-CAJ001",
                        "payment_method": "card",
                        "total_cents": 31200,
                        "items": [
                            {
                                "id": item_id,
                                "product_id": maiz_id,
                                "product_name_snapshot": "Bulto de Maíz Blanco",
                                "sku_snapshot": "MZ-100",
                                "unit_snapshot": "bulto",
                                "quantity": 2,
                                "quantity_scale": 1,
                                "unit_price_cents": 15600,
                                "subtotal_cents": 31200,
                            }
                        ],
                    },
                }
            ]
        },
    )
    assert staff_push.status_code == 200
    assert staff_push.json()["results"][0]["status"] == "applied"
    assert staff_push.json()["results"][0]["sale"]["payment_method"] == "card"
    assert staff_push.json()["results"][0]["sale"]["created_by_user_name"] == "Cajero Empresa"

    # El dueño sincroniza y recibe tanto el stock actualizado como la venta del cajero
    owner_pull_2 = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(owner_token),
        params={"since": owner_checkpoint, "include_all_sales": "true"},
    ).json()
    assert [s["id"] for s in owner_pull_2["sales"]] == [sale_id]
    assert owner_pull_2["sales"][0]["folio"] == "V-20261205-CAJ001"
    assert owner_pull_2["sales"][0]["payment_method"] == "card"
    assert owner_pull_2["sales"][0]["created_by_user_name"] == "Cajero Empresa"
    assert [p["stock_qty"] for p in owner_pull_2["products"] if p["id"] == maiz_id] == [48]
    sales_checkpoint = owner_pull_2["server_time"]

    # El cajero agrega nota posterior y luego cancela la venta
    note_and_cancel = client.post(
        f"/api/v1/stores/{store_1}/sync/push",
        headers=_auth_header(staff_token),
        json={
            "mutations": [
                {
                    "operation_id": str(uuid.uuid4()),
                    "entity_type": "sale_note",
                    "entity_id": sale_id,
                    "payload": {
                        "content": "Cliente pidió cambio",
                        "created_at": "2026-12-05T06:00:00Z",
                    },
                },
                {
                    "operation_id": str(uuid.uuid4()),
                    "entity_type": "sale_cancel",
                    "entity_id": sale_id,
                    "payload": {
                        "content": "Devolución total",
                        "created_at": "2026-12-05T06:05:00Z",
                    },
                },
            ]
        },
    )
    assert note_and_cancel.status_code == 200
    assert [r["status"] for r in note_and_cancel.json()["results"]] == [
        "applied",
        "applied",
    ]

    # El dueño recibe la nota posterior y el estado cancelado en el pull incremental
    owner_pull_3 = client.get(
        f"/api/v1/stores/{store_1}/sync/pull",
        headers=_auth_header(owner_token),
        params={"since": sales_checkpoint, "sales_since": sales_checkpoint},
    ).json()
    assert len(owner_pull_3["sales"]) == 1
    synced_sale = owner_pull_3["sales"][0]
    assert synced_sale["status"] == "cancelled"
    assert synced_sale["cancellation_reason"] == "Devolución total"
    assert [n["content"] for n in synced_sale["later_notes"]] == [
        "Cliente pidió cambio"
    ]
    assert [p["stock_qty"] for p in owner_pull_3["products"] if p["id"] == maiz_id] == [50]


