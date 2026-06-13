from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import SaleDetailViewSet, SaleViewSet


router = DefaultRouter()
router.register("details", SaleDetailViewSet, basename="sale-details")
router.register("", SaleViewSet, basename="sales")

urlpatterns = [
    path("", include(router.urls)),
]
