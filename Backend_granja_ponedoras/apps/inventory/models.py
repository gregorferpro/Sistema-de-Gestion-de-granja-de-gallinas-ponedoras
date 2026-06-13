from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone


class EggCategory(models.TextChoices):
    FIRST = "FIRST", "Primera"
    SECOND = "SECOND", "Segunda"
    THIRD = "THIRD", "Tercera"
    FOURTH = "FOURTH", "Cuarta"
    FIFTH = "FIFTH", "Quinta"
    CRACKED = "CRACKED", "Picado"
    STAINED = "STAINED", "Manchado"
    EXTRA = "EXTRA", "Extra"


class MovementType(models.TextChoices):
    IN = "IN", "Entrada"
    OUT = "OUT", "Salida"
    ADJUSTMENT = "ADJUSTMENT", "Ajuste"


class EggCategoryCatalog(models.Model):
    code = models.CharField(max_length=20, primary_key=True, db_column="codigo")
    name = models.CharField(max_length=80, db_column="nombre")
    description = models.TextField(blank=True, db_column="descripcion")
    is_active = models.BooleanField(default=True, db_column="activo")

    class Meta:
        db_table = "categoria_huevo"
        verbose_name = "categoria de huevo"
        verbose_name_plural = "categorias de huevo"
        ordering = ["code"]

    def __str__(self):
        return f"{self.code} - {self.name}"


class EggInventory(models.Model):
    EGGS_PER_MAPLE = 30
    EGGS_PER_PACKAGE = 300
    MAX_MAPLES_PER_ORDER = 100
    MAX_PACKAGES_PER_ORDER = 10

    categoria_huevo = models.CharField(
        max_length=20,
        choices=EggCategory.choices,
        unique=True,
        db_column="categoria_huevo",
    )
    current_stock = models.PositiveIntegerField(default=0, db_column="stock_actual")
    minimum_stock = models.PositiveIntegerField(default=0, db_column="stock_minimo")
    price_per_maple = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        default=Decimal("0.00"),
        validators=[MinValueValidator(Decimal("0.00"))],
        db_column="precio_por_maple",
    )
    price_per_package = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        null=True,
        blank=True,
        db_column="precio_por_paquete",
    )
    is_active = models.BooleanField(default=True, db_column="activo")
    description = models.TextField(blank=True, db_column="descripcion")
    public_price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        default=Decimal("0.00"),
        validators=[MinValueValidator(Decimal("0.00"))],
        db_column="precio_publico",
    )
    created_at = models.DateTimeField(auto_now_add=True, null=True, blank=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "inventario_huevo"
        verbose_name = "inventario de huevo"
        verbose_name_plural = "inventarios de huevo"
        ordering = ["categoria_huevo"]
        indexes = [
            models.Index(fields=["is_active"], name="egg_inventory_active_idx"),
            models.Index(fields=["updated_at"], name="egg_inventory_updated_idx"),
        ]

    def save(self, *args, **kwargs):
        if self.price_per_package in (None, ""):
            self.price_per_package = self.price_per_maple * Decimal("10")
        self.public_price = self.price_per_maple
        super().save(*args, **kwargs)

    @property
    def available_maples(self) -> int:
        return self.current_stock // self.EGGS_PER_MAPLE

    @property
    def available_packages(self) -> int:
        return self.current_stock // self.EGGS_PER_PACKAGE

    @property
    def max_maples_allowed(self) -> int:
        return min(self.available_maples, self.MAX_MAPLES_PER_ORDER)

    @property
    def max_packages_allowed(self) -> int:
        return min(self.available_packages, self.MAX_PACKAGES_PER_ORDER)

    @property
    def is_available_for_sale(self) -> bool:
        return bool(
            self.is_active
            and self.current_stock >= self.EGGS_PER_MAPLE
            and self.price_per_maple > Decimal("0")
        )

    def __str__(self):
        return f"{self.categoria_huevo}: {self.current_stock}"


class EggMovement(models.Model):
    class Source(models.TextChoices):
        PRODUCTION = "PRODUCTION", "Produccion"
        SALE = "SALE", "Venta"
        ORDER = "ORDER", "Pedido"
        MANUAL = "MANUAL", "Manual"

    date = models.DateField(default=timezone.localdate, db_column="fecha")
    movement_type = models.CharField(max_length=20, choices=MovementType.choices, db_column="tipo_movimiento")
    categoria_huevo = models.CharField(
        max_length=20,
        choices=EggCategory.choices,
        db_column="categoria_huevo",
    )
    quantity = models.PositiveIntegerField(validators=[MinValueValidator(1)], db_column="cantidad")
    description = models.TextField(blank=True, db_column="descripcion")
    source = models.CharField(
        max_length=20,
        choices=Source.choices,
        default=Source.MANUAL,
        db_column="origen",
    )
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="egg_movements",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "movimiento_huevo"
        verbose_name = "movimiento de huevo"
        verbose_name_plural = "movimientos de huevo"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["date"], name="egg_move_date_idx"),
            models.Index(fields=["movement_type"], name="egg_move_type_idx"),
            models.Index(fields=["categoria_huevo"], name="egg_move_category_idx"),
            models.Index(fields=["source"], name="egg_move_source_idx"),
            models.Index(fields=["created_at"], name="egg_move_created_idx"),
        ]

    def __str__(self):
        return f"{self.movement_type} {self.categoria_huevo} x {self.quantity}"


class Supply(models.Model):
    name = models.CharField(max_length=150, db_column="nombre")
    category = models.CharField(max_length=100, db_column="categoria")
    unit = models.CharField(max_length=30, db_column="unidad")
    current_stock = models.DecimalField(max_digits=12, decimal_places=2, default=0, db_column="stock_actual")
    minimum_stock = models.DecimalField(max_digits=12, decimal_places=2, default=0, db_column="stock_minimo")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "insumo"
        verbose_name = "insumo"
        verbose_name_plural = "insumos"
        ordering = ["name"]

    def __str__(self):
        return self.name


class SupplyMovement(models.Model):
    supply = models.ForeignKey(
        Supply,
        on_delete=models.CASCADE,
        related_name="movements",
        db_column="insumo_id",
    )
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    movement_type = models.CharField(max_length=20, choices=MovementType.choices, db_column="tipo_movimiento")
    quantity = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        validators=[MinValueValidator(Decimal("0.01"))],
        db_column="cantidad",
    )
    description = models.TextField(blank=True, db_column="descripcion")
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="supply_movements",
        db_column="creado_por_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "movimiento_insumo"
        verbose_name = "movimiento de insumo"
        verbose_name_plural = "movimientos de insumo"
        ordering = ["-date", "-created_at"]

    def __str__(self):
        return f"{self.supply} {self.movement_type} {self.quantity}"


class Equipment(models.Model):
    class Status(models.TextChoices):
        AVAILABLE = "AVAILABLE", "Disponible"
        IN_USE = "IN_USE", "En uso"
        MAINTENANCE = "MAINTENANCE", "Mantenimiento"
        DAMAGED = "DAMAGED", "Danado"

    name = models.CharField(max_length=150, db_column="nombre")
    equipment_type = models.CharField(max_length=100, db_column="tipo_equipo")
    quantity = models.PositiveIntegerField(default=1, db_column="cantidad")
    status = models.CharField(
        max_length=30,
        choices=Status.choices,
        default=Status.AVAILABLE,
        db_column="estado",
    )
    purchase_date = models.DateField(null=True, blank=True, db_column="fecha_compra")
    observation = models.TextField(blank=True, db_column="observacion")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "equipo_herramienta"
        verbose_name = "equipo y herramienta"
        verbose_name_plural = "equipos y herramientas"
        ordering = ["name"]

    def __str__(self):
        return self.name


class EquipmentBatchUsage(models.Model):
    batch = models.ForeignKey(
        "flocks.FlockBatch",
        on_delete=models.CASCADE,
        related_name="equipment_usages",
        db_column="lote_id",
    )
    equipment = models.ForeignKey(
        Equipment,
        on_delete=models.CASCADE,
        related_name="batch_usages",
        db_column="equipo_id",
    )
    quantity_used = models.PositiveIntegerField(default=1, db_column="cantidad_usada")
    date = models.DateField(default=timezone.localdate, db_column="fecha")
    observation = models.TextField(blank=True, db_column="observacion")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "uso_equipo_lote"
        verbose_name = "uso de equipo por lote"
        verbose_name_plural = "usos de equipo por lote"
        ordering = ["-date", "-created_at"]

    def __str__(self):
        return f"{self.batch} - {self.equipment} ({self.quantity_used})"
