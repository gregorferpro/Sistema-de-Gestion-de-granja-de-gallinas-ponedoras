from decimal import Decimal

from rest_framework import serializers

from .models import EggInventory, EggMovement, Equipment, Supply, SupplyMovement
from .services import create_egg_movement, create_supply_movement


class EggInventorySerializer(serializers.ModelSerializer):
    categoria_huevo = serializers.CharField()
    stock_actual = serializers.IntegerField(source="current_stock")
    stock_minimo = serializers.IntegerField(source="minimum_stock")
    precio_por_maple = serializers.DecimalField(source="price_per_maple", max_digits=10, decimal_places=2)
    precio_por_paquete = serializers.DecimalField(
        source="price_per_package",
        max_digits=10,
        decimal_places=2,
        allow_null=True,
        required=False,
    )
    activo = serializers.BooleanField(source="is_active", required=False)
    descripcion = serializers.CharField(source="description", allow_blank=True, required=False)
    precio_publico = serializers.DecimalField(source="public_price", max_digits=10, decimal_places=2, read_only=True)
    stock_bajo = serializers.SerializerMethodField()
    maples_disponibles = serializers.SerializerMethodField()
    paquetes_disponibles = serializers.SerializerMethodField()
    maximo_maples = serializers.SerializerMethodField()
    maximo_paquetes = serializers.SerializerMethodField()
    disponible = serializers.SerializerMethodField()
    estado_label = serializers.SerializerMethodField()
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = EggInventory
        fields = [
            "id",
            "categoria_huevo",
            "stock_actual",
            "stock_minimo",
            "precio_por_maple",
            "precio_por_paquete",
            "activo",
            "descripcion",
            "precio_publico",
            "stock_bajo",
            "maples_disponibles",
            "paquetes_disponibles",
            "maximo_maples",
            "maximo_paquetes",
            "disponible",
            "estado_label",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = [
            "id",
            "stock_bajo",
            "maples_disponibles",
            "paquetes_disponibles",
            "maximo_maples",
            "maximo_paquetes",
            "disponible",
            "estado_label",
            "creado_en",
            "actualizado_en",
            "precio_publico",
        ]

    def get_stock_bajo(self, obj) -> bool:
        return obj.current_stock <= obj.minimum_stock

    def get_maples_disponibles(self, obj) -> int:
        return obj.available_maples

    def get_paquetes_disponibles(self, obj) -> int:
        return obj.available_packages

    def get_maximo_maples(self, obj) -> int:
        return obj.max_maples_allowed

    def get_maximo_paquetes(self, obj) -> int:
        return obj.max_packages_allowed

    def get_disponible(self, obj) -> bool:
        return obj.is_available_for_sale

    def get_estado_label(self, obj) -> str:
        if not obj.is_active:
            return "Inactivo"
        if obj.current_stock < EggInventory.EGGS_PER_MAPLE:
            return "Sin stock para venta"
        if obj.price_per_maple <= Decimal("0"):
            return "Precio no configurado"
        if obj.available_maples <= 2:
            return "Poco stock"
        return "Disponible"

class EggPriceSerializer(serializers.ModelSerializer):
    categoria_huevo = serializers.CharField()
    categoria_label = serializers.CharField(source="get_category_display", read_only=True)
    descripcion = serializers.CharField(source="description", read_only=True)
    activo = serializers.BooleanField(source="is_active", read_only=True)
    precio_por_maple = serializers.DecimalField(source="price_per_maple", max_digits=10, decimal_places=2)
    precio_por_paquete = serializers.DecimalField(
        source="price_per_package",
        max_digits=10,
        decimal_places=2,
        allow_null=True,
        required=False,
    )
    precio_publico = serializers.DecimalField(source="public_price", max_digits=10, decimal_places=2, read_only=True)
    stock_actual = serializers.SerializerMethodField()
    stock_huevos = serializers.IntegerField(source="current_stock", read_only=True)
    maples_disponibles = serializers.SerializerMethodField()
    paquetes_disponibles = serializers.SerializerMethodField()
    maximo_maples = serializers.SerializerMethodField()
    maximo_paquetes = serializers.SerializerMethodField()
    disponible = serializers.SerializerMethodField()
    estado_label = serializers.SerializerMethodField()
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = EggInventory
        fields = [
            "id",
            "categoria_huevo",
            "categoria_label",
            "descripcion",
            "activo",
            "precio_por_maple",
            "precio_por_paquete",
            "precio_publico",
            "stock_actual",
            "stock_huevos",
            "maples_disponibles",
            "paquetes_disponibles",
            "maximo_maples",
            "maximo_paquetes",
            "disponible",
            "estado_label",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = [
            "id",
            "categoria_label",
            "precio_publico",
            "stock_actual",
            "stock_huevos",
            "maples_disponibles",
            "paquetes_disponibles",
            "maximo_maples",
            "maximo_paquetes",
            "disponible",
            "estado_label",
            "creado_en",
            "actualizado_en",
        ]

    def validate_precio_por_maple(self, value):
        if value <= Decimal("0"):
            raise serializers.ValidationError("El precio por maple debe ser mayor a 0.")
        return value

    def validate_precio_por_paquete(self, value):
        if value is None:
            return value
        if value <= Decimal("0"):
            raise serializers.ValidationError("El precio por paquete debe ser mayor a 0.")
        return value

    def validate(self, attrs):
        price_per_maple = attrs.get("price_per_maple")
        if price_per_maple is None and self.instance is not None:
            price_per_maple = self.instance.price_per_maple

        if price_per_maple is not None and price_per_maple <= Decimal("0"):
            raise serializers.ValidationError(
                {"price_per_maple": "El precio por maple debe ser mayor a 0."}
            )

        return attrs

    def get_maples_disponibles(self, obj) -> int:
        return obj.available_maples

    def get_paquetes_disponibles(self, obj) -> int:
        return obj.available_packages

    def get_stock_actual(self, obj) -> int:
        return obj.current_stock

    def get_maximo_maples(self, obj) -> int:
        return obj.max_maples_allowed

    def get_maximo_paquetes(self, obj) -> int:
        return obj.max_packages_allowed

    def get_disponible(self, obj) -> bool:
        return obj.is_available_for_sale

    def get_estado_label(self, obj) -> str:
        if not obj.is_active:
            return "Inactivo"
        if obj.current_stock < EggInventory.EGGS_PER_MAPLE:
            return "Sin stock para venta"
        if obj.price_per_maple <= Decimal("0"):
            return "Precio no configurado"
        if obj.available_maples <= 2:
            return "Poco stock"
        return "Disponible"


class EggMovementSerializer(serializers.ModelSerializer):
    fecha = serializers.DateField(source="date", required=False)
    tipo_movimiento = serializers.CharField(source="movement_type")
    categoria_huevo = serializers.CharField()
    cantidad = serializers.IntegerField(source="quantity")
    descripcion = serializers.CharField(source="description", required=False, allow_blank=True)
    origen = serializers.CharField(source="source", required=False)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = EggMovement
        fields = [
            "id",
            "fecha",
            "tipo_movimiento",
            "categoria_huevo",
            "cantidad",
            "descripcion",
            "origen",
            "creado_por_id",
            "creado_en",
        ]
        read_only_fields = ["id", "creado_por_id", "creado_en"]

    def create(self, validated_data):
        request = self.context.get("request")
        return create_egg_movement(
            created_by=getattr(request, "user", None),
            **validated_data,
        )


class SupplySerializer(serializers.ModelSerializer):
    nombre = serializers.CharField(source="name")
    categoria = serializers.CharField(source="category")
    unidad = serializers.CharField(source="unit")
    stock_actual = serializers.DecimalField(source="current_stock", max_digits=12, decimal_places=2)
    stock_minimo = serializers.DecimalField(source="minimum_stock", max_digits=12, decimal_places=2)
    stock_bajo = serializers.SerializerMethodField()
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Supply
        fields = [
            "id",
            "nombre",
            "categoria",
            "unidad",
            "stock_actual",
            "stock_minimo",
            "stock_bajo",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "creado_en", "actualizado_en", "stock_bajo"]

    def get_stock_bajo(self, obj) -> bool:
        return obj.current_stock <= obj.minimum_stock

class SupplyMovementSerializer(serializers.ModelSerializer):
    insumo_id = serializers.PrimaryKeyRelatedField(source="supply", queryset=Supply.objects.all())
    fecha = serializers.DateField(source="date", required=False)
    tipo_movimiento = serializers.CharField(source="movement_type")
    cantidad = serializers.DecimalField(source="quantity", max_digits=12, decimal_places=2)
    descripcion = serializers.CharField(source="description", required=False, allow_blank=True)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = SupplyMovement
        fields = [
            "id",
            "insumo_id",
            "fecha",
            "tipo_movimiento",
            "cantidad",
            "descripcion",
            "creado_por_id",
            "creado_en",
        ]
        read_only_fields = ["id", "creado_por_id", "creado_en"]

    def create(self, validated_data):
        request = self.context.get("request")
        return create_supply_movement(
            created_by=getattr(request, "user", None),
            **validated_data,
        )


class EquipmentSerializer(serializers.ModelSerializer):
    nombre = serializers.CharField(source="name")
    tipo_equipo = serializers.CharField(source="equipment_type")
    cantidad = serializers.IntegerField(source="quantity")
    estado = serializers.CharField(source="status")
    fecha_compra = serializers.DateField(source="purchase_date", allow_null=True, required=False)
    observacion = serializers.CharField(source="observation", required=False, allow_blank=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Equipment
        fields = [
            "id",
            "nombre",
            "tipo_equipo",
            "cantidad",
            "estado",
            "fecha_compra",
            "observacion",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "creado_en", "actualizado_en"]
