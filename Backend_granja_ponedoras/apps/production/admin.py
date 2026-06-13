from django.contrib import admin

from .models import DailyProduction, ProductionDetail


class ProductionDetailInline(admin.TabularInline):
    model = ProductionDetail
    extra = 0


@admin.register(DailyProduction)
class DailyProductionAdmin(admin.ModelAdmin):
    inlines = [ProductionDetailInline]
    list_display = ("id", "batch", "date", "previous_stock", "current_stock", "created_by")
    list_filter = ("date", "batch")
    search_fields = ("batch__code", "observation", "created_by__username")


@admin.register(ProductionDetail)
class ProductionDetailAdmin(admin.ModelAdmin):
    list_display = ("id", "production", "egg_category", "quantity")
    list_filter = ("egg_category", "production__date")
    search_fields = ("production__batch__code",)
