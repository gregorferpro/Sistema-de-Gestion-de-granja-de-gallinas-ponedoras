from rest_framework import serializers

from .models import Testimonial


class TestimonialSerializer(serializers.ModelSerializer):
    cliente_id = serializers.PrimaryKeyRelatedField(source="client", read_only=True)
    nombre = serializers.CharField(source="name")
    comentario = serializers.CharField(source="comment")
    activo = serializers.BooleanField(source="is_active", required=False)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = Testimonial
        fields = ["id", "cliente_id", "nombre", "comentario", "activo", "creado_en"]
        read_only_fields = ["id", "creado_en", "cliente_id"]

    def validate_nombre(self, value):
        clean_value = value.strip()
        if len(clean_value) < 3:
            raise serializers.ValidationError("El nombre debe tener al menos 3 caracteres.")
        return clean_value

    def validate_comentario(self, value):
        clean_value = value.strip()
        if len(clean_value) < 8:
            raise serializers.ValidationError("El comentario debe tener al menos 8 caracteres.")
        return clean_value
