from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import DeliveryLocationViewSet, OrderDetailViewSet, OrderViewSet


router = DefaultRouter()
router.register("delivery-locations", DeliveryLocationViewSet, basename="delivery-locations")
router.register("details", OrderDetailViewSet, basename="order-details")
router.register("", OrderViewSet, basename="orders")

urlpatterns = [
    path("", include(router.urls)),
]
