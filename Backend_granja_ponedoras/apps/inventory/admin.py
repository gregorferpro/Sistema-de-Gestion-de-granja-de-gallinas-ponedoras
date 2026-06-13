from django.contrib import admin

from .models import EggInventory, EggMovement, Equipment, Supply, SupplyMovement


@admin.register(EggInventory)
class EggInventoryAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "categoria_huevo",
        "current_stock",
        "minimum_stock",
        "price_per_maple",
        "price_per_package",
        "is_active",
        "updated_at",
    )
    list_filter = ("categoria_huevo", "is_active")
    search_fields = ("categoria_huevo",)


@admin.register(EggMovement)
class EggMovementAdmin(admin.ModelAdmin):
    list_display = ("id", "date", "movement_type", "categoria_huevo", "quantity", "source", "created_by")
    list_filter = ("movement_type", "categoria_huevo", "source", "date")
    search_fields = ("description", "created_by__username")


@admin.register(Supply)
class SupplyAdmin(admin.ModelAdmin):
    list_display = ("id", "name", "category", "unit", "current_stock", "minimum_stock")
    list_filter = ("category", "unit")
    search_fields = ("name", "category")


@admin.register(SupplyMovement)
class SupplyMovementAdmin(admin.ModelAdmin):
    list_display = ("id", "supply", "date", "movement_type", "quantity", "created_by")
    list_filter = ("movement_type", "date")
    search_fields = ("supply__name", "description", "created_by__username")


@admin.register(Equipment)
class EquipmentAdmin(admin.ModelAdmin):
    list_display = ("id", "name", "equipment_type", "quantity", "status", "purchase_date")
    list_filter = ("equipment_type", "status")
    search_fields = ("name", "equipment_type", "observation")
