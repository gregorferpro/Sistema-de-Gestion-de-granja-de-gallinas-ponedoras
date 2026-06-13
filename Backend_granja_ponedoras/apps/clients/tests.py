from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from .models import Client


class ClientTests(APITestCase):
    def test_superuser_can_list_clients(self):
        user = get_user_model().objects.create_user(
            username="admin",
            email="admin@test.com",
            password="admin123",
            role="SUPERUSER",
            is_staff=True,
            is_superuser=True,
        )
        Client.objects.create(name="Cliente Test", phone="70000000")
        self.client.force_authenticate(user=user)

        response = self.client.get("/api/clients/")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["count"], 1)
