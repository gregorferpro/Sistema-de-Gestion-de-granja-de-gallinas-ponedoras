from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from apps.clients.models import Client


class AuthTests(APITestCase):
    def test_login_jwt_returns_user_data(self):
        user = get_user_model().objects.create_user(
            username="admin",
            email="admin@test.com",
            password="admin123",
            role="SUPERUSER",
        )
        response = self.client.post(
            "/api/auth/login/",
            {"username": user.username, "password": "admin123"},
            format="json",
        )

        self.assertEqual(response.status_code, 200)
        self.assertIn("access", response.data)
        self.assertEqual(response.data["user"]["rol"], "SUPERUSER")

    def test_client_register_creates_user_and_client_profile(self):
        response = self.client.post(
            "/api/auth/register/",
            {
                "usuario": "cliente01",
                "correo": "cliente01@test.com",
                "contrasena": "ClienteTest123!",
                "nombres": "Ana",
                "apellidos": "Paredes",
                "telefono": "70011223",
                "direccion": "Barrio centro",
                "tipo_cliente": "FINAL_CONSUMER",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertIn("access", response.data)
        self.assertEqual(response.data["user"]["rol"], "CLIENT")
        self.assertTrue(
            get_user_model().objects.filter(username="cliente01", role="CLIENT").exists()
        )
        self.assertTrue(
            Client.objects.filter(email="cliente01@test.com", user__username="cliente01").exists()
        )

    def test_login_with_email_returns_jwt(self):
        user = get_user_model().objects.create_user(
            username="operador_demo",
            email="operador@test.com",
            password="operador123",
            role="OPERATOR",
        )

        response = self.client.post(
            "/api/auth/login/",
            {"username": user.email, "password": "operador123"},
            format="json",
        )

        self.assertEqual(response.status_code, 200)
        self.assertIn("access", response.data)
        self.assertEqual(response.data["user"]["usuario"], "operador_demo")
