from django.conf import settings
from django.db import models


class Notification(models.Model):
    class NotificationType(models.TextChoices):
        LOW_STOCK = "LOW_STOCK", "Stock bajo"
        HEALTH_ALERT = "HEALTH_ALERT", "Alerta sanitaria"
        NEW_ORDER = "NEW_ORDER", "Nuevo pedido"
        ORDER_STATUS = "ORDER_STATUS", "Estado de pedido"
        SYSTEM = "SYSTEM", "Sistema"

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.CASCADE,
        related_name="notifications",
        db_column="usuario_id",
    )
    title = models.CharField(max_length=150, db_column="titulo")
    message = models.TextField(db_column="mensaje")
    notification_type = models.CharField(
        max_length=30,
        choices=NotificationType.choices,
        db_column="tipo_notificacion",
    )
    is_read = models.BooleanField(default=False, db_column="leido")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "notificacion"
        verbose_name = "notificacion"
        verbose_name_plural = "notificaciones"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["user"], name="notif_user_idx"),
            models.Index(fields=["is_read"], name="notif_is_read_idx"),
            models.Index(fields=["notification_type"], name="notif_type_idx"),
            models.Index(fields=["created_at"], name="notif_created_idx"),
        ]

    def __str__(self):
        return self.title
