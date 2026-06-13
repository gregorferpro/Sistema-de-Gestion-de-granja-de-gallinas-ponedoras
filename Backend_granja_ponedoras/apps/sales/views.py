from django.db import transaction
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.exceptions import ValidationError
from rest_framework import filters, viewsets

from apps.accounts.permissions import IsSuperUserRole
from apps.inventory.models import EggMovement, MovementType
from apps.inventory.services import create_egg_movement

from .models import Sale, SaleDetail
from .serializers import SaleDetailSerializer, SaleSerializer, recalculate_sale_total


class SaleViewSet(viewsets.ModelViewSet):
    serializer_class = SaleSerializer
    permission_classes = [IsSuperUserRole]
    queryset = Sale.objects.select_related("client", "order", "created_by").prefetch_related("details").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["client", "order", "date", "payment_method", "origin"]
    search_fields = ["client__name", "client__phone"]
    ordering_fields = ["date", "total", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        cliente = self.request.query_params.get("cliente_id")
        pedido = self.request.query_params.get("pedido_id")
        fecha = self.request.query_params.get("fecha")
        metodo_pago = self.request.query_params.get("metodo_pago")
        origen = self.request.query_params.get("origen")
        if cliente:
            queryset = queryset.filter(client_id=cliente)
        if pedido:
            queryset = queryset.filter(order_id=pedido)
        if fecha:
            queryset = queryset.filter(date=fecha)
        if metodo_pago:
            queryset = queryset.filter(payment_method=metodo_pago)
        if origen:
            queryset = queryset.filter(origin=origen)
        return queryset

    @transaction.atomic
    def perform_destroy(self, instance):
        if instance.origin == Sale.Origin.DIRECT:
            for detail in instance.details.all():
                create_egg_movement(
                    categoria_huevo=detail.egg_category,
                    quantity=detail.quantity,
                    movement_type=MovementType.IN,
                    source=EggMovement.Source.SALE,
                    description=f"Compensacion por eliminacion de venta #{instance.id}",
                    created_by=self.request.user,
                )
        instance.delete()


class SaleDetailViewSet(viewsets.ModelViewSet):
    serializer_class = SaleDetailSerializer
    permission_classes = [IsSuperUserRole]
    queryset = SaleDetail.objects.select_related("sale", "sale__client", "batch").all()
    filter_backends = [DjangoFilterBackend, filters.OrderingFilter]
    filterset_fields = ["sale", "egg_category", "batch"]
    ordering_fields = ["quantity", "subtotal", "egg_category"]

    def get_queryset(self):
        queryset = super().get_queryset()
        venta = self.request.query_params.get("venta_id")
        categoria_huevo = self.request.query_params.get("categoria_huevo")
        lote = self.request.query_params.get("lote_id")
        if venta:
            queryset = queryset.filter(sale_id=venta)
        if categoria_huevo:
            queryset = queryset.filter(egg_category=categoria_huevo)
        if lote:
            queryset = queryset.filter(batch_id=lote)
        return queryset

    @transaction.atomic
    def perform_destroy(self, instance):
        if instance.sale.origin == Sale.Origin.ORDER:
            raise ValidationError(
                {"detail": "No se puede eliminar detalle de una venta generada desde pedido."}
            )

        create_egg_movement(
            categoria_huevo=instance.egg_category,
            quantity=instance.quantity,
            movement_type=MovementType.IN,
            source=EggMovement.Source.SALE,
            description=f"Compensacion por eliminacion de detalle de venta #{instance.id}",
            created_by=self.request.user,
        )
        sale = instance.sale
        instance.delete()
        recalculate_sale_total(sale)
