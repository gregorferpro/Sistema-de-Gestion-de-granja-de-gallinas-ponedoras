from decimal import Decimal

from django.core.management.base import BaseCommand

from apps.inventory.models import EggInventory


class Command(BaseCommand):
    help = "Carga precios iniciales por categoria sin sobreescribir precios ya configurados."

    DEFAULTS = {
        "FIRST": ("32.00", "Huevos grandes y de calidad premium."),
        "SECOND": ("28.00", "Excelente calidad para el dia a dia."),
        "THIRD": ("24.00", "Ideal para cocina y reposteria."),
        "FOURTH": ("21.00", "Perfecto para consumo diario."),
        "FIFTH": ("18.00", "Opcion economica para negocios."),
        "CRACKED": ("15.00", "Categoria picado para industria y panaderia."),
        "STAINED": ("14.00", "Categoria manchado para usos especiales."),
        "EXTRA": ("36.00", "Seleccion especial de calidad superior."),
    }

    def handle(self, *args, **options):
        created_count = 0
        updated_count = 0

        for categoria_huevo, (price_text, description) in self.DEFAULTS.items():
            default_price = Decimal(price_text)
            inventory, created = EggInventory.objects.get_or_create(
                categoria_huevo=categoria_huevo,
                defaults={
                    "current_stock": 900,
                    "minimum_stock": 60,
                    "price_per_maple": default_price,
                    "price_per_package": default_price * Decimal("10"),
                    "public_price": default_price,
                    "description": description,
                    "is_active": True,
                },
            )

            if created:
                created_count += 1
                continue

            changed = False
            if inventory.price_per_maple <= Decimal("0"):
                inventory.price_per_maple = default_price
                changed = True
            if inventory.price_per_package is None or inventory.price_per_package <= Decimal("0"):
                inventory.price_per_package = (inventory.price_per_maple or default_price) * Decimal("10")
                changed = True
            if not inventory.description.strip():
                inventory.description = description
                changed = True
            if inventory.current_stock < EggInventory.EGGS_PER_MAPLE:
                inventory.current_stock = 900
                inventory.minimum_stock = max(inventory.minimum_stock, 60)
                inventory.is_active = True
                changed = True

            if changed:
                inventory.save()
                updated_count += 1

        self.stdout.write(
            self.style.SUCCESS(
                f"Precios semilla completados. Creados: {created_count}, actualizados: {updated_count}."
            )
        )
