from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import DailyProductionViewSet, ProductionDetailViewSet


router = DefaultRouter()
router.register("details", ProductionDetailViewSet, basename="production-details")
router.register("", DailyProductionViewSet, basename="production")

urlpatterns = [
    path("", include(router.urls)),
]
