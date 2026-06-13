from django.contrib import admin

from .models import FlockBatch, FlockMonitoring, HealthEvent


@admin.register(FlockBatch)
class FlockBatchAdmin(admin.ModelAdmin):
    list_display = ("id", "code", "stage", "status", "initial_quantity", "current_quantity", "start_date", "end_date")
    list_filter = ("stage", "status", "start_date")
    search_fields = ("code",)


@admin.register(FlockMonitoring)
class FlockMonitoringAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "batch",
        "date",
        "alive_birds",
        "daily_mortality",
        "health_status",
        "risk_score",
        "risk_level",
        "created_by",
    )
    list_filter = ("health_status", "risk_level", "date", "batch")
    search_fields = ("batch__code", "observations", "created_by__username")


@admin.register(HealthEvent)
class HealthEventAdmin(admin.ModelAdmin):
    list_display = ("id", "batch", "date", "event_type", "responsible", "created_by")
    list_filter = ("event_type", "date", "batch")
    search_fields = ("batch__code", "description", "responsible")
