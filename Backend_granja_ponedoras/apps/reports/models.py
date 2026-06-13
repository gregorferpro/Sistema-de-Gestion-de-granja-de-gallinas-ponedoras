from django.conf import settings
from django.db import models


class MonthlyReport(models.Model):
    month = models.PositiveSmallIntegerField(db_column="mes")
    year = models.PositiveSmallIntegerField(db_column="anio")
    total_income = models.DecimalField(max_digits=12, decimal_places=2, default=0, db_column="total_ingresos")
    total_expenses = models.DecimalField(max_digits=12, decimal_places=2, default=0, db_column="total_egresos")
    profit_loss = models.DecimalField(max_digits=12, decimal_places=2, default=0, db_column="ganancia_perdida")
    generado_por = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="reportes_mensuales_generados",
        db_column="generado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "reporte_mensual"
        verbose_name = "reporte mensual"
        verbose_name_plural = "reportes mensuales"
        unique_together = ("month", "year")
        ordering = ["-year", "-month"]

    def __str__(self):
        return f"{self.month}/{self.year}"
