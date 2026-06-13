from decimal import Decimal

from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone

from apps.inventory.models import EggCategory


class PaymentMethod(models.TextChoices):
    CASH = "CASH", "Efectivo"
    QR = "QR", "QR"


class DeliveryLocation(models.Model):
    client = models.ForeignKey(
        "clients.Client",
        on_delete=models.CASCADE,
        related_name="delivery_locations",
        db_column="cliente_id",
    )
    address = models.TextField(db_column="direccion")
    reference = models.TextField(blank=True, db_column="referencia")
    latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True, db_column="latitud")
    longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True, db_column="longitud")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "ubicacion_entrega"
        verbose_name = "ubicacion de entrega"
        verbose_name_plural = "ubicaciones de entrega"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.client} - {self.address[:40]}"


class Order(models.Model):
    class Status(models.TextChoices):
        PENDING = "PENDING", "Pendiente"
        CONFIRMED = "CONFIRMED", "Confirmado"
        IN_PREPARATION = "IN_PREPARATION", "En preparacion"
        DELIVERED = "DELIVERED", "Entregado"
        CANCELLED = "CANCELLED", "Cancelado"
        REJECTED = "REJECTED", "Rechazado"

    client = models.ForeignKey(
        "clients.Client",
        on_delete=models.PROTECT,
        related_name="orders",
        db_column="cliente_id",
    )
    delivery_location = models.ForeignKey(
        DeliveryLocation,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="orders",
        db_column="ubicacion_entrega_id",
    )
    order_date = models.DateField(default=timezone.localdate, db_column="fecha_pedido")
    delivery_date = models.DateField(null=True, blank=True, db_column="fecha_entrega")
    delivery_time = models.TimeField(null=True, blank=True, db_column="hora_entrega")
    payment_method = models.CharField(
        max_length=20,
        choices=PaymentMethod.choices,
        default=PaymentMethod.CASH,
        db_column="metodo_pago",
    )
    status = models.CharField(
        max_length=30,
        choices=Status.choices,
        default=Status.PENDING,
        db_column="estado",
    )
    total = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    observation = models.TextField(blank=True, db_column="observacion")
    inventory_deducted = models.BooleanField(default=False, db_column="inventario_descontado")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "pedido"
        verbose_name = "pedido"
        verbose_name_plural = "pedidos"
        ordering = ["-order_date", "-created_at"]
        indexes = [
            models.Index(fields=["status"], name="order_status_idx"),
            models.Index(fields=["order_date"], name="order_date_idx"),
            models.Index(fields=["delivery_date"], name="order_delivery_date_idx"),
            models.Index(fields=["client"], name="order_client_idx"),
            models.Index(fields=["created_at"], name="order_created_at_idx"),
        ]

    def __str__(self):
        return f"Pedido #{self.id} - {self.client}"


class OrderDetail(models.Model):
    class UnitType(models.TextChoices):
        EGG = "EGG", "Unidad"
        MAPLE = "MAPLE", "Maple"
        PACKAGE = "PACKAGE", "Paquete"

    order = models.ForeignKey(
        Order,
        on_delete=models.CASCADE,
        related_name="details",
        db_column="pedido_id",
    )
    egg_category = models.CharField(max_length=20, choices=EggCategory.choices, db_column="categoria_huevo")
    unit_type = models.CharField(
        max_length=10,
        choices=UnitType.choices,
        default=UnitType.EGG,
        db_column="tipo_unidad",
    )
    quantity = models.PositiveIntegerField(validators=[MinValueValidator(1)], db_column="cantidad")
    eggs_quantity = models.PositiveIntegerField(default=0, db_column="cantidad_huevos")
    unit_price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        validators=[MinValueValidator(Decimal("0.01"))],
        db_column="precio_unitario",
    )
    subtotal = models.DecimalField(max_digits=12, decimal_places=2, default=0)

    class Meta:
        db_table = "detalle_pedido"
        verbose_name = "detalle de pedido"
        verbose_name_plural = "detalles de pedido"
        ordering = ["egg_category"]
        indexes = [
            models.Index(fields=["order", "egg_category"], name="order_detail_cat_idx"),
        ]

    def save(self, *args, **kwargs):
        if self.unit_type == self.UnitType.MAPLE:
            self.eggs_quantity = self.quantity * 30
        elif self.unit_type == self.UnitType.PACKAGE:
            self.eggs_quantity = self.quantity * 300
        else:
            self.eggs_quantity = self.quantity
        self.subtotal = self.quantity * self.unit_price
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.order_id} - {self.egg_category} x {self.quantity}"
