from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework.test import APITestCase

from apps.flocks.models import FlockBatch
from apps.inventory.models import EggInventory


class ProductionTests(APITestCase):
    def test_operator_can_register_daily_production(self):
        user = get_user_model().objects.create_user(
            username="operador",
            email="operador@test.com",
            password="operador123",
            role="OPERATOR",
        )
        batch = FlockBatch.objects.create(
            code="L-001",
            start_date=timezone.localdate(),
            initial_quantity=100,
        )
        self.client.force_authenticate(user=user)
        response = self.client.post(
            "/api/production/",
            {
                "lote_id": batch.id,
                "fecha": str(timezone.localdate()),
                "details": [{"categoria_huevo": "FIRST", "cantidad": 30}],
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201, getattr(response, "data", None))
        self.assertEqual(EggInventory.objects.get(categoria_huevo="FIRST").current_stock, 30)
