from decimal import Decimal

from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, mixins, status, viewsets
from rest_framework.response import Response
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.views import APIView

from apps.accounts.permissions import IsSuperUserOrOperator, IsSuperUserRole

from .models import EggCategory, EggInventory, EggMovement, Equipment, Supply, SupplyMovement
from .serializers import (
    EggInventorySerializer,
    EggPriceSerializer,
    EggMovementSerializer,
    EquipmentSerializer,
    SupplyMovementSerializer,
    SupplySerializer,
)


class EggInventoryViewSet(
    mixins.ListModelMixin,
    mixins.RetrieveModelMixin,
    mixins.UpdateModelMixin,
    viewsets.GenericViewSet,
):
    serializer_class = EggInventorySerializer
    permission_classes = [IsAuthenticated]
    queryset = EggInventory.objects.all().order_by("categoria_huevo")
    filter_backends = [DjangoFilterBackend, filters.OrderingFilter]
    filterset_fields = ["categoria_huevo"]
    ordering_fields = [
        "categoria_huevo",
        "current_stock",
        "minimum_stock",
        "price_per_maple",
        "price_per_package",
        "is_active",
        "public_price",
        "updated_at",
    ]

    def get_permissions(self):
        if self.action in ["list", "retrieve"]:
            return [AllowAny()]
        if self.action in ["update", "partial_update"]:
            return [IsSuperUserRole()]
        return [IsAuthenticated()]

    def get_queryset(self):
        queryset = super().get_queryset()
        categoria = self.request.query_params.get("categoria_huevo")
        if categoria:
            queryset = queryset.filter(categoria_huevo=categoria)
        return queryset


class EggPriceViewSet(viewsets.ModelViewSet):
    serializer_class = EggPriceSerializer
    permission_classes = [IsAuthenticated]
    queryset = EggInventory.objects.all().order_by("categoria_huevo")
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["categoria_huevo", "is_active"]
    search_fields = ["categoria_huevo", "description"]
    ordering_fields = [
        "categoria_huevo",
        "current_stock",
        "price_per_maple",
        "price_per_package",
        "is_active",
        "updated_at",
    ]

    def get_permissions(self):
        if self.action in ["list", "retrieve"]:
            return [IsSuperUserOrOperator()]
        if self.action in ["update", "partial_update", "create", "destroy"]:
            return [IsSuperUserRole()]
        return [IsAuthenticated()]

    def get_queryset(self):
        queryset = super().get_queryset()
        categoria = self.request.query_params.get("categoria_huevo")
        activo = self.request.query_params.get("activo")
        if categoria:
            queryset = queryset.filter(categoria_huevo=categoria)
        if activo is not None and str(activo).strip() != "":
            flag = str(activo).strip().lower() in {"true", "1", "si", "sí"}
            queryset = queryset.filter(is_active=flag)
        return queryset


class PublicCatalogAPIView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        inventory_by_category = {
            item.categoria_huevo: item
            for item in EggInventory.objects.all().order_by("categoria_huevo")
        }

        catalog = []
        for category, label in EggCategory.choices:
            item = inventory_by_category.get(category)
            stock_eggs = item.current_stock if item else 0
            price_per_maple = item.price_per_maple if item else Decimal("0.00")
            price_per_package = (
                item.price_per_package
                if item and item.price_per_package is not None
                else (price_per_maple * Decimal("10"))
            )
            is_active = item.is_active if item else False
            description = item.description if item else ""
            available_maples = stock_eggs // EggInventory.EGGS_PER_MAPLE
            available_packages = stock_eggs // EggInventory.EGGS_PER_PACKAGE
            max_maples_allowed = min(available_maples, EggInventory.MAX_MAPLES_PER_ORDER)
            max_packages_allowed = min(available_packages, EggInventory.MAX_PACKAGES_PER_ORDER)
            is_available = bool(
                is_active
                and stock_eggs >= EggInventory.EGGS_PER_MAPLE
                and price_per_maple > Decimal("0")
            )

            if not is_active:
                status_label = "Inactivo"
            elif stock_eggs < EggInventory.EGGS_PER_MAPLE:
                status_label = "Sin stock para venta"
            elif price_per_maple <= Decimal("0"):
                status_label = "Precio no configurado"
            elif available_maples <= 2:
                status_label = "Poco stock"
            else:
                status_label = "Disponible"

            catalog.append(
                {
                    "id": item.id if item else 0,
                    "categoria_huevo": category,
                    "categoria_label": label,
                    "descripcion": description,
                    "stock_actual": stock_eggs,
                    "stock_eggs": stock_eggs,
                    "stock_minimo": item.minimum_stock if item else 0,
                    "precio_publico": item.public_price if item else price_per_maple,
                    "precio_por_maple": price_per_maple,
                    "precio_por_paquete": price_per_package,
                    "maples_disponibles": available_maples,
                    "paquetes_disponibles": available_packages,
                    "disponible": is_available,
                    "estado_label": status_label,
                    "maximo_maples": max_maples_allowed,
                    "maximo_paquetes": max_packages_allowed,
                    "activo": is_active,
                }
            )

        return Response(catalog, status=status.HTTP_200_OK)


class EggMovementViewSet(mixins.ListModelMixin, mixins.CreateModelMixin, viewsets.GenericViewSet):
    serializer_class = EggMovementSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = EggMovement.objects.select_related("created_by").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["date", "movement_type", "categoria_huevo", "source"]
    search_fields = ["description"]
    ordering_fields = ["date", "created_at", "quantity"]

    def get_queryset(self):
        queryset = super().get_queryset()
        fecha = self.request.query_params.get("fecha")
        tipo_movimiento = self.request.query_params.get("tipo_movimiento")
        categoria = self.request.query_params.get("categoria_huevo")
        origen = self.request.query_params.get("origen")
        if fecha:
            queryset = queryset.filter(date=fecha)
        if tipo_movimiento:
            queryset = queryset.filter(movement_type=tipo_movimiento)
        if categoria:
            queryset = queryset.filter(categoria_huevo=categoria)
        if origen:
            queryset = queryset.filter(source=origen)
        return queryset


class SupplyViewSet(viewsets.ModelViewSet):
    serializer_class = SupplySerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = Supply.objects.all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["category", "unit"]
    search_fields = ["name", "category"]
    ordering_fields = ["name", "current_stock", "minimum_stock", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        categoria = self.request.query_params.get("categoria")
        unidad = self.request.query_params.get("unidad")
        if categoria:
            queryset = queryset.filter(category=categoria)
        if unidad:
            queryset = queryset.filter(unit=unidad)
        return queryset


class SupplyMovementViewSet(viewsets.ModelViewSet):
    serializer_class = SupplyMovementSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = SupplyMovement.objects.select_related("supply", "created_by").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["supply", "date", "movement_type"]
    search_fields = ["description", "supply__name"]
    ordering_fields = ["date", "created_at", "quantity"]

    def get_queryset(self):
        queryset = super().get_queryset()
        insumo = self.request.query_params.get("insumo_id")
        fecha = self.request.query_params.get("fecha")
        tipo_movimiento = self.request.query_params.get("tipo_movimiento")
        if insumo:
            queryset = queryset.filter(supply_id=insumo)
        if fecha:
            queryset = queryset.filter(date=fecha)
        if tipo_movimiento:
            queryset = queryset.filter(movement_type=tipo_movimiento)
        return queryset


class EquipmentViewSet(viewsets.ModelViewSet):
    serializer_class = EquipmentSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = Equipment.objects.all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["equipment_type", "status"]
    search_fields = ["name", "equipment_type", "observation"]
    ordering_fields = ["name", "created_at", "quantity"]

    def get_queryset(self):
        queryset = super().get_queryset()
        tipo_equipo = self.request.query_params.get("tipo_equipo")
        estado = self.request.query_params.get("estado")
        if tipo_equipo:
            queryset = queryset.filter(equipment_type=tipo_equipo)
        if estado:
            queryset = queryset.filter(status=estado)
        return queryset
