from decimal import Decimal

from django.contrib.auth import get_user_model
from django.db import transaction
from django.utils import timezone

from apps.clients.models import Client
from apps.flocks.models import FlockBatch, FlockStage
from apps.inventory.models import EggCategory, EggInventory, Equipment, Supply
from apps.orders.models import DeliveryLocation, Order, OrderDetail


def _ensure_user(username, password, role, email, first_name="", last_name=""):
    User = get_user_model()
    user, created = User.objects.get_or_create(
        username=username,
        defaults={
            "email": email,
            "role": role,
            "first_name": first_name,
            "last_name": last_name,
            "is_staff": role == "SUPERUSER",
            "is_superuser": role == "SUPERUSER",
        },
    )
    user.email = email
    user.role = role
    user.first_name = first_name
    user.last_name = last_name
    if role == "SUPERUSER":
        user.is_staff = True
        user.is_superuser = True
    else:
        user.is_staff = False
        user.is_superuser = False
    user.is_active = True
    # Keep deterministic credentials in development every time seed runs.
    user.set_password(password)
    user.save()
    return user


@transaction.atomic
def run():
    admin = _ensure_user("admin", "admin123", "SUPERUSER", "admin@granja.local", "Admin", "Granja")
    operador = _ensure_user(
        "operador",
        "operador123",
        "OPERATOR",
        "operador@granja.local",
        "Operador",
        "Principal",
    )
    cliente_user = _ensure_user(
        "cliente",
        "cliente123",
        "CLIENT",
        "cliente@granja.local",
        "Cliente",
        "Demo",
    )

    egg_defaults = {
        EggCategory.FIRST: ("32.00", "Huevos grandes y de calidad premium."),
        EggCategory.SECOND: ("28.00", "Excelente calidad para el dia a dia."),
        EggCategory.THIRD: ("24.00", "Ideal para cocina y reposteria."),
        EggCategory.FOURTH: ("21.00", "Perfecto para consumo diario."),
        EggCategory.FIFTH: ("18.00", "Opcion economica para negocios."),
        EggCategory.CRACKED: ("15.00", "Categoria picado para industria y panaderia."),
        EggCategory.STAINED: ("14.00", "Categoria manchado para usos especiales."),
        EggCategory.EXTRA: ("36.00", "Seleccion especial de calidad superior."),
    }
    for category, (price_text, description) in egg_defaults.items():
        price = Decimal(price_text)
        EggInventory.objects.get_or_create(
            categoria_huevo=category,
            defaults={
                "current_stock": 900,
                "minimum_stock": 60,
                "price_per_maple": price,
                "price_per_package": price * Decimal("10"),
                "public_price": price,
                "description": description,
                "is_active": True,
            },
        )

    batch, _ = FlockBatch.objects.get_or_create(
        code="LOTE-001",
        defaults={
            "start_date": timezone.localdate(),
            "initial_quantity": 500,
            "current_quantity": 500,
            "stage": FlockStage.PRODUCTION,
            "status": FlockBatch.Status.ACTIVE,
        },
    )

    cliente_demo, _ = Client.objects.get_or_create(
        user=cliente_user,
        defaults={
            "name": "Cliente Demo",
            "phone": "70000001",
            "email": cliente_user.email,
            "address": "Zona central",
            "client_type": Client.ClientType.FINAL_CONSUMER,
        },
    )
    tienda, _ = Client.objects.get_or_create(
        name="Tienda El Buen Huevo",
        defaults={
            "phone": "70000002",
            "email": "tienda@demo.local",
            "address": "Mercado principal",
            "client_type": Client.ClientType.STORE,
        },
    )
    distribuidor, _ = Client.objects.get_or_create(
        name="Distribuidora Andina",
        defaults={
            "phone": "70000003",
            "email": "distribuidor@demo.local",
            "address": "Av. Industrial",
            "client_type": Client.ClientType.DISTRIBUTOR,
        },
    )

    Supply.objects.get_or_create(
        name="Alimento balanceado inicial",
        defaults={"category": "Alimento", "unit": "kg", "current_stock": 250, "minimum_stock": 50},
    )
    Supply.objects.get_or_create(
        name="Vitaminas avicolas",
        defaults={"category": "Sanidad", "unit": "ml", "current_stock": 20, "minimum_stock": 5},
    )
    Equipment.objects.get_or_create(
        name="Bandejas para huevos",
        defaults={"equipment_type": "Recoleccion", "quantity": 30, "status": Equipment.Status.AVAILABLE},
    )

    location, _ = DeliveryLocation.objects.get_or_create(
        client=cliente_demo,
        address="Av. Siempre Viva 123",
        defaults={"reference": "Porton azul"},
    )
    order, created = Order.objects.get_or_create(
        client=cliente_demo,
        delivery_location=location,
        status=Order.Status.PENDING,
        defaults={
            "payment_method": "CASH",
            "observation": "Pedido de prueba para Flutter",
        },
    )
    if created:
        detail = OrderDetail.objects.create(
            order=order,
            egg_category=EggCategory.FIRST,
            quantity=10,
            unit_type=OrderDetail.UnitType.EGG,
            unit_price=Decimal("1.00"),
        )
        order.total = detail.subtotal
        order.save(update_fields=["total"])

    return [
        "Usuarios: admin, operador, cliente",
        "Inventario inicial de categorias de huevo",
        f"Lote de prueba: {batch.code}",
        f"Clientes: {cliente_demo.name}, {tienda.name}, {distribuidor.name}",
        "Insumos y equipos de prueba",
        f"Pedido de prueba #{order.id}",
        f"Usuario operador creado por referencia: {operador.username}",
        f"Usuario admin creado por referencia: {admin.username}",
    ]
