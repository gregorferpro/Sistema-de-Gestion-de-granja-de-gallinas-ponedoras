from django.db import transaction
from django.db.models import Sum
from rest_framework import serializers

from apps.flocks.models import FlockBatch
from apps.inventory.models import EggInventory, EggMovement, MovementType
from apps.inventory.services import create_egg_movement

from .models import DailyProduction, ProductionDetail


class ProductionDetailSerializer(serializers.ModelSerializer):
    produccion_id = serializers.PrimaryKeyRelatedField(
        source="production",
        queryset=DailyProduction.objects.all(),
        required=False,
    )
    categoria_huevo = serializers.CharField(source="egg_category")
    cantidad = serializers.IntegerField(source="quantity")

    class Meta:
        model = ProductionDetail
        fields = ["id", "produccion_id", "categoria_huevo", "cantidad"]
        read_only_fields = ["id"]
        validators = []

    def validate(self, attrs):
        production = attrs.get("production") or getattr(self.instance, "production", None)
        egg_category = attrs.get("egg_category", getattr(self.instance, "egg_category", None))

        if (
            self.instance is not None
            and "production" in attrs
            and attrs["production"] != self.instance.production
        ):
            raise serializers.ValidationError(
                {"production": "No se puede cambiar la produccion de un detalle existente."}
            )

        if production is not None and egg_category:
            duplicate_qs = ProductionDetail.objects.filter(
                production=production,
                egg_category=egg_category,
            )
            if self.instance is not None:
                duplicate_qs = duplicate_qs.exclude(pk=self.instance.pk)
            if duplicate_qs.exists():
                raise serializers.ValidationError(
                    {
                        "egg_category": (
                            "Ya existe un detalle de esta categoria en la produccion seleccionada."
                        )
                    }
                )
        return attrs

    @transaction.atomic
    def create(self, validated_data):
        if "production" not in validated_data:
            raise serializers.ValidationError({"produccion_id": "La produccion es requerida."})
        detail = super().create(validated_data)
        request = self.context.get("request")
        create_egg_movement(
            categoria_huevo=detail.egg_category,
            quantity=detail.quantity,
            movement_type=MovementType.IN,
            source=EggMovement.Source.PRODUCTION,
            description=f"Produccion diaria {detail.production_id}",
            created_by=getattr(request, "user", None) or detail.production.created_by,
        )
        self._sync_production_snapshot(detail.production)
        return detail

    @transaction.atomic
    def update(self, instance, validated_data):
        request = self.context.get("request")
        old_category = instance.egg_category
        old_quantity = instance.quantity

        updated_detail = super().update(instance, validated_data)
        new_category = updated_detail.egg_category
        new_quantity = updated_detail.quantity

        if old_category == new_category:
            difference = new_quantity - old_quantity
            if difference > 0:
                create_egg_movement(
                    categoria_huevo=new_category,
                    quantity=difference,
                    movement_type=MovementType.IN,
                    source=EggMovement.Source.PRODUCTION,
                    description=f"Ajuste de detalle de produccion #{updated_detail.id}",
                    created_by=getattr(request, "user", None) or updated_detail.production.created_by,
                )
            elif difference < 0:
                create_egg_movement(
                    categoria_huevo=new_category,
                    quantity=abs(difference),
                    movement_type=MovementType.OUT,
                    source=EggMovement.Source.PRODUCTION,
                    description=f"Ajuste de detalle de produccion #{updated_detail.id}",
                    created_by=getattr(request, "user", None) or updated_detail.production.created_by,
                )
        else:
            create_egg_movement(
                categoria_huevo=old_category,
                quantity=old_quantity,
                movement_type=MovementType.OUT,
                source=EggMovement.Source.PRODUCTION,
                description=f"Reversion por cambio de categoria en detalle de produccion #{updated_detail.id}",
                created_by=getattr(request, "user", None) or updated_detail.production.created_by,
            )
            create_egg_movement(
                categoria_huevo=new_category,
                quantity=new_quantity,
                movement_type=MovementType.IN,
                source=EggMovement.Source.PRODUCTION,
                description=f"Aplicacion por cambio de categoria en detalle de produccion #{updated_detail.id}",
                created_by=getattr(request, "user", None) or updated_detail.production.created_by,
            )

        self._sync_production_snapshot(updated_detail.production)
        return updated_detail

    def _sync_production_snapshot(self, production: DailyProduction) -> None:
        production.current_stock = EggInventory.objects.aggregate(total=Sum("current_stock"))["total"] or 0
        production.save(update_fields=["current_stock"])


class DailyProductionSerializer(serializers.ModelSerializer):
    details = ProductionDetailSerializer(many=True, required=False)
    lote_id = serializers.PrimaryKeyRelatedField(source="batch", queryset=FlockBatch.objects.all())
    lote_codigo = serializers.CharField(source="batch.code", read_only=True)
    fecha = serializers.DateField(source="date")
    stock_anterior = serializers.IntegerField(source="previous_stock", read_only=True)
    stock_actual = serializers.IntegerField(source="current_stock", read_only=True)
    total_cantidad = serializers.SerializerMethodField()
    observacion = serializers.CharField(source="observation", required=False, allow_blank=True)
    creado_por_id = serializers.PrimaryKeyRelatedField(source="created_by", read_only=True)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = DailyProduction
        fields = [
            "id",
            "lote_id",
            "lote_codigo",
            "fecha",
            "stock_anterior",
            "stock_actual",
            "total_cantidad",
            "observacion",
            "creado_por_id",
            "creado_en",
            "details",
        ]
        read_only_fields = [
            "id",
            "lote_codigo",
            "stock_anterior",
            "stock_actual",
            "total_cantidad",
            "creado_por_id",
            "creado_en",
        ]

    def get_total_cantidad(self, obj) -> int:
        return obj.details.aggregate(total=Sum("quantity"))["total"] or 0

    def validate(self, attrs):
        batch = attrs.get("batch") or getattr(self.instance, "batch", None)
        if batch and batch.status != FlockBatch.Status.ACTIVE:
            raise serializers.ValidationError({"lote_id": "Debe seleccionar un lote activo."})
        details_data = attrs.get("details")
        if details_data is not None:
            self._validate_unique_categories(details_data)
        return attrs

    @transaction.atomic
    def create(self, validated_data):
        details_data = validated_data.pop("details", [])
        self._validate_unique_categories(details_data)
        previous_stock = EggInventory.objects.aggregate(total=Sum("current_stock"))["total"] or 0
        production = DailyProduction.objects.create(previous_stock=previous_stock, **validated_data)
        for detail_data in details_data:
            detail = ProductionDetail.objects.create(production=production, **detail_data)
            create_egg_movement(
                categoria_huevo=detail.egg_category,
                quantity=detail.quantity,
                movement_type=MovementType.IN,
                source=EggMovement.Source.PRODUCTION,
                description=f"Produccion diaria {production.id}",
                created_by=production.created_by,
            )
        production.current_stock = EggInventory.objects.aggregate(total=Sum("current_stock"))["total"] or 0
        production.save(update_fields=["current_stock"])
        return production

    @transaction.atomic
    def update(self, instance, validated_data):
        details_data = validated_data.pop("details", None)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()

        if details_data is not None:
            self._validate_unique_categories(details_data)
            created_by = getattr(self.context.get("request"), "user", None) or instance.created_by

            for detail in instance.details.all():
                create_egg_movement(
                    categoria_huevo=detail.egg_category,
                    quantity=detail.quantity,
                    movement_type=MovementType.OUT,
                    source=EggMovement.Source.PRODUCTION,
                    description=f"Reversion por edicion de produccion diaria {instance.id}",
                    created_by=created_by,
                )
            instance.details.all().delete()

            for detail_data in details_data:
                created_detail = ProductionDetail.objects.create(
                    production=instance,
                    **detail_data,
                )
                create_egg_movement(
                    categoria_huevo=created_detail.egg_category,
                    quantity=created_detail.quantity,
                    movement_type=MovementType.IN,
                    source=EggMovement.Source.PRODUCTION,
                    description=f"Aplicacion por edicion de produccion diaria {instance.id}",
                    created_by=created_by,
                )

        instance.current_stock = EggInventory.objects.aggregate(total=Sum("current_stock"))["total"] or 0
        instance.save(update_fields=["current_stock"])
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
                        "No se puede repetir categoria en los detalles de una misma produccion: "
                        f"{duplicated_labels}."
                    )
                }
            )
