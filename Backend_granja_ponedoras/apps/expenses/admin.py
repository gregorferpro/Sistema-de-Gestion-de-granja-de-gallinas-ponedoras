from django.contrib import admin

from .models import Expense


@admin.register(Expense)
class ExpenseAdmin(admin.ModelAdmin):
    list_display = ("id", "date", "expense_type", "stage", "amount", "batch", "created_by")
    list_filter = ("expense_type", "stage", "date", "batch")
    search_fields = ("description", "batch__code", "created_by__username")
