from rest_framework import serializers

from apps.flocks.models import FlockBatch
from .models import Expense


class ExpenseSerializer(serializers.ModelSerializer):
    fecha = serializers.DateField(source="date", required=False)
    tipo_egreso = serializers.CharField(source="expense_type")
    etapa = serializers.CharField(source="stage")
    monto = serializers.DecimalField(source="amount", max_digits=12, decimal_places=2)
    lote_id = serializers.PrimaryKeyRelatedField(
        source="batch",
        queryset=FlockBatch.objects.all(),
        allow_null=True,
        required=False,
    )
    lote_codigo = serializers.CharField(source="batch.code", read_only=True)
    descripcion = serializers.CharField(source="description", required=False, allow_blank=True)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Expense
        fields = [
            "id",
            "fecha",
            "tipo_egreso",
            "etapa",
            "monto",
            "lote_id",
            "lote_codigo",
            "descripcion",
            "creado_por_id",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "lote_codigo", "creado_por_id", "creado_en", "actualizado_en"]
