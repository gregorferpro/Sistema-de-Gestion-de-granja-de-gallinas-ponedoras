from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from apps.clients.models import Client
from apps.inventory.models import EggInventory
from apps.orders.models import Order, OrderDetail
from apps.sales.models import Sale


class OrderTests(APITestCase):
    def test_client_can_create_order(self):
        user = get_user_model().objects.create_user(
            username="cliente",
            email="cliente@test.com",
            password="cliente123",
            role="CLIENT",
        )
        client = Client.objects.create(name="Cliente Test", user=user)
        EggInventory.objects.create(
            categoria_huevo="FIRST",
            current_stock=300,
            minimum_stock=10,
            price_per_maple="32.00",
            price_per_package="320.00",
            is_active=True,
        )
        self.client.force_authenticate(user=user)

        response = self.client.post(
            "/api/orders/",
            {
                "cliente_id": client.id,
                "metodo_pago": "CASH",
                "ubicacion_entrega": {"direccion": "Av. Siempre Viva", "referencia": "Porton azul"},
                "detalle_pedido": [{"categoria_huevo": "FIRST", "tipo_unidad": "MAPLE", "cantidad": 1}],
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data["total"], "32.00")

    def _create_pending_order(self):
        user = get_user_model().objects.create_user(
            username="cliente_order",
            email="cliente_order@test.com",
            password="cliente123",
            role="CLIENT",
        )
        client = Client.objects.create(name="Cliente Order", user=user)
        EggInventory.objects.create(
            categoria_huevo="FIRST",
            current_stock=300,
            minimum_stock=10,
            price_per_maple="32.00",
            price_per_package="320.00",
            is_active=True,
        )
        order = Order.objects.create(
            client=client,
            payment_method="CASH",
            status=Order.Status.PENDING,
            total="32.00",
        )
        OrderDetail.objects.create(
            order=order,
            egg_category="FIRST",
            unit_type=OrderDetail.UnitType.MAPLE,
            quantity=1,
            unit_price="32.00",
        )
        return order

    def test_cancel_requires_comment(self):
        admin = get_user_model().objects.create_user(
            username="admin_cancel",
            email="admin_cancel@test.com",
            password="admin123",
            role="SUPERUSER",
        )
        order = self._create_pending_order()
        self.client.force_authenticate(user=admin)

        response = self.client.post(f"/api/orders/{order.id}/cancel/", {}, format="json")

        self.assertEqual(response.status_code, 400)
        self.assertIn("comentario", response.data.get("detail", "").lower())

    def test_deliver_creates_sale_with_state_flow(self):
        admin = get_user_model().objects.create_user(
            username="admin_deliver",
            email="admin_deliver@test.com",
            password="admin123",
            role="SUPERUSER",
        )
        order = self._create_pending_order()
        self.client.force_authenticate(user=admin)

        confirm_response = self.client.post(f"/api/orders/{order.id}/confirm/", {}, format="json")
        self.assertEqual(confirm_response.status_code, 200, getattr(confirm_response, "data", None))

        prepare_response = self.client.post(f"/api/orders/{order.id}/prepare/", {}, format="json")
        self.assertEqual(prepare_response.status_code, 200, getattr(prepare_response, "data", None))

        deliver_response = self.client.post(f"/api/orders/{order.id}/deliver/", {}, format="json")
        self.assertEqual(deliver_response.status_code, 200, getattr(deliver_response, "data", None))
        order.refresh_from_db()
        self.assertEqual(order.status, Order.Status.DELIVERED)
        self.assertTrue(order.inventory_deducted)
        self.assertEqual(Sale.objects.filter(order=order).count(), 1)
