from decimal import Decimal

from django.db.models import Count, DecimalField, F, Sum, Value
from django.db.models.functions import Coalesce
from django.utils import timezone
from drf_spectacular.utils import extend_schema
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.accounts.permissions import IsSuperUserOrOperator, IsSuperUserRole
from apps.expenses.models import Expense
from apps.flocks.models import FlockBatch, FlockMonitoring
from apps.inventory.models import EggInventory
from apps.orders.models import Order
from apps.production.models import DailyProduction, ProductionDetail
from apps.sales.models import Sale, SaleDetail

from .serializers import (
    BatchProfitabilityReportSerializer,
    DashboardSummarySerializer,
    MonthlyComputedReportSerializer,
    OrdersStatusReportSerializer,
    ProductionReportSerializer,
    SalesByCategoryReportSerializer,
    SalesByClientTypeReportSerializer,
)


def decimal_sum(queryset, field):
    return queryset.aggregate(
        total=Coalesce(Sum(field), Value(Decimal("0.00")), output_field=DecimalField(max_digits=12, decimal_places=2))
    )["total"]


class DashboardSummaryAPIView(APIView):
    permission_classes = [IsSuperUserOrOperator]

    @extend_schema(responses=DashboardSummarySerializer)
    def get(self, request):
        today = timezone.localdate()
        month = today.month
        year = today.year

        production_today = (
            ProductionDetail.objects.filter(production__date=today).aggregate(total=Coalesce(Sum("quantity"), 0))["total"]
        )
        sales_today = decimal_sum(Sale.objects.filter(date=today), "total")
        expenses_month = decimal_sum(Expense.objects.filter(date__month=month, date__year=year), "amount")
        income_month = decimal_sum(Sale.objects.filter(date__month=month, date__year=year), "total")
        low_stock = EggInventory.objects.filter(current_stock__lte=F("minimum_stock")).values(
            "categoria_huevo", "current_stock", "minimum_stock"
        )
        health_alerts = (
            FlockMonitoring.objects.select_related("batch")
            .filter(health_status__in=["ALERT", "CRITICAL"])
            .order_by("-date")[:10]
        )

        data = {
            "production_today": production_today,
            "sales_today": sales_today,
            "pending_orders": Order.objects.filter(status=Order.Status.PENDING).count(),
            "delivered_orders": Order.objects.filter(status=Order.Status.DELIVERED).count(),
            "total_egg_stock": EggInventory.objects.aggregate(total=Coalesce(Sum("current_stock"), 0))["total"],
            "monthly_expenses": expenses_month,
            "estimated_profitability": income_month - expenses_month,
            "low_stock_alerts": list(low_stock),
            "health_alerts": [
                {
                    "batch": item.batch.code,
                    "date": item.date,
                    "health_status": item.health_status,
                    "observations": item.observations,
                }
                for item in health_alerts
            ],
        }
        return Response(data)


class MonthlyReportAPIView(APIView):
    permission_classes = [IsSuperUserRole]

    @extend_schema(responses=MonthlyComputedReportSerializer)
    def get(self, request):
        today = timezone.localdate()
        month = int(request.query_params.get("mes") or today.month)
        year = int(request.query_params.get("anio") or today.year)
        income = decimal_sum(Sale.objects.filter(date__month=month, date__year=year), "total")
        expenses = decimal_sum(Expense.objects.filter(date__month=month, date__year=year), "amount")
        return Response(
            {
                "month": month,
                "year": year,
                "total_income": income,
                "total_expenses": expenses,
                "profit_loss": income - expenses,
            }
        )


class ProductionReportAPIView(APIView):
    permission_classes = [IsSuperUserOrOperator]

    @extend_schema(responses=ProductionReportSerializer(many=True))
    def get(self, request):
        queryset = DailyProduction.objects.select_related("batch").all()
        batch = request.query_params.get("lote_id")
        date = request.query_params.get("fecha")
        if batch:
            queryset = queryset.filter(batch_id=batch)
        if date:
            queryset = queryset.filter(date=date)
        data = queryset.values("date", "batch__code").annotate(total=Sum("details__quantity")).order_by("-date")
        return Response(list(data))


class SalesByCategoryAPIView(APIView):
    permission_classes = [IsSuperUserRole]

    @extend_schema(responses=SalesByCategoryReportSerializer(many=True))
    def get(self, request):
        data = (
            SaleDetail.objects.values("egg_category")
            .annotate(
                quantity=Coalesce(Sum("quantity"), 0),
                total=Coalesce(
                    Sum("subtotal"),
                    Value(Decimal("0.00")),
                    output_field=DecimalField(max_digits=12, decimal_places=2),
                ),
            )
            .order_by("egg_category")
        )
        return Response(list(data))


class SalesByClientTypeAPIView(APIView):
    permission_classes = [IsSuperUserRole]

    @extend_schema(responses=SalesByClientTypeReportSerializer(many=True))
    def get(self, request):
        data = (
            Sale.objects.values("client__client_type")
            .annotate(
                sales_count=Count("id"),
                total=Coalesce(
                    Sum("total"),
                    Value(Decimal("0.00")),
                    output_field=DecimalField(max_digits=12, decimal_places=2),
                ),
            )
            .order_by("client__client_type")
        )
        return Response(list(data))


class BatchProfitabilityAPIView(APIView):
    permission_classes = [IsSuperUserRole]

    @extend_schema(responses=BatchProfitabilityReportSerializer(many=True))
    def get(self, request):
        batch_filter = request.query_params.get("lote_id")
        queryset = FlockBatch.objects.all().order_by("-start_date", "code")
        if batch_filter:
            queryset = queryset.filter(id=batch_filter)
        batches = list(queryset)

        income_by_batch = {
            item["batch_id"]: item["total_income"]
            for item in SaleDetail.objects.filter(batch_id__isnull=False)
            .values("batch_id")
            .annotate(
                total_income=Coalesce(
                    Sum("subtotal"),
                    Value(Decimal("0.00")),
                    output_field=DecimalField(max_digits=12, decimal_places=2),
                )
            )
        }
        expenses_by_batch = {
            item["batch_id"]: item["total_expenses"]
            for item in Expense.objects.filter(batch_id__isnull=False)
            .values("batch_id")
            .annotate(
                total_expenses=Coalesce(
                    Sum("amount"),
                    Value(Decimal("0.00")),
                    output_field=DecimalField(max_digits=12, decimal_places=2),
                )
            )
        }
        production_by_batch = {
            item["production__batch_id"]: item["total_production"]
            for item in ProductionDetail.objects.filter(production__batch_id__isnull=False)
            .values("production__batch_id")
            .annotate(total_production=Coalesce(Sum("quantity"), 0))
        }

        response = []
        for batch in batches:
            total_income = income_by_batch.get(batch.id, Decimal("0.00"))
            total_expenses = expenses_by_batch.get(batch.id, Decimal("0.00"))
            total_production = production_by_batch.get(batch.id, 0)
            total_mortality = max(batch.initial_quantity - batch.current_quantity, 0)

            response.append(
                {
                    "batch_id": batch.id,
                    "batch": batch.code,
                    "batch_status": batch.status,
                    "total_production": total_production,
                    "total_mortality": total_mortality,
                    "total_income": total_income,
                    "total_expenses": total_expenses,
                    "profit_loss": total_income - total_expenses,
                }
            )
        return Response(response)


class OrdersStatusAPIView(APIView):
    permission_classes = [IsSuperUserOrOperator]

    @extend_schema(responses=OrdersStatusReportSerializer(many=True))
    def get(self, request):
        data = Order.objects.values("status").annotate(count=Count("id")).order_by("status")
        return Response(list(data))
