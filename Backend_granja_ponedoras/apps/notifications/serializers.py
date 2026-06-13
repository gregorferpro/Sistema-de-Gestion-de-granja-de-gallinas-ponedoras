from rest_framework import serializers

from .models import Notification


class NotificationSerializer(serializers.ModelSerializer):
    usuario_id = serializers.PrimaryKeyRelatedField(source="user", read_only=True)
    titulo = serializers.CharField(source="title")
    mensaje = serializers.CharField(source="message")
    tipo_notificacion = serializers.CharField(source="notification_type")
    leido = serializers.BooleanField(source="is_read")
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = Notification
        fields = [
            "id",
            "usuario_id",
            "titulo",
            "mensaje",
            "tipo_notificacion",
            "leido",
            "creado_en",
        ]
        read_only_fields = ["id", "creado_en", "usuario_id"]
