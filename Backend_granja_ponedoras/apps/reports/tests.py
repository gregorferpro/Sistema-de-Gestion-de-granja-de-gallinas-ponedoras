from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase


class DashboardTests(APITestCase):
    def test_operator_can_get_dashboard_summary(self):
        user = get_user_model().objects.create_user(
            username="operador",
            email="operador@test.com",
            password="operador123",
            role="OPERATOR",
        )
        self.client.force_authenticate(user=user)
        response = self.client.get("/api/dashboard/summary/")

        self.assertEqual(response.status_code, 200)
        self.assertIn("production_today", response.data)
