from rest_framework import serializers

from apps.notifications.services import create_notification

from .models import FlockBatch, FlockMonitoring, HealthEvent
from .risk import EARLY_WARNING_NOTE, RISK_LABELS, apply_flock_risk


class FlockBatchSerializer(serializers.ModelSerializer):
    mortalidad = serializers.SerializerMethodField()
    codigo = serializers.CharField(source="code")
    fecha_inicio = serializers.DateField(source="start_date")
    fecha_fin = serializers.DateField(source="end_date", allow_null=True, required=False)
    cantidad_inicial = serializers.IntegerField(source="initial_quantity")
    cantidad_actual = serializers.IntegerField(source="current_quantity")
    etapa = serializers.CharField(source="stage")
    estado = serializers.CharField(source="status")
    resumen_cierre = serializers.JSONField(source="close_summary", required=False)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = FlockBatch
        fields = [
            "id",
            "codigo",
            "fecha_inicio",
            "fecha_fin",
            "cantidad_inicial",
            "cantidad_actual",
            "mortalidad",
            "etapa",
            "estado",
            "resumen_cierre",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "mortalidad", "creado_en", "actualizado_en"]

    def get_mortalidad(self, obj) -> int:
        return max(obj.initial_quantity - obj.current_quantity, 0)


class FlockMonitoringSerializer(serializers.ModelSerializer):
    lote_id = serializers.PrimaryKeyRelatedField(source="batch", queryset=FlockBatch.objects.all())
    lote_codigo = serializers.CharField(source="batch.code", read_only=True)
    lote_etapa = serializers.CharField(source="batch.stage", read_only=True)
    fecha = serializers.DateField(source="date")
    aves_vivas = serializers.IntegerField(source="alive_birds")
    mortalidad_diaria = serializers.IntegerField(source="daily_mortality")
    peso_promedio = serializers.DecimalField(source="average_weight", max_digits=8, decimal_places=2, allow_null=True, required=False)
    temperatura = serializers.DecimalField(source="temperature", max_digits=5, decimal_places=2, allow_null=True, required=False)
    humedad = serializers.DecimalField(source="humidity", max_digits=5, decimal_places=2, allow_null=True, required=False)
    estado_salud = serializers.CharField(source="health_status", required=False)
    puntaje_riesgo = serializers.IntegerField(source="risk_score", read_only=True)
    nivel_riesgo = serializers.CharField(source="risk_level", read_only=True)
    etiqueta_riesgo = serializers.SerializerMethodField()
    resumen_prediccion = serializers.CharField(source="prediction_summary", read_only=True)
    razones_riesgo = serializers.ListField(source="risk_reasons", read_only=True)
    recomendaciones = serializers.ListField(read_only=True)
    sugerencias_vacunas = serializers.ListField(source="vaccine_suggestions", read_only=True)
    es_parcial = serializers.SerializerMethodField()
    observaciones = serializers.CharField(source="observations", required=False, allow_blank=True)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = FlockMonitoring
        fields = [
            "id",
            "lote_id",
            "lote_codigo",
            "lote_etapa",
            "fecha",
            "aves_vivas",
            "mortalidad_diaria",
            "peso_promedio",
            "temperatura",
            "humedad",
            "estado_salud",
            "puntaje_riesgo",
            "nivel_riesgo",
            "etiqueta_riesgo",
            "resumen_prediccion",
            "razones_riesgo",
            "recomendaciones",
            "sugerencias_vacunas",
            "es_parcial",
            "observaciones",
            "creado_por_id",
            "creado_en",
        ]
        read_only_fields = [
            "id",
            "creado_por_id",
            "creado_en",
            "lote_codigo",
            "lote_etapa",
            "puntaje_riesgo",
            "nivel_riesgo",
            "etiqueta_riesgo",
            "resumen_prediccion",
            "razones_riesgo",
            "recomendaciones",
            "sugerencias_vacunas",
            "es_parcial",
        ]

    def validate(self, attrs):
        batch = attrs.get("batch") or getattr(self.instance, "batch", None)
        alive_birds = attrs.get("alive_birds", getattr(self.instance, "alive_birds", None))
        daily_mortality = attrs.get("daily_mortality", getattr(self.instance, "daily_mortality", 0))
        if batch and batch.status != FlockBatch.Status.ACTIVE:
            raise serializers.ValidationError({"lote_id": "El lote debe estar activo."})
        if alive_birds is not None and batch and alive_birds > batch.initial_quantity:
            if batch.stage != "DEVELOPMENT":
                raise serializers.ValidationError(
                    {
                        "aves_vivas": (
                            "En etapa de produccion no puede superar la cantidad inicial del lote."
                        )
                    }
                )
        if daily_mortality and alive_birds is not None and daily_mortality > alive_birds:
            raise serializers.ValidationError({"mortalidad_diaria": "La mortalidad no puede superar el stock actual."})
        return attrs

    def create(self, validated_data):
        monitoring = super().create(validated_data)
        self._sync_batch_quantity(monitoring)
        apply_flock_risk(monitoring, persist=True)
        self._emit_health_notification(monitoring)
        return monitoring

    def update(self, instance, validated_data):
        monitoring = super().update(instance, validated_data)
        self._sync_batch_quantity(monitoring)
        apply_flock_risk(monitoring, persist=True)
        self._emit_health_notification(monitoring)
        return monitoring

    def get_etiqueta_riesgo(self, obj) -> str:
        return RISK_LABELS.get(obj.risk_level, obj.risk_level)

    def get_es_parcial(self, obj) -> bool:
        summary = (obj.prediction_summary or "").lower()
        return "datos incompletos para prediccion precisa" in summary

    def _sync_batch_quantity(self, monitoring: FlockMonitoring) -> None:
        batch = monitoring.batch
        batch.current_quantity = monitoring.alive_birds
        update_fields = ["current_quantity", "updated_at"]
        if (
            batch.stage == "DEVELOPMENT"
            and monitoring.alive_birds > batch.initial_quantity
        ):
            batch.initial_quantity = monitoring.alive_birds
            update_fields.append("initial_quantity")
        batch.save(update_fields=update_fields)

    def _emit_health_notification(self, monitoring: FlockMonitoring) -> None:
        if monitoring.risk_level not in [
            FlockMonitoring.RiskLevel.ALERT,
            FlockMonitoring.RiskLevel.CRITICAL,
        ] and monitoring.health_status not in [
            FlockMonitoring.HealthStatus.ALERT,
            FlockMonitoring.HealthStatus.CRITICAL,
        ]:
            return

        create_notification(
            title="Alerta sanitaria temprana",
            message=(
                f"Lote {monitoring.batch.code}: riesgo {monitoring.risk_score}% "
                f"({monitoring.risk_level}). {EARLY_WARNING_NOTE}"
            ),
            notification_type="HEALTH_ALERT",
        )


class HealthEventSerializer(serializers.ModelSerializer):
    lote_id = serializers.PrimaryKeyRelatedField(source="batch", queryset=FlockBatch.objects.all())
    lote_codigo = serializers.CharField(source="batch.code", read_only=True)
    fecha = serializers.DateField(source="date")
    tipo_evento = serializers.CharField(source="event_type")
    descripcion = serializers.CharField(source="description")
    responsable = serializers.CharField(source="responsible")
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = HealthEvent
        fields = [
            "id",
            "lote_id",
            "lote_codigo",
            "fecha",
            "tipo_evento",
            "descripcion",
            "responsable",
            "creado_por_id",
            "creado_en",
        ]
        read_only_fields = ["id", "creado_por_id", "creado_en", "lote_codigo"]
