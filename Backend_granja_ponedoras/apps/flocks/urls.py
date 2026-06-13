from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import (
    FlockBatchRiskAPIView,
    FlockBatchViewSet,
    FlockMonitoringViewSet,
    HealthEventViewSet,
)


router = DefaultRouter()
router.register("batches", FlockBatchViewSet, basename="batches")
router.register("monitoring", FlockMonitoringViewSet, basename="monitoring")
router.register("health-events", HealthEventViewSet, basename="health-events")

urlpatterns = [
    path("", include(router.urls)),
    path("flocks/<int:pk>/risk/", FlockBatchRiskAPIView.as_view(), name="flock-risk"),
]
