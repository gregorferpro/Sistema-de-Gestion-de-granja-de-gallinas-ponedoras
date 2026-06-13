from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from .models import EggInventory


class InventoryTests(APITestCase):
    def test_operator_can_create_egg_movement(self):
        user = get_user_model().objects.create_user(
            username="operador",
            email="operador@test.com",
            password="operador123",
            role="OPERATOR",
        )
        self.client.force_authenticate(user=user)
        response = self.client.post(
            "/api/inventory/egg-movements/",
            {
                "tipo_movimiento": "IN",
                "categoria_huevo": "FIRST",
                "cantidad": 10,
                "origen": "MANUAL",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(EggInventory.objects.get(categoria_huevo="FIRST").current_stock, 10)
