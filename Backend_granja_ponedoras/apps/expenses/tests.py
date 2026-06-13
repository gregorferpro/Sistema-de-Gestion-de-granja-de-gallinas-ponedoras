from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase


class ExpenseTests(APITestCase):
    def test_superuser_can_create_expense(self):
        user = get_user_model().objects.create_user(
            username="admin",
            email="admin@test.com",
            password="admin123",
            role="SUPERUSER",
            is_staff=True,
            is_superuser=True,
        )
        self.client.force_authenticate(user=user)
        response = self.client.post(
            "/api/expenses/",
            {
                "tipo_egreso": "FEEDING",
                "etapa": "GENERAL",
                "monto": "100.00",
                "descripcion": "Alimento inicial",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
