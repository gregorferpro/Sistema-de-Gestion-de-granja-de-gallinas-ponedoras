from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from apps.clients.models import Client
from apps.inventory.models import EggInventory


class SaleTests(APITestCase):
    def test_superuser_can_create_sale_and_discount_stock(self):
        user = get_user_model().objects.create_user(
            username="admin",
            email="admin@test.com",
            password="admin123",
            role="SUPERUSER",
            is_staff=True,
            is_superuser=True,
        )
        client = Client.objects.create(name="Cliente Test")
        EggInventory.objects.create(categoria_huevo="FIRST", current_stock=50, minimum_stock=5)
        self.client.force_authenticate(user=user)
        response = self.client.post(
            "/api/sales/",
            {
                "cliente_id": client.id,
                "metodo_pago": "CASH",
                "detalles": [{"categoria_huevo": "FIRST", "cantidad": 10, "precio_unitario": "1.00"}],
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201, getattr(response, "data", None))
        EggInventory.objects.get(categoria_huevo="FIRST").refresh_from_db()
        self.assertEqual(EggInventory.objects.get(categoria_huevo="FIRST").current_stock, 40)
