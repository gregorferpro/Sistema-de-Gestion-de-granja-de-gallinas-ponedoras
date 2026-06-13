from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone

from apps.flocks.models import FlockStage


class Expense(models.Model):
    class ExpenseType(models.TextChoices):
        FEEDING = "FEEDING", "Alimentacion"
        CHEMICALS = "CHEMICALS", "Quimicos"
        FUEL = "FUEL", "Combustible"
        TRANSPORT = "TRANSPORT", "Transporte"
        WATER = "WATER", "Agua"
        ELECTRICITY = "ELECTRICITY", "Electricidad"
        LABOR = "LABOR", "Mano de obra"
        REPAIRS = "REPAIRS", "Reparaciones"
        OTHER = "OTHER", "Otro"

    class Stage(models.TextChoices):
        DEVELOPMENT = FlockStage.DEVELOPMENT, "Desarrollo"
        PRODUCTION = FlockStage.PRODUCTION, "Produccion"
        GENERAL = "GENERAL", "General"

    date = models.DateField(default=timezone.localdate, db_column="fecha")
    expense_type = models.CharField(max_length=30, choices=ExpenseType.choices, db_column="tipo_egreso")
    stage = models.CharField(
        max_length=30,
        choices=Stage.choices,
        default=Stage.GENERAL,
        db_column="etapa",
    )
    amount = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        validators=[MinValueValidator(Decimal("0.01"))],
        db_column="monto",
    )
    batch = models.ForeignKey(
        "flocks.FlockBatch",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="expenses",
        db_column="lote_id",
    )
    description = models.TextField(blank=True, db_column="descripcion")
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="expenses_created",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "egreso"
        verbose_name = "egreso"
        verbose_name_plural = "egresos"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["date"], name="expense_date_idx"),
            models.Index(fields=["stage"], name="expense_stage_idx"),
            models.Index(fields=["batch"], name="expense_batch_idx"),
            models.Index(fields=["expense_type"], name="expense_type_idx"),
            models.Index(fields=["created_at"], name="expense_created_at_idx"),
        ]

    def __str__(self):
        return f"{self.expense_type} - {self.amount}"
