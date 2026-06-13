from rest_framework import serializers

from .models import Client


class ClientSerializer(serializers.ModelSerializer):
    nombre = serializers.CharField(source="name")
    telefono = serializers.CharField(source="phone", allow_blank=True, required=False)
    correo = serializers.EmailField(source="email", allow_blank=True, required=False)
    direccion = serializers.CharField(source="address", allow_blank=True, required=False)
    tipo_cliente = serializers.CharField(source="client_type")
    usuario_id = serializers.PrimaryKeyRelatedField(source="user", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Client
        fields = [
            "id",
            "nombre",
            "telefono",
            "correo",
            "direccion",
            "tipo_cliente",
            "usuario_id",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "creado_en", "actualizado_en", "usuario_id"]
