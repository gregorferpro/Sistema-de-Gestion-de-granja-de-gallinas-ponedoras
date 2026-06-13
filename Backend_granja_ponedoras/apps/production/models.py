from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone

from apps.inventory.models import EggCategory


class DailyProduction(models.Model):
    batch = models.ForeignKey(
        "flocks.FlockBatch",
        on_delete=models.PROTECT,
        related_name="productions",
        db_column="lote_id",
    )
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    previous_stock = models.PositiveIntegerField(default=0, db_column="stock_anterior")
    current_stock = models.PositiveIntegerField(default=0, db_column="stock_actual")
    observation = models.TextField(blank=True, db_column="observacion")
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="daily_productions",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "produccion_diaria"
        verbose_name = "produccion diaria"
        verbose_name_plural = "producciones diarias"
        ordering = ["-date", "-created_at"]
        unique_together = ("batch", "date")
        indexes = [
            models.Index(fields=["batch", "date"], name="prod_batch_date_idx"),
            models.Index(fields=["date"], name="prod_date_idx"),
            models.Index(fields=["created_at"], name="prod_created_at_idx"),
        ]

    def __str__(self):
        return f"{self.batch} - {self.date}"


class ProductionDetail(models.Model):
    production = models.ForeignKey(
        DailyProduction,
        on_delete=models.CASCADE,
        related_name="details",
        db_column="produccion_id",
    )
    egg_category = models.CharField(
        max_length=20,
        choices=EggCategory.choices,
        db_column="categoria_huevo",
    )
    quantity = models.PositiveIntegerField(validators=[MinValueValidator(1)], db_column="cantidad")

    class Meta:
        db_table = "detalle_produccion"
        verbose_name = "detalle de produccion"
        verbose_name_plural = "detalles de produccion"
        ordering = ["egg_category"]
        constraints = [
            models.UniqueConstraint(
                fields=["production", "egg_category"],
                name="unique_prod_detail_category",
            )
        ]
        indexes = [
            models.Index(
                fields=["production", "egg_category"],
                name="prod_detail_cat_idx",
            ),
        ]

    def __str__(self):
        return f"{self.production} - {self.egg_category}: {self.quantity}"
