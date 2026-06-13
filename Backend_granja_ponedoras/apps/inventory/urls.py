from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import (
    EggInventoryViewSet,
    EggPriceViewSet,
    EggMovementViewSet,
    EquipmentViewSet,
    SupplyMovementViewSet,
    SupplyViewSet,
)


router = DefaultRouter()
router.register("egg-inventory", EggInventoryViewSet, basename="egg-inventory")
router.register("egg-prices", EggPriceViewSet, basename="egg-prices")
router.register("egg-movements", EggMovementViewSet, basename="egg-movements")
router.register("supplies", SupplyViewSet, basename="supplies")
router.register("supply-movements", SupplyMovementViewSet, basename="supply-movements")
router.register("equipment", EquipmentViewSet, basename="equipment")

urlpatterns = [
    path("", include(router.urls)),
]
