from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone

from apps.inventory.models import EggCategory


class PaymentMethod(models.TextChoices):
    CASH = "CASH", "Efectivo"
    QR = "QR", "QR"


class Sale(models.Model):
    class Origin(models.TextChoices):
        DIRECT = "DIRECT", "Directa"
        ORDER = "ORDER", "Pedido"

    client = models.ForeignKey(
        "clients.Client",
        on_delete=models.PROTECT,
        related_name="sales",
        db_column="cliente_id",
    )
    order = models.ForeignKey(
        "orders.Order",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="sales",
        db_column="pedido_id",
    )
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    payment_method = models.CharField(
        max_length=20,
        choices=PaymentMethod.choices,
        default=PaymentMethod.CASH,
        db_column="metodo_pago",
    )
    total = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    origin = models.CharField(
        max_length=20,
        choices=Origin.choices,
        default=Origin.DIRECT,
        db_column="origen",
    )
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="sales_created",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "venta"
        verbose_name = "venta"
        verbose_name_plural = "ventas"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["date"], name="sale_date_idx"),
            models.Index(fields=["client"], name="sale_client_idx"),
            models.Index(fields=["origin"], name="sale_origin_idx"),
            models.Index(fields=["created_at"], name="sale_created_at_idx"),
        ]

    def __str__(self):
        return f"Venta #{self.id} - {self.client}"


class SaleDetail(models.Model):
    sale = models.ForeignKey(
        Sale,
        on_delete=models.CASCADE,
        related_name="details",
        db_column="venta_id",
    )
    batch = models.ForeignKey(
        "flocks.FlockBatch",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="sale_details",
        db_column="lote_id",
    )
    egg_category = models.CharField(max_length=20, choices=EggCategory.choices, db_column="categoria_huevo")
    quantity = models.PositiveIntegerField(validators=[MinValueValidator(1)], db_column="cantidad")
    unit_price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        validators=[MinValueValidator(Decimal("0.01"))],
        db_column="precio_unitario",
    )
    subtotal = models.DecimalField(max_digits=12, decimal_places=2, default=0)

    class Meta:
        db_table = "detalle_venta"
        verbose_name = "detalle de venta"
        verbose_name_plural = "detalles de venta"
        ordering = ["egg_category"]
        constraints = [
            models.UniqueConstraint(
                fields=["sale", "egg_category"],
                name="unique_sale_detail_category",
            )
        ]
        indexes = [
            models.Index(fields=["sale", "egg_category"], name="sale_detail_cat_idx"),
            models.Index(fields=["batch"], name="sale_detail_batch_idx"),
        ]

    def save(self, *args, **kwargs):
        self.subtotal = self.quantity * self.unit_price
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.sale_id} - {self.egg_category} x {self.quantity}"
