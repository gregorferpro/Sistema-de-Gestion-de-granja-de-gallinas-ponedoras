from django.contrib.auth import get_user_model

from .models import Notification


def create_notification(title, message, notification_type, user=None):
    return Notification.objects.create(
        user=user,
        title=title,
        message=message,
        notification_type=notification_type,
    )


def notify_roles(title, message, notification_type, roles):
    User = get_user_model()
    users = User.objects.filter(role__in=roles, is_active=True)
    return [
        create_notification(title, message, notification_type, user=user)
        for user in users
    ]
