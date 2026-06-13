from decimal import Decimal

from django.db import transaction
from django.db.models import Q
from rest_framework import serializers

from apps.clients.models import Client
from apps.flocks.models import FlockBatch
from apps.inventory.models import EggMovement, MovementType
from apps.orders.models import Order
from apps.inventory.services import create_egg_movement

from .models import Sale, SaleDetail


def infer_batch_for_sale_date(*, sale_date, explicit_batch=None):
    if explicit_batch is not None:
        return explicit_batch

    dated_batch = (
        FlockBatch.objects.filter(start_date__lte=sale_date)
        .filter(Q(end_date__isnull=True) | Q(end_date__gte=sale_date))
        .order_by("-start_date")
        .first()
    )
    if dated_batch is not None:
        return dated_batch

    return (
        FlockBatch.objects.filter(status=FlockBatch.Status.ACTIVE)
        .order_by("-start_date")
        .first()
    )


def recalculate_sale_total(sale: Sale) -> None:
    sale.total = sum((detail.subtotal for detail in sale.details.all()), start=Decimal("0.00"))
    sale.save(update_fields=["total"])


class SaleDetailSerializer(serializers.ModelSerializer):
    venta_id = serializers.PrimaryKeyRelatedField(source="sale", queryset=Sale.objects.all(), required=False)
    lote_id = serializers.PrimaryKeyRelatedField(
        source="batch",
        queryset=FlockBatch.objects.all(),
        required=False,
        allow_null=True,
    )
    categoria_huevo = serializers.CharField(source="egg_category")
    cantidad = serializers.IntegerField(source="quantity")
    precio_unitario = serializers.DecimalField(source="unit_price", max_digits=10, decimal_places=2)

    class Meta:
        model = SaleDetail
        fields = ["id", "venta_id", "lote_id", "categoria_huevo", "cantidad", "precio_unitario", "subtotal"]
        read_only_fields = ["id", "subtotal"]
        validators = []

    def validate(self, attrs):
        sale = attrs.get("sale") or getattr(self.instance, "sale", None)
        egg_category = attrs.get("egg_category", getattr(self.instance, "egg_category", None))
        if sale is not None and egg_category:
            duplicate_qs = SaleDetail.objects.filter(sale=sale, egg_category=egg_category)
            if self.instance is not None:
                duplicate_qs = duplicate_qs.exclude(pk=self.instance.pk)
            if duplicate_qs.exists():
                raise serializers.ValidationError(
                    {"egg_category": "La categoria ya existe en los detalles de esta venta."}
                )
        return attrs

    @transaction.atomic
    def create(self, validated_data):
        if "sale" not in validated_data:
            raise serializers.ValidationError({"venta_id": "La venta es requerida."})

        sale = validated_data["sale"]
        resolved_batch = infer_batch_for_sale_date(
            sale_date=sale.date,
            explicit_batch=validated_data.pop("batch", None),
        )
        detail = SaleDetail.objects.create(batch=resolved_batch, **validated_data)

        if sale.origin == Sale.Origin.DIRECT:
            create_egg_movement(
                categoria_huevo=detail.egg_category,
                quantity=detail.quantity,
                movement_type=MovementType.OUT,
                source=EggMovement.Source.SALE,
                description=f"Venta #{detail.sale_id}",
                created_by=detail.sale.created_by,
            )

        recalculate_sale_total(detail.sale)
        return detail

    @transaction.atomic
    def update(self, instance, validated_data):
        if instance.sale.origin == Sale.Origin.ORDER:
            raise serializers.ValidationError(
                {"sale": "No se puede editar detalle de una venta generada desde pedido."}
            )

        old_category = instance.egg_category
        old_quantity = instance.quantity

        resolved_batch = infer_batch_for_sale_date(
            sale_date=instance.sale.date,
            explicit_batch=validated_data.pop("batch", instance.batch),
        )
        validated_data["batch"] = resolved_batch
        updated_detail = super().update(instance, validated_data)

        new_category = updated_detail.egg_category
        new_quantity = updated_detail.quantity

        if old_category == new_category:
            difference = new_quantity - old_quantity
            if difference > 0:
                create_egg_movement(
                    categoria_huevo=new_category,
                    quantity=difference,
                    movement_type=MovementType.OUT,
                    source=EggMovement.Source.SALE,
                    description=f"Ajuste de detalle de venta #{updated_detail.id}",
                    created_by=updated_detail.sale.created_by,
                )
            elif difference < 0:
                create_egg_movement(
                    categoria_huevo=new_category,
                    quantity=abs(difference),
                    movement_type=MovementType.IN,
                    source=EggMovement.Source.SALE,
                    description=f"Compensacion de detalle de venta #{updated_detail.id}",
                    created_by=updated_detail.sale.created_by,
                )
        else:
            create_egg_movement(
                categoria_huevo=old_category,
                quantity=old_quantity,
                movement_type=MovementType.IN,
                source=EggMovement.Source.SALE,
                description=f"Compensacion por cambio de categoria en detalle de venta #{updated_detail.id}",
                created_by=updated_detail.sale.created_by,
            )
            create_egg_movement(
                categoria_huevo=new_category,
                quantity=new_quantity,
                movement_type=MovementType.OUT,
                source=EggMovement.Source.SALE,
                description=f"Aplicacion por cambio de categoria en detalle de venta #{updated_detail.id}",
                created_by=updated_detail.sale.created_by,
            )

        recalculate_sale_total(updated_detail.sale)
        return updated_detail


class SaleSerializer(serializers.ModelSerializer):
    detalles = SaleDetailSerializer(source="details", many=True, required=False)
    cliente_id = serializers.PrimaryKeyRelatedField(source="client", queryset=Client.objects.all())
    cliente_nombre = serializers.CharField(source="client.name", read_only=True)
    pedido_id = serializers.PrimaryKeyRelatedField(source="order", queryset=Order.objects.all(), required=False, allow_null=True)
    fecha = serializers.DateField(source="date", required=False)
    metodo_pago = serializers.CharField(source="payment_method", required=False)
    origen = serializers.CharField(source="origin", required=False)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = Sale
        fields = [
            "id",
            "cliente_id",
            "cliente_nombre",
            "pedido_id",
            "fecha",
            "metodo_pago",
            "total",
            "origen",
            "creado_por_id",
            "creado_en",
            "detalles",
        ]
        read_only_fields = ["id", "cliente_nombre", "total", "creado_por_id", "creado_en"]

    def validate(self, attrs):
        details_data = attrs.get("details")
        if details_data is not None:
            self._validate_unique_categories(details_data)
        return attrs

    @transaction.atomic
    def create(self, validated_data):
        details_data = validated_data.pop("details", [])
        self._validate_unique_categories(details_data)
        request = self.context.get("request")
        sale = Sale.objects.create(created_by=getattr(request, "user", None), **validated_data)
        for detail_data in details_data:
            resolved_batch = infer_batch_for_sale_date(
                sale_date=sale.date,
                explicit_batch=detail_data.pop("batch", None),
            )
            detail = SaleDetail.objects.create(
                sale=sale,
                batch=resolved_batch,
                **detail_data,
            )
            if sale.origin == Sale.Origin.DIRECT:
                create_egg_movement(
                    categoria_huevo=detail.egg_category,
                    quantity=detail.quantity,
                    movement_type=MovementType.OUT,
                    source=EggMovement.Source.SALE,
                    description=f"Venta #{sale.id}",
                    created_by=sale.created_by,
                )
        recalculate_sale_total(sale)
        return sale

    @transaction.atomic
    def update(self, instance, validated_data):
        details_data = validated_data.pop("details", None)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()

        if details_data is not None:
            self._validate_unique_categories(details_data)
            if instance.origin == Sale.Origin.ORDER:
                raise serializers.ValidationError(
                    {"details": "No se puede editar detalle de una venta generada desde pedido."}
                )

            for detail in instance.details.all():
                create_egg_movement(
                    categoria_huevo=detail.egg_category,
                    quantity=detail.quantity,
                    movement_type=MovementType.IN,
                    source=EggMovement.Source.SALE,
                    description=f"Compensacion por edicion de venta #{instance.id}",
                    created_by=instance.created_by,
                )
            instance.details.all().delete()

            for detail_data in details_data:
                resolved_batch = infer_batch_for_sale_date(
                    sale_date=instance.date,
                    explicit_batch=detail_data.pop("batch", None),
                )
                detail = SaleDetail.objects.create(
                    sale=instance,
                    batch=resolved_batch,
                    **detail_data,
                )
                create_egg_movement(
                    categoria_huevo=detail.egg_category,
                    quantity=detail.quantity,
                    movement_type=MovementType.OUT,
                    source=EggMovement.Source.SALE,
                    description=f"Aplicacion por edicion de venta #{instance.id}",
                    created_by=instance.created_by,
                )

        recalculate_sale_total(instance)
        return instance

    def _validate_unique_categories(self, details_data):
        categories = [
            str(detail.get("egg_category", "")).strip().upper()
            for detail in details_data
            if detail.get("egg_category")
        ]
        duplicated = {category for category in categories if categories.count(category) > 1}
        if duplicated:
            duplicated_labels = ", ".join(sorted(duplicated))
            raise serializers.ValidationError(
                {
                    "details": (
                        "No se puede repetir categoria en los detalles de una misma venta: "
                        f"{duplicated_labels}."
                    )
                }
            )
