from rest_framework import serializers

from .models import MonthlyReport


class MonthlyReportSerializer(serializers.ModelSerializer):
    mes = serializers.IntegerField(source="month")
    anio = serializers.IntegerField(source="year")
    total_ingresos = serializers.DecimalField(source="total_income", max_digits=12, decimal_places=2)
    total_egresos = serializers.DecimalField(source="total_expenses", max_digits=12, decimal_places=2)
    ganancia_perdida = serializers.DecimalField(source="profit_loss", max_digits=12, decimal_places=2)
    generado_por_id = serializers.PrimaryKeyRelatedField(source="generado_por", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = MonthlyReport
        fields = [
            "id",
            "mes",
            "anio",
            "total_ingresos",
            "total_egresos",
            "ganancia_perdida",
            "generado_por_id",
            "creado_en",
        ]
        read_only_fields = ["id", "creado_en"]


class LowStockAlertSerializer(serializers.Serializer):
    categoria_huevo = serializers.CharField(source="categoria_huevo")
    stock_actual = serializers.IntegerField(source="current_stock")
    stock_minimo = serializers.IntegerField(source="minimum_stock")


class HealthAlertSerializer(serializers.Serializer):
    lote = serializers.CharField(source="batch")
    fecha = serializers.DateField(source="date")
    estado_salud = serializers.CharField(source="health_status")
    observaciones = serializers.CharField(source="observations")


class DashboardSummarySerializer(serializers.Serializer):
    produccion_hoy = serializers.IntegerField(source="production_today")
    ventas_hoy = serializers.DecimalField(source="sales_today", max_digits=12, decimal_places=2)
    pedidos_pendientes = serializers.IntegerField(source="pending_orders")
    pedidos_entregados = serializers.IntegerField(source="delivered_orders")
    stock_total_huevos = serializers.IntegerField(source="total_egg_stock")
    egresos_mensuales = serializers.DecimalField(source="monthly_expenses", max_digits=12, decimal_places=2)
    rentabilidad_estimada = serializers.DecimalField(source="estimated_profitability", max_digits=12, decimal_places=2)
    alertas_stock_bajo = LowStockAlertSerializer(source="low_stock_alerts", many=True)
    alertas_salud = HealthAlertSerializer(source="health_alerts", many=True)


class MonthlyComputedReportSerializer(serializers.Serializer):
    mes = serializers.IntegerField(source="month")
    anio = serializers.IntegerField(source="year")
    total_ingresos = serializers.DecimalField(source="total_income", max_digits=12, decimal_places=2)
    total_egresos = serializers.DecimalField(source="total_expenses", max_digits=12, decimal_places=2)
    ganancia_perdida = serializers.DecimalField(source="profit_loss", max_digits=12, decimal_places=2)


class ProductionReportSerializer(serializers.Serializer):
    fecha = serializers.DateField(source="date")
    lote_codigo = serializers.CharField(source="batch__code")
    total = serializers.IntegerField(allow_null=True)


class SalesByCategoryReportSerializer(serializers.Serializer):
    categoria_huevo = serializers.CharField(source="egg_category")
    cantidad = serializers.IntegerField(source="quantity")
    total = serializers.DecimalField(max_digits=12, decimal_places=2)


class SalesByClientTypeReportSerializer(serializers.Serializer):
    tipo_cliente = serializers.CharField(source="client__client_type")
    cantidad_ventas = serializers.IntegerField(source="sales_count")
    total = serializers.DecimalField(max_digits=12, decimal_places=2)


class BatchProfitabilityReportSerializer(serializers.Serializer):
    lote_id = serializers.IntegerField(source="batch_id", required=False)
    lote = serializers.CharField(source="batch")
    estado_lote = serializers.CharField(source="batch_status", required=False)
    produccion_total = serializers.IntegerField(source="total_production")
    mortalidad_total = serializers.IntegerField(source="total_mortality")
    total_ingresos = serializers.DecimalField(source="total_income", max_digits=12, decimal_places=2)
    total_egresos = serializers.DecimalField(source="total_expenses", max_digits=12, decimal_places=2)
    ganancia_perdida = serializers.DecimalField(source="profit_loss", max_digits=12, decimal_places=2)


class OrdersStatusReportSerializer(serializers.Serializer):
    estado = serializers.CharField(source="status")
    cantidad = serializers.IntegerField(source="count")
