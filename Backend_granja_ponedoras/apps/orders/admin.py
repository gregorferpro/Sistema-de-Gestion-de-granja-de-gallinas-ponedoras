from django.contrib import admin

from .models import DeliveryLocation, Order, OrderDetail


class OrderDetailInline(admin.TabularInline):
    model = OrderDetail
    extra = 0


@admin.register(DeliveryLocation)
class DeliveryLocationAdmin(admin.ModelAdmin):
    list_display = ("id", "client", "address", "latitude", "longitude", "created_at")
    list_filter = ("created_at",)
    search_fields = ("client__name", "address", "reference")


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    inlines = [OrderDetailInline]
    list_display = ("id", "client", "status", "order_date", "delivery_date", "payment_method", "total")
    list_filter = ("status", "payment_method", "order_date", "delivery_date")
    search_fields = ("client__name", "client__phone", "observation")


@admin.register(OrderDetail)
class OrderDetailAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "order",
        "egg_category",
        "unit_type",
        "quantity",
        "eggs_quantity",
        "unit_price",
        "subtotal",
    )
    list_filter = ("egg_category", "unit_type")
    search_fields = ("order__client__name",)
