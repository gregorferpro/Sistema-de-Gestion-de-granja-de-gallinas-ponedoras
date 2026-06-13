from decimal import Decimal

from django.db import transaction
from rest_framework import serializers

from apps.clients.models import Client
from apps.clients.serializers import ClientSerializer
from apps.inventory.models import EggInventory
from apps.notifications.services import create_notification, notify_roles

from .models import DeliveryLocation, Order, OrderDetail


class DeliveryLocationSerializer(serializers.ModelSerializer):
    cliente_id = serializers.PrimaryKeyRelatedField(source="client", queryset=Client.objects.all(), required=False)
    direccion = serializers.CharField(source="address")
    referencia = serializers.CharField(source="reference", required=False, allow_blank=True)
    latitud = serializers.DecimalField(
        source="latitude",
        max_digits=9,
        decimal_places=6,
        allow_null=True,
        required=False,
    )
    longitud = serializers.DecimalField(
        source="longitude",
        max_digits=9,
        decimal_places=6,
        allow_null=True,
        required=False,
    )
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = DeliveryLocation
        fields = ["id", "cliente_id", "direccion", "referencia", "latitud", "longitud", "creado_en"]
        read_only_fields = ["id", "creado_en"]
        extra_kwargs = {"cliente_id": {"required": False}}


class OrderDetailSerializer(serializers.ModelSerializer):
    pedido_id = serializers.PrimaryKeyRelatedField(source="order", queryset=Order.objects.all(), required=False)
    categoria_huevo = serializers.CharField(source="egg_category")
    tipo_unidad = serializers.CharField(source="unit_type", required=False, allow_blank=True)
    cantidad = serializers.IntegerField(source="quantity", required=False)
    cantidad_huevos = serializers.IntegerField(source="eggs_quantity", read_only=True)
    precio_unitario = serializers.DecimalField(
        source="unit_price",
        max_digits=10,
        decimal_places=2,
        required=False,
    )
    subtotal = serializers.DecimalField(max_digits=12, decimal_places=2, read_only=True)

    class Meta:
        model = OrderDetail
        fields = [
            "id",
            "pedido_id",
            "categoria_huevo",
            "tipo_unidad",
            "cantidad",
            "cantidad_huevos",
            "precio_unitario",
            "subtotal",
        ]
        read_only_fields = ["id", "cantidad_huevos", "subtotal"]
        extra_kwargs = {
            "cantidad": {"required": False},
        }

    def create(self, validated_data):
        if "order" not in validated_data:
            raise serializers.ValidationError({"pedido_id": "El pedido es requerido."})
        return super().create(validated_data)


class OrderSerializer(serializers.ModelSerializer):
    detalles = OrderDetailSerializer(source="details", many=True, required=False)
    detalle_pedido = serializers.ListField(
        child=serializers.DictField(),
        write_only=True,
        required=False,
    )
    ubicacion_entrega = DeliveryLocationSerializer(source="delivery_location", required=False, allow_null=True)
    ubicacion_entrega_id = serializers.PrimaryKeyRelatedField(
        queryset=DeliveryLocation.objects.all(),
        source="delivery_location",
        write_only=True,
        required=False,
        allow_null=True,
    )
    cliente_id = serializers.PrimaryKeyRelatedField(source="client", queryset=Client.objects.all(), required=False)
    cliente_data = ClientSerializer(source="client_data", write_only=True, required=False)
    cliente_nombre = serializers.CharField(source="client.name", read_only=True)
    fecha_pedido = serializers.DateField(source="order_date", required=False)
    fecha_entrega = serializers.DateField(source="delivery_date", allow_null=True, required=False)
    hora_entrega = serializers.TimeField(source="delivery_time", allow_null=True, required=False)
    metodo_pago = serializers.CharField(source="payment_method", required=False)
    estado = serializers.CharField(source="status", read_only=True)
    observacion = serializers.CharField(source="observation", required=False, allow_blank=True)
    inventario_descontado = serializers.BooleanField(source="inventory_deducted", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Order
        fields = [
            "id",
            "cliente_id",
            "cliente_nombre",
            "cliente_data",
            "ubicacion_entrega",
            "ubicacion_entrega_id",
            "fecha_pedido",
            "fecha_entrega",
            "hora_entrega",
            "metodo_pago",
            "estado",
            "total",
            "observacion",
            "inventario_descontado",
            "creado_en",
            "actualizado_en",
            "detalles",
            "detalle_pedido",
        ]
        read_only_fields = ["id", "estado", "total", "inventario_descontado", "creado_en", "actualizado_en"]

    def _resolve_client(self, validated_data):
        client = validated_data.pop("client", None)
        client_data = validated_data.pop("client_data", None)
        request = self.context.get("request")
        user = getattr(request, "user", None)

        if client:
            return client
        if user and getattr(user, "role", None) == "CLIENT":
            existing_client = Client.objects.filter(user=user).first()
            if existing_client:
                return existing_client
            return Client.objects.create(
                user=user,
                name=user.get_full_name() or user.username,
                email=user.email,
                phone=getattr(user, "phone", ""),
                client_type=Client.ClientType.FINAL_CONSUMER,
            )
        if client_data:
            return Client.objects.create(**client_data)
        raise serializers.ValidationError({"cliente": "Debe indicar un cliente o datos de cliente."})

    def _resolve_delivery_location(self, client, delivery_location_data):
        if not delivery_location_data:
            return None
        if isinstance(delivery_location_data, DeliveryLocation):
            return delivery_location_data
        delivery_location_data.pop("client", None)
        return DeliveryLocation.objects.create(client=client, **delivery_location_data)

    def _normalize_unit_type(self, raw_value, *, is_client):
        if raw_value is None or str(raw_value).strip() == "":
            return OrderDetail.UnitType.MAPLE if is_client else OrderDetail.UnitType.EGG

        normalized = str(raw_value).strip().upper()
        mapping = {
            "UNIDAD": OrderDetail.UnitType.EGG,
            "EGG": OrderDetail.UnitType.EGG,
            "UNIT": OrderDetail.UnitType.EGG,
            "MAPLE": OrderDetail.UnitType.MAPLE,
            "MAPLES": OrderDetail.UnitType.MAPLE,
            "PAQUETE": OrderDetail.UnitType.PACKAGE,
            "PAQUETES": OrderDetail.UnitType.PACKAGE,
            "PACKAGE": OrderDetail.UnitType.PACKAGE,
            "PACKAGES": OrderDetail.UnitType.PACKAGE,
        }
        if normalized in mapping:
            return mapping[normalized]
        raise serializers.ValidationError({"tipo_unidad": "Unidad de compra no valida."})

    def _to_positive_int(self, raw_value, *, field_name):
        try:
            value = int(str(raw_value).strip())
        except (TypeError, ValueError):
            raise serializers.ValidationError({field_name: "Debe ser un numero entero valido."})

        if value <= 0:
            raise serializers.ValidationError({field_name: "Debe ser mayor a 0."})
        return value

    def _resolve_unit_price(self, *, inventory_item, unit_type, provided_unit_price):
        if inventory_item is None:
            if provided_unit_price is None:
                return Decimal("0")
            return Decimal(str(provided_unit_price))

        if unit_type == OrderDetail.UnitType.MAPLE:
            return Decimal(inventory_item.price_per_maple)
        if unit_type == OrderDetail.UnitType.PACKAGE:
            if inventory_item.price_per_package is not None:
                return Decimal(inventory_item.price_per_package)
            return Decimal(inventory_item.price_per_maple) * Decimal("10")

        if provided_unit_price is not None:
            return Decimal(str(provided_unit_price))
        if inventory_item and inventory_item.public_price:
            return Decimal(str(inventory_item.public_price))
        return Decimal("0")

    def _eggs_for(self, *, unit_type, quantity):
        if unit_type == OrderDetail.UnitType.MAPLE:
            return quantity * EggInventory.EGGS_PER_MAPLE
        if unit_type == OrderDetail.UnitType.PACKAGE:
            return quantity * EggInventory.EGGS_PER_PACKAGE
        return quantity

    def _extract_details_data(self, validated_data, *, allow_missing):
        details_data = validated_data.pop("details", None)
        alias_data = validated_data.pop("detalle_pedido", None)

        if details_data is None and alias_data is not None:
            details_data = alias_data

        if details_data is None:
            initial_alias = self.initial_data.get("detalle_pedido")
            if initial_alias is not None:
                details_data = initial_alias

        if details_data is None and allow_missing:
            return None
        return details_data or []

    def _normalize_details_data(self, details_data):
        if not details_data:
            raise serializers.ValidationError({"detalle_pedido": "Debes agregar al menos un item al pedido."})

        request = self.context.get("request")
        user = getattr(request, "user", None)
        is_client = getattr(user, "role", None) == "CLIENT"

        requested_categories = {
            str(detail.get("egg_category", detail.get("categoria_huevo", "")))
            .strip()
            .upper()
            for detail in details_data
        }
        requested_categories.discard("")

        inventory_by_category = {
            item.categoria_huevo: item
            for item in EggInventory.objects.filter(
                categoria_huevo__in=requested_categories
            )
        }

        normalized_details = []
        max_unit_eggs = EggInventory.MAX_MAPLES_PER_ORDER * EggInventory.EGGS_PER_MAPLE
        for detail in details_data:
            normalized = dict(detail)
            category = str(
                normalized.get("egg_category", normalized.get("categoria_huevo", ""))
            ).strip().upper()
            if not category:
                raise serializers.ValidationError({"categoria_huevo": "La categoria es obligatoria."})

            quantity_input = normalized.get(
                "unit_quantity",
                normalized.get("quantity", normalized.get("cantidad")),
            )
            quantity = self._to_positive_int(quantity_input, field_name="quantity")
            unit_type = self._normalize_unit_type(
                normalized.get("unit_type", normalized.get("tipo_unidad")),
                is_client=is_client,
            )
            eggs_quantity = self._eggs_for(unit_type=unit_type, quantity=quantity)
            inventory_item = inventory_by_category.get(category)

            if is_client:
                if unit_type == OrderDetail.UnitType.EGG and quantity > max_unit_eggs:
                    raise serializers.ValidationError(
                        {
                            "quantity": (
                                f"Maximo permitido: {max_unit_eggs} unidades por pedido."
                            )
                        }
                    )
                if unit_type == OrderDetail.UnitType.MAPLE and quantity > EggInventory.MAX_MAPLES_PER_ORDER:
                    raise serializers.ValidationError(
                        {
                            "quantity": (
                                f"Maximo permitido: {EggInventory.MAX_MAPLES_PER_ORDER} maples por pedido."
                            )
                        }
                    )
                if unit_type == OrderDetail.UnitType.PACKAGE and quantity > EggInventory.MAX_PACKAGES_PER_ORDER:
                    raise serializers.ValidationError(
                        {
                            "quantity": (
                                f"Maximo permitido: {EggInventory.MAX_PACKAGES_PER_ORDER} paquetes por pedido."
                            )
                        }
                    )
                if inventory_item is None:
                    raise serializers.ValidationError(
                        {"categoria_huevo": f"La categoria {category} no tiene inventario configurado."}
                    )
                if not inventory_item.is_active:
                    raise serializers.ValidationError(
                        {"categoria_huevo": f"La categoria {category} esta inactiva para venta."}
                    )
                if (
                    unit_type != OrderDetail.UnitType.EGG
                    and inventory_item.current_stock < EggInventory.EGGS_PER_MAPLE
                ):
                    raise serializers.ValidationError(
                        {"categoria_huevo": f"La categoria {category} no tiene stock para venta minima de 1 maple."}
                    )
                if eggs_quantity > inventory_item.current_stock:
                    raise serializers.ValidationError(
                        {
                            "quantity": (
                                f"Stock insuficiente para {category}. Disponible: {inventory_item.current_stock} huevos."
                            )
                        }
                    )

            resolved_price = self._resolve_unit_price(
                inventory_item=inventory_item,
                unit_type=unit_type,
                provided_unit_price=normalized.get(
                    "unit_price",
                    normalized.get("precio_unitario"),
                ),
            )
            if resolved_price <= Decimal("0"):
                raise serializers.ValidationError(
                    {"precio_unitario": f"La categoria {category} no tiene precio configurado para la unidad seleccionada."}
                )

            normalized_details.append(
                {
                    "egg_category": category,
                    "unit_type": unit_type,
                    "quantity": quantity,
                    "unit_price": resolved_price,
                }
            )

        return normalized_details

    @transaction.atomic
    def create(self, validated_data):
        details_data = self._extract_details_data(validated_data, allow_missing=False)
        delivery_location_data = validated_data.pop("delivery_location", None)
        client = self._resolve_client(validated_data)
        details_data = self._normalize_details_data(details_data)
        delivery_location = self._resolve_delivery_location(client, delivery_location_data)
        order = Order.objects.create(client=client, delivery_location=delivery_location, **validated_data)
        total = 0
        for detail_data in details_data:
            detail = OrderDetail.objects.create(order=order, **detail_data)
            total += detail.subtotal
        order.total = total
        order.save(update_fields=["total"])
        notify_roles(
            title="Nuevo pedido",
            message=f"Pedido #{order.id} recibido de {client.name}.",
            notification_type="NEW_ORDER",
            roles=["SUPERUSER", "OPERATOR"],
        )
        return order

    @transaction.atomic
    def update(self, instance, validated_data):
        details_data = self._extract_details_data(validated_data, allow_missing=True)
        delivery_location_data = validated_data.pop("delivery_location", None)
        validated_data.pop("client_data", None)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        if delivery_location_data:
            instance.delivery_location = self._resolve_delivery_location(instance.client, delivery_location_data)
        instance.save()
        if details_data is not None:
            details_data = self._normalize_details_data(details_data)
            instance.details.all().delete()
            total = 0
            for detail_data in details_data:
                detail = OrderDetail.objects.create(order=instance, **detail_data)
                total += detail.subtotal
            instance.total = total
            instance.save(update_fields=["total", "updated_at"])
        return instance

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        representation["detalle_pedido"] = representation.get("detalles", [])
        return representation


def notify_order_status(order):
    try:
        status_label = Order.Status(order.status).label
    except ValueError:
        status_label = order.status
    if order.client.user:
        create_notification(
            user=order.client.user,
            title="Estado de pedido actualizado",
            message=f"Tu pedido #{order.id} ahora está {status_label}.",
            notification_type="ORDER_STATUS",
        )
