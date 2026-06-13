from django.contrib import admin

from .models import Sale, SaleDetail


class SaleDetailInline(admin.TabularInline):
    model = SaleDetail
    extra = 0


@admin.register(Sale)
class SaleAdmin(admin.ModelAdmin):
    inlines = [SaleDetailInline]
    list_display = ("id", "client", "order", "date", "payment_method", "total", "origin", "created_by")
    list_filter = ("payment_method", "origin", "date")
    search_fields = ("client__name", "client__phone", "created_by__username")


@admin.register(SaleDetail)
class SaleDetailAdmin(admin.ModelAdmin):
    list_display = ("id", "sale", "egg_category", "quantity", "unit_price", "subtotal")
    list_filter = ("egg_category",)
    search_fields = ("sale__client__name",)
