from datetime import date
from decimal import Decimal

from django.db.models import DecimalField, Sum, Value
from django.db.models.functions import Coalesce
from django.utils import timezone
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.generics import get_object_or_404
from rest_framework import filters, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.accounts.permissions import IsSuperUserOrOperator, IsSuperUserRole
from apps.expenses.models import Expense
from apps.production.models import ProductionDetail
from apps.sales.models import SaleDetail

from .models import FlockBatch, FlockMonitoring, HealthEvent
from .risk import EARLY_WARNING_NOTE, RISK_LABELS, apply_flock_risk
from .serializers import FlockBatchSerializer, FlockMonitoringSerializer, HealthEventSerializer


def _batch_close_summary(batch: FlockBatch, *, close_date):
    total_production = (
        ProductionDetail.objects.filter(production__batch=batch).aggregate(total=Coalesce(Sum("quantity"), 0))["total"]
    )
    total_expenses = (
        Expense.objects.filter(batch=batch).aggregate(
            total=Coalesce(
                Sum("amount"),
                Value(Decimal("0.00")),
                output_field=DecimalField(max_digits=12, decimal_places=2),
            )
        )["total"]
    )
    total_income = (
        SaleDetail.objects.filter(batch=batch).aggregate(
            total=Coalesce(
                Sum("subtotal"),
                Value(Decimal("0.00")),
                output_field=DecimalField(max_digits=12, decimal_places=2),
            )
        )["total"]
    )
    profit_loss = total_income - total_expenses
    mortality = max(batch.initial_quantity - batch.current_quantity, 0)

    return {
        "closed_date": str(close_date),
        "status": FlockBatch.Status.FINISHED,
        "total_production": int(total_production or 0),
        "total_income": str(total_income),
        "total_expenses": str(total_expenses),
        "profit_loss": str(profit_loss),
        "mortality": int(mortality),
    }


class FlockBatchViewSet(viewsets.ModelViewSet):
    serializer_class = FlockBatchSerializer
    permission_classes = [IsSuperUserRole]
    queryset = FlockBatch.objects.all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["stage", "status", "start_date"]
    search_fields = ["code"]
    ordering_fields = ["start_date", "code", "current_quantity", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        etapa = self.request.query_params.get("etapa")
        estado = self.request.query_params.get("estado")
        fecha_inicio = self.request.query_params.get("fecha_inicio")
        if etapa:
            queryset = queryset.filter(stage=etapa)
        if estado:
            queryset = queryset.filter(status=estado)
        if fecha_inicio:
            queryset = queryset.filter(start_date=fecha_inicio)
        return queryset

    @action(detail=True, methods=["post"], url_path="close-cycle")
    def close_cycle(self, request, pk=None):
        batch = self.get_object()
        raw_end_date = request.data.get("fecha_fin")
        close_date = timezone.localdate()
        if raw_end_date:
            try:
                close_date = date.fromisoformat(str(raw_end_date))
            except ValueError:
                return Response(
                    {"fecha_fin": "Formato de fecha inválido. Usa YYYY-MM-DD."},
                    status=status.HTTP_400_BAD_REQUEST,
                )
        if close_date < batch.start_date:
            return Response(
                {"fecha_fin": "La fecha de cierre no puede ser anterior a la fecha de inicio."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        close_summary = _batch_close_summary(batch, close_date=close_date)
        batch.status = FlockBatch.Status.FINISHED
        batch.end_date = close_date
        batch.close_summary = close_summary
        batch.save(update_fields=["status", "end_date", "close_summary", "updated_at"])
        payload = self.get_serializer(batch).data
        payload["resumen_cierre"] = close_summary
        return Response(payload, status=status.HTTP_200_OK)

    @action(detail=True, methods=["post"], url_path="update-stage")
    def update_stage(self, request, pk=None):
        batch = self.get_object()
        stage = request.data.get("etapa")
        valid_stages = [choice[0] for choice in FlockBatch._meta.get_field("stage").choices]
        if stage not in valid_stages:
            return Response({"etapa": "Etapa inválida."}, status=status.HTTP_400_BAD_REQUEST)
        batch.stage = stage
        batch.save(update_fields=["stage", "updated_at"])
        return Response(self.get_serializer(batch).data, status=status.HTTP_200_OK)


class FlockMonitoringViewSet(viewsets.ModelViewSet):
    serializer_class = FlockMonitoringSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = FlockMonitoring.objects.select_related("batch", "created_by").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["batch", "date", "health_status"]
    search_fields = ["observations", "batch__code"]
    ordering_fields = ["date", "alive_birds", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        lote = self.request.query_params.get("lote_id")
        fecha = self.request.query_params.get("fecha")
        estado_salud = self.request.query_params.get("estado_salud")
        if lote:
            queryset = queryset.filter(batch_id=lote)
        if fecha:
            queryset = queryset.filter(date=fecha)
        if estado_salud:
            queryset = queryset.filter(health_status=estado_salud)
        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)


class HealthEventViewSet(viewsets.ModelViewSet):
    serializer_class = HealthEventSerializer
    permission_classes = [IsSuperUserOrOperator]
    queryset = HealthEvent.objects.select_related("batch", "created_by").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["batch", "date", "event_type"]
    search_fields = ["description", "responsible", "batch__code"]
    ordering_fields = ["date", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        lote = self.request.query_params.get("lote_id")
        fecha = self.request.query_params.get("fecha")
        tipo_evento = self.request.query_params.get("tipo_evento")
        if lote:
            queryset = queryset.filter(batch_id=lote)
        if fecha:
            queryset = queryset.filter(date=fecha)
        if tipo_evento:
            queryset = queryset.filter(event_type=tipo_evento)
        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)


class FlockBatchRiskAPIView(APIView):
    permission_classes = [IsSuperUserOrOperator]

    def get(self, request, pk: int):
        batch = get_object_or_404(FlockBatch, pk=pk)
        latest = batch.monitoring_records.order_by("-date", "-created_at").first()

        if latest is None:
            return Response(
                {
                    "lote_id": batch.id,
                    "lote_codigo": batch.code,
                    "monitoreo_id": None,
                    "monitoreo_fecha": None,
                    "puntaje_riesgo": 0,
                    "nivel_riesgo": FlockMonitoring.RiskLevel.NORMAL,
                    "etiqueta_riesgo": RISK_LABELS[FlockMonitoring.RiskLevel.NORMAL],
                    "razones_riesgo": ["No existen registros de monitoreo para este lote."],
                    "recomendaciones": [
                        "Registrar monitoreo diario para habilitar la alerta temprana."
                    ],
                    "sugerencias_vacunas": [
                        "Sin monitoreo registrado. Validar calendario vacunal con veterinario."
                    ],
                    "resumen_prediccion": EARLY_WARNING_NOTE,
                    "es_parcial": True,
                },
                status=status.HTTP_200_OK,
            )

        risk_data = apply_flock_risk(latest, persist=True)
        return Response(
            {
                "lote_id": batch.id,
                "lote_codigo": batch.code,
                "monitoreo_id": latest.id,
                "monitoreo_fecha": str(latest.date),
                "puntaje_riesgo": risk_data["risk_score"],
                "nivel_riesgo": risk_data["risk_level"],
                "etiqueta_riesgo": risk_data["risk_label"],
                "razones_riesgo": risk_data["reasons"],
                "recomendaciones": risk_data["recommendations"],
                "sugerencias_vacunas": risk_data["vaccine_suggestions"],
                "resumen_prediccion": risk_data["prediction_summary"],
                "es_parcial": risk_data["is_partial"],
            },
            status=status.HTTP_200_OK,
        )
