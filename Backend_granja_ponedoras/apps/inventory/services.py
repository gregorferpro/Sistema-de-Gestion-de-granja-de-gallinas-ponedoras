from django.db import transaction
from rest_framework.exceptions import ValidationError

from apps.notifications.services import create_notification

from .models import EggInventory, EggMovement, MovementType, Supply, SupplyMovement


def _notify_low_egg_stock(inventory):
    if inventory.current_stock <= inventory.minimum_stock:
        create_notification(
            title="Stock bajo de huevos",
            message=f"La categoria {inventory.categoria_huevo} tiene stock {inventory.current_stock}.",
            notification_type="LOW_STOCK",
        )


def _notify_low_supply_stock(supply):
    if supply.current_stock <= supply.minimum_stock:
        create_notification(
            title="Stock bajo de insumo",
            message=f"{supply.name} tiene stock {supply.current_stock} {supply.unit}.",
            notification_type="LOW_STOCK",
        )


@transaction.atomic
def create_egg_movement(
    *,
    categoria_huevo,
    quantity,
    movement_type,
    source="MANUAL",
    description="",
    created_by=None,
    date=None,
):
    if quantity <= 0:
        raise ValidationError({"quantity": "La cantidad debe ser mayor a cero."})

    inventory, _ = EggInventory.objects.select_for_update().get_or_create(
        categoria_huevo=categoria_huevo,
        defaults={"current_stock": 0, "minimum_stock": 0},
    )

    if movement_type == MovementType.IN:
        inventory.current_stock += quantity
    elif movement_type == MovementType.OUT:
        if inventory.current_stock < quantity:
            raise ValidationError(
                {
                    "quantity": (
                        f"Stock insuficiente para {categoria_huevo}. "
                        f"Disponible: {inventory.current_stock}."
                    )
                }
            )
        inventory.current_stock -= quantity
    elif movement_type == MovementType.ADJUSTMENT:
        inventory.current_stock = quantity

    inventory.save(update_fields=["current_stock", "updated_at"])
    movement_data = {
        "movement_type": movement_type,
        "categoria_huevo": categoria_huevo,
        "quantity": quantity,
        "description": description,
        "source": source,
        "created_by": created_by,
    }
    if date:
        movement_data["date"] = date
    movement = EggMovement.objects.create(**movement_data)
    _notify_low_egg_stock(inventory)
    return movement


@transaction.atomic
def create_supply_movement(*, supply, quantity, movement_type, description="", created_by=None, date=None):
    if quantity <= 0:
        raise ValidationError({"quantity": "La cantidad debe ser mayor a cero."})

    locked_supply = Supply.objects.select_for_update().get(pk=supply.pk)
    if movement_type == MovementType.IN:
        locked_supply.current_stock += quantity
    elif movement_type == MovementType.OUT:
        if locked_supply.current_stock < quantity:
            raise ValidationError(
                {"quantity": f"Stock insuficiente para {locked_supply.name}. Disponible: {locked_supply.current_stock}."}
            )
        locked_supply.current_stock -= quantity
    elif movement_type == MovementType.ADJUSTMENT:
        locked_supply.current_stock = quantity

    locked_supply.save(update_fields=["current_stock", "updated_at"])
    movement_data = {
        "supply": locked_supply,
        "movement_type": movement_type,
        "quantity": quantity,
        "description": description,
        "created_by": created_by,
    }
    if date:
        movement_data["date"] = date
    movement = SupplyMovement.objects.create(**movement_data)
    _notify_low_supply_stock(locked_supply)
    return movement
