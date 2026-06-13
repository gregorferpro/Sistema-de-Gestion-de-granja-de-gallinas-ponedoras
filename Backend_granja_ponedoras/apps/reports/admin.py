from django.contrib import admin

from .models import MonthlyReport


@admin.register(MonthlyReport)
class MonthlyReportAdmin(admin.ModelAdmin):
    list_display = ("id", "month", "year", "total_income", "total_expenses", "profit_loss", "created_at")
    list_filter = ("month", "year")
    search_fields = ("year",)
