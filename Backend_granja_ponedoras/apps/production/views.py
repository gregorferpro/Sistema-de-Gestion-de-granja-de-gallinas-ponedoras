from django.db import transaction
from django.db.models import Sum
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, viewsets

from apps.accounts.permissions import IsSuperUserOrOperator
from apps.inventory.models import EggInventory, EggMovement, MovementType
from apps.inventory.services import create_egg_movement

from .models import DailyProduction, ProductionDetail
from .serializers import DailyProductionSerializer, ProductionDetailSerializer


class DailyProductionViewSet(viewsets.ModelViewSet):
    serializer_class = DailyProductionSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = DailyProduction.objects.select_related("batch", "created_by").prefetch_related("details").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["batch", "date"]
    search_fields = ["batch__code", "observation"]
    ordering_fields = ["date", "created_at", "batch"]

    def get_queryset(self):
        queryset = super().get_queryset()
        lote = self.request.query_params.get("lote_id")
        fecha = self.request.query_params.get("fecha")
        if lote:
            queryset = queryset.filter(batch_id=lote)
        if fecha:
            queryset = queryset.filter(date=fecha)
        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    @transaction.atomic
    def perform_destroy(self, instance):
        for detail in instance.details.all():
            create_egg_movement(
                categoria_huevo=detail.egg_category,
                quantity=detail.quantity,
                movement_type=MovementType.OUT,
                source=EggMovement.Source.PRODUCTION,
                description=f"Reversion por eliminacion de produccion diaria {instance.id}",
                created_by=self.request.user,
            )
        instance.delete()


class ProductionDetailViewSet(viewsets.ModelViewSet):
    serializer_class = ProductionDetailSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = ProductionDetail.objects.select_related("production", "production__batch").all()
    filter_backends = [DjangoFilterBackend, filters.OrderingFilter]
    filterset_fields = ["production", "egg_category"]
    ordering_fields = ["egg_category", "quantity"]

    def get_queryset(self):
        queryset = super().get_queryset()
        produccion = self.request.query_params.get("produccion_id")
        categoria_huevo = self.request.query_params.get("categoria_huevo")
        if produccion:
            queryset = queryset.filter(production_id=produccion)
        if categoria_huevo:
            queryset = queryset.filter(egg_category=categoria_huevo)
        return queryset

    @transaction.atomic
    def perform_destroy(self, instance):
        create_egg_movement(
            categoria_huevo=instance.egg_category,
            quantity=instance.quantity,
            movement_type=MovementType.OUT,
            source=EggMovement.Source.PRODUCTION,
            description=f"Reversion por eliminacion de detalle de produccion #{instance.id}",
            created_by=self.request.user,
        )
        production = instance.production
        instance.delete()
        production.current_stock = EggInventory.objects.aggregate(total=Sum("current_stock"))["total"] or 0
        production.save(update_fields=["current_stock"])
