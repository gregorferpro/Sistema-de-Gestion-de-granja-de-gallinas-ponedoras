from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone


class FlockStage(models.TextChoices):
    DEVELOPMENT = "DEVELOPMENT", "Desarrollo"
    PRODUCTION = "PRODUCTION", "Produccion"


class FlockBatch(models.Model):
    class Status(models.TextChoices):
        ACTIVE = "ACTIVE", "Activo"
        PAUSED = "PAUSED", "Pausado"
        FINISHED = "FINISHED", "Finalizado"

    code = models.CharField(max_length=50, unique=True, db_column="codigo")
    start_date = models.DateField(db_column="fecha_inicio")
    end_date = models.DateField(null=True, blank=True, db_column="fecha_fin")
    initial_quantity = models.PositiveIntegerField(
        validators=[MinValueValidator(1)],
        db_column="cantidad_inicial",
    )
    current_quantity = models.PositiveIntegerField(default=0, db_column="cantidad_actual")
    stage = models.CharField(
        max_length=30,
        choices=FlockStage.choices,
        default=FlockStage.DEVELOPMENT,
        db_column="etapa",
    )
    status = models.CharField(
        max_length=30,
        choices=Status.choices,
        default=Status.ACTIVE,
        db_column="estado",
    )
    close_summary = models.JSONField(default=dict, blank=True, db_column="resumen_cierre")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "lote"
        verbose_name = "lote"
        verbose_name_plural = "lotes"
        ordering = ["-start_date", "code"]
        indexes = [
            models.Index(fields=["status"], name="flock_batch_status_idx"),
            models.Index(fields=["stage"], name="flock_batch_stage_idx"),
            models.Index(fields=["start_date"], name="flock_batch_start_idx"),
            models.Index(fields=["end_date"], name="flock_batch_end_idx"),
            models.Index(fields=["created_at"], name="flock_batch_created_idx"),
        ]

    def save(self, *args, **kwargs):
        if self._state.adding and not self.current_quantity:
            self.current_quantity = self.initial_quantity
        super().save(*args, **kwargs)

    def __str__(self):
        return self.code


class FlockMonitoring(models.Model):
    class HealthStatus(models.TextChoices):
        NORMAL = "NORMAL", "Normal"
        ALERT = "ALERT", "Alerta"
        CRITICAL = "CRITICAL", "Critico"

    class RiskLevel(models.TextChoices):
        NORMAL = "NORMAL", "Normal"
        OBSERVATION = "OBSERVATION", "Observacion"
        ALERT = "ALERT", "Alerta"
        CRITICAL = "CRITICAL", "Critico"

    batch = models.ForeignKey(
        FlockBatch,
        on_delete=models.CASCADE,
        related_name="monitoring_records",
        db_column="lote_id",
    )
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    alive_birds = models.PositiveIntegerField(db_column="aves_vivas")
    daily_mortality = models.PositiveIntegerField(default=0, db_column="mortalidad_diaria")
    average_weight = models.DecimalField(
        max_digits=8,
        decimal_places=2,
        null=True,
        blank=True,
        db_column="peso_promedio",
    )
    temperature = models.DecimalField(
        max_digits=5,
        decimal_places=2,
        null=True,
        blank=True,
        db_column="temperatura",
    )
    humidity = models.DecimalField(
        max_digits=5,
        decimal_places=2,
        null=True,
        blank=True,
        db_column="humedad",
    )
    health_status = models.CharField(
        max_length=30,
        choices=HealthStatus.choices,
        default=HealthStatus.NORMAL,
        db_column="estado_salud",
    )
    risk_score = models.PositiveSmallIntegerField(default=0, db_column="puntaje_riesgo")
    risk_level = models.CharField(
        max_length=20,
        choices=RiskLevel.choices,
        default=RiskLevel.NORMAL,
        db_column="nivel_riesgo",
    )
    prediction_summary = models.TextField(blank=True, db_column="resumen_prediccion")
    risk_reasons = models.JSONField(default=list, blank=True, db_column="razones_riesgo")
    recommendations = models.JSONField(default=list, blank=True, db_column="recomendaciones")
    vaccine_suggestions = models.JSONField(default=list, blank=True, db_column="sugerencias_vacunas")
    observations = models.TextField(blank=True, db_column="observaciones")
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="flock_monitoring_records",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "monitoreo_lote"
        verbose_name = "monitoreo de lote"
        verbose_name_plural = "monitoreos de lote"
        ordering = ["-date", "-created_at"]
        unique_together = ("batch", "date")
        indexes = [
            models.Index(fields=["batch", "date"], name="monitor_batch_date_idx"),
            models.Index(fields=["health_status"], name="monitor_health_status_idx"),
            models.Index(fields=["risk_level"], name="monitor_risk_level_idx"),
            models.Index(fields=["created_at"], name="monitor_created_idx"),
        ]

    def __str__(self):
        return f"{self.batch.code} - {self.date}"


class HealthEvent(models.Model):
    class EventType(models.TextChoices):
        VACCINE = "VACCINE", "Vacuna"
        TREATMENT = "TREATMENT", "Tratamiento"
        DISEASE = "DISEASE", "Enfermedad"
        OBSERVATION = "OBSERVATION", "Observacion"

    batch = models.ForeignKey(
        FlockBatch,
        on_delete=models.CASCADE,
        related_name="health_events",
        db_column="lote_id",
    )
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    event_type = models.CharField(max_length=30, choices=EventType.choices, db_column="tipo_evento")
    description = models.TextField(db_column="descripcion")
    responsible = models.CharField(max_length=150, db_column="responsable")
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="health_events",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "evento_sanitario"
        verbose_name = "evento sanitario"
        verbose_name_plural = "eventos sanitarios"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["batch", "date"], name="health_event_batch_date_idx"),
            models.Index(fields=["event_type"], name="health_event_type_idx"),
            models.Index(fields=["created_at"], name="health_event_created_idx"),
        ]

    def __str__(self):
        return f"{self.event_type} - {self.batch.code}"
