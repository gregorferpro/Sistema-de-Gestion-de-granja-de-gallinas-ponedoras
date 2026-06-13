from django.contrib import admin

from .models import Client


@admin.register(Client)
class ClientAdmin(admin.ModelAdmin):
    list_display = ("id", "name", "client_type", "phone", "email", "user", "created_at")
    list_filter = ("client_type", "created_at")
    search_fields = ("name", "phone", "email", "address")
