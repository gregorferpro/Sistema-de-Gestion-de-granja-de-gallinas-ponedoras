from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

from .models import Notification


class NotificationTests(APITestCase):
    def test_user_can_mark_own_notification_as_read(self):
        user = get_user_model().objects.create_user(
            username="cliente",
            email="cliente@test.com",
            password="cliente123",
            role="CLIENT",
        )
        notification = Notification.objects.create(
            user=user,
            title="Pedido",
            message="Tu pedido fue recibido.",
            notification_type="ORDER_STATUS",
        )
        self.client.force_authenticate(user=user)

        response = self.client.patch(f"/api/notifications/{notification.id}/mark-read/")

        self.assertEqual(response.status_code, 200)
        notification.refresh_from_db()
        self.assertTrue(notification.is_read)
