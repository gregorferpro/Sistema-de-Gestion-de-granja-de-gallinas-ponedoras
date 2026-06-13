from decimal import Decimal

from django.db import transaction
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import IsSuperUserOrOperator, is_superuser_role
from apps.clients.models import Client
from apps.inventory.models import EggMovement, MovementType
from apps.inventory.services import create_egg_movement
from apps.sales.models import Sale, SaleDetail
from apps.sales.serializers import infer_batch_for_sale_date

from .models import DeliveryLocation, Order, OrderDetail
from .serializers import DeliveryLocationSerializer, OrderDetailSerializer, OrderSerializer, notify_order_status


class DeliveryLocationViewSet(viewsets.ModelViewSet):
    serializer_class = DeliveryLocationSerializer
    permission_classes = [IsAuthenticated]
    queryset = DeliveryLocation.objects.select_related("client", "client__user").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["client"]
    search_fields = ["address", "reference", "client__name"]
    ordering_fields = ["created_at"]

    def get_queryset(self):
        user = self.request.user
        queryset = self.queryset
        cliente = self.request.query_params.get("cliente_id")
        if cliente:
            queryset = queryset.filter(client_id=cliente)
        if is_superuser_role(user) or getattr(user, "role", None) == "OPERATOR":
            return queryset
        return queryset.filter(client__user=user)

    def perform_create(self, serializer):
        user = self.request.user
        selected_client = serializer.validated_data.get("client")
        is_admin_or_operator = is_superuser_role(user) or getattr(user, "role", None) == "OPERATOR"

        if is_admin_or_operator:
            if selected_client is None:
                raise ValidationError({"cliente_id": "Debe indicar el cliente para la ubicación."})
            serializer.save()
            return

        owner_client = Client.objects.filter(user=user).first()
        if owner_client is None:
            raise ValidationError({"cliente_id": "No existe perfil de cliente para este usuario."})
        if selected_client is not None and selected_client.user_id != user.id:
            raise ValidationError({"cliente_id": "No puedes registrar ubicaciones para otro cliente."})

        serializer.save(client=owner_client)

    def perform_update(self, serializer):
        user = self.request.user
        is_admin_or_operator = is_superuser_role(user) or getattr(user, "role", None) == "OPERATOR"
        if is_admin_or_operator:
            serializer.save()
            return

        owner_client = Client.objects.filter(user=user).first()
        if owner_client is None:
            raise ValidationError({"cliente_id": "No existe perfil de cliente para este usuario."})
        serializer.save(client=owner_client)


class OrderDetailViewSet(viewsets.ModelViewSet):
    serializer_class = OrderDetailSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = OrderDetail.objects.select_related("order", "order__client").all()
    filter_backends = [DjangoFilterBackend, filters.OrderingFilter]
    filterset_fields = ["order", "egg_category"]
    ordering_fields = ["quantity", "subtotal", "egg_category"]

    def get_queryset(self):
        queryset = super().get_queryset()
        pedido = self.request.query_params.get("pedido_id")
        categoria_huevo = self.request.query_params.get("categoria_huevo")
        if pedido:
            queryset = queryset.filter(order_id=pedido)
        if categoria_huevo:
            queryset = queryset.filter(egg_category=categoria_huevo)
        return queryset


class OrderViewSet(viewsets.ModelViewSet):
    serializer_class = OrderSerializer
    permission_classes = [IsAuthenticated]
    queryset = (
        Order.objects.select_related("client", "client__user", "delivery_location")
        .prefetch_related("details")
        .all()
    )
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["client", "status", "order_date", "delivery_date", "payment_method"]
    search_fields = ["client__name", "client__phone", "observation"]
    ordering_fields = ["order_date", "delivery_date", "total", "created_at"]
    _ALLOWED_TRANSITIONS = {
        Order.Status.PENDING: {
            Order.Status.CONFIRMED,
            Order.Status.REJECTED,
            Order.Status.CANCELLED,
        },
        Order.Status.CONFIRMED: {
            Order.Status.IN_PREPARATION,
            Order.Status.CANCELLED,
        },
        Order.Status.IN_PREPARATION: {
            Order.Status.DELIVERED,
        },
    }

    def get_queryset(self):
        user = self.request.user
        queryset = self.queryset
        cliente = self.request.query_params.get("cliente_id")
        estado = self.request.query_params.get("estado")
        fecha_pedido = self.request.query_params.get("fecha_pedido")
        fecha_entrega = self.request.query_params.get("fecha_entrega")
        metodo_pago = self.request.query_params.get("metodo_pago")
        if cliente:
            queryset = queryset.filter(client_id=cliente)
        if estado:
            queryset = queryset.filter(status=estado)
        if fecha_pedido:
            queryset = queryset.filter(order_date=fecha_pedido)
        if fecha_entrega:
            queryset = queryset.filter(delivery_date=fecha_entrega)
        if metodo_pago:
            queryset = queryset.filter(payment_method=metodo_pago)
        if is_superuser_role(user) or getattr(user, "role", None) == "OPERATOR":
            return queryset
        return queryset.filter(client__user=user)

    def get_permissions(self):
        if self.action in ["update", "partial_update", "destroy"]:
            return [IsSuperUserOrOperator()]
        if self.action in ["confirm", "prepare", "deliver", "reject", "cancel"]:
            return [IsSuperUserOrOperator()]
        return [IsAuthenticated()]

    def _set_status(self, order, new_status):
        order.status = new_status
        order.save(update_fields=["status", "updated_at"])
        notify_order_status(order)
        return Response(self.get_serializer(order).data, status=status.HTTP_200_OK)

    def _can_transition(self, order, next_status):
        allowed_targets = self._ALLOWED_TRANSITIONS.get(order.status, set())
        return next_status in allowed_targets

    def _transition_or_error(self, order, next_status):
        if self._can_transition(order, next_status):
            return None
        return Response(
            {
                "detail": (
                    f"Transición inválida: {order.status} -> {next_status}. "
                    "Verifica el flujo de estados del pedido."
                )
            },
            status=status.HTTP_400_BAD_REQUEST,
        )

    def _append_status_comment(self, order, *, prefix, comment):
        note = f"{prefix}: {comment}"
        if order.observation.strip():
            order.observation = f"{order.observation.strip()}\n{note}"
        else:
            order.observation = note

    @action(detail=True, methods=["post"])
    @transaction.atomic
    def confirm(self, request, pk=None):
        order = self.get_object()
        invalid_transition = self._transition_or_error(order, Order.Status.CONFIRMED)
        if invalid_transition is not None:
            return invalid_transition
        return self._set_status(order, Order.Status.CONFIRMED)

    @action(detail=True, methods=["post"])
    @transaction.atomic
    def prepare(self, request, pk=None):
        order = self.get_object()
        invalid_transition = self._transition_or_error(order, Order.Status.IN_PREPARATION)
        if invalid_transition is not None:
            return invalid_transition
        return self._set_status(order, Order.Status.IN_PREPARATION)

    @action(detail=True, methods=["post"])
    @transaction.atomic
    def reject(self, request, pk=None):
        order = self.get_object()
        invalid_transition = self._transition_or_error(order, Order.Status.REJECTED)
        if invalid_transition is not None:
            return invalid_transition

        comment = str(request.data.get("comentario") or "").strip()
        if not comment:
            return Response(
                {"detail": "Debes registrar un comentario para rechazar el pedido."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        self._append_status_comment(order, prefix="Rechazado", comment=comment)
        order.status = Order.Status.REJECTED
        order.save(update_fields=["status", "observation", "updated_at"])
        notify_order_status(order)
        return Response(self.get_serializer(order).data, status=status.HTTP_200_OK)

    @action(detail=True, methods=["post"])
    @transaction.atomic
    def cancel(self, request, pk=None):
        order = self.get_object()
        invalid_transition = self._transition_or_error(order, Order.Status.CANCELLED)
        if invalid_transition is not None:
            return invalid_transition

        comment = str(request.data.get("comentario") or "").strip()
        if not comment:
            return Response(
                {"detail": "Debes registrar un comentario para cancelar el pedido."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        self._append_status_comment(order, prefix="Cancelado", comment=comment)

        order.status = Order.Status.CANCELLED
        order.save(update_fields=["status", "observation", "updated_at"])
        notify_order_status(order)
        return Response(self.get_serializer(order).data, status=status.HTTP_200_OK)

    def _deduct_inventory(self, order):
        if order.inventory_deducted:
            return
        for detail in order.details.all():
            create_egg_movement(
                categoria_huevo=detail.egg_category,
                quantity=detail.eggs_quantity or detail.quantity,
                movement_type=MovementType.OUT,
                source=EggMovement.Source.ORDER,
                description=f"Pedido #{order.id}",
                created_by=self.request.user,
            )
        order.inventory_deducted = True
        order.save(update_fields=["inventory_deducted", "updated_at"])

    def _create_or_get_sale_for_order(self, order, request_user):
        existing_sale = order.sales.first()
        if existing_sale:
            return existing_sale, False

        sale = Sale.objects.create(
            client=order.client,
            order=order,
            date=order.delivery_date or order.order_date,
            payment_method=order.payment_method,
            total=order.total,
            origin=Sale.Origin.ORDER,
            created_by=request_user,
        )
        aggregated_details = {}
        for detail in order.details.all():
            key = detail.egg_category
            if key not in aggregated_details:
                aggregated_details[key] = {
                    "quantity": 0,
                    "subtotal": Decimal("0.00"),
                }
            aggregated_details[key]["quantity"] += detail.quantity
            aggregated_details[key]["subtotal"] += detail.subtotal

        for category, payload in aggregated_details.items():
            quantity = payload["quantity"]
            subtotal = payload["subtotal"]
            unit_price = subtotal / quantity if quantity else Decimal("0.00")
            resolved_batch = infer_batch_for_sale_date(sale_date=sale.date)
            SaleDetail.objects.create(
                sale=sale,
                batch=resolved_batch,
                egg_category=category,
                quantity=quantity,
                unit_price=unit_price,
                subtotal=subtotal,
            )
        return sale, True

    @action(detail=True, methods=["post"])
    @transaction.atomic
    def deliver(self, request, pk=None):
        order = self.get_object()
        invalid_transition = self._transition_or_error(order, Order.Status.DELIVERED)
        if invalid_transition is not None:
            return invalid_transition

        self._deduct_inventory(order)
        self._create_or_get_sale_for_order(order, request.user)
        return self._set_status(order, Order.Status.DELIVERED)
