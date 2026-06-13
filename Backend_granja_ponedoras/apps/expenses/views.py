from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, viewsets

from apps.accounts.permissions import IsSuperUserRole

from .models import Expense
from .serializers import ExpenseSerializer


class ExpenseViewSet(viewsets.ModelViewSet):
    serializer_class = ExpenseSerializer
    permission_classes = [IsSuperUserRole]
    queryset = Expense.objects.select_related("batch", "created_by").all()
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["date", "expense_type", "stage", "batch"]
    search_fields = ["description", "batch__code"]
    ordering_fields = ["date", "amount", "created_at"]

    def get_queryset(self):
        queryset = super().get_queryset()
        tipo_egreso = self.request.query_params.get("tipo_egreso")
        etapa = self.request.query_params.get("etapa")
        lote = self.request.query_params.get("lote_id")
        month = self.request.query_params.get("mes")
        year = self.request.query_params.get("anio")
        if tipo_egreso:
            queryset = queryset.filter(expense_type=tipo_egreso)
        if etapa:
            queryset = queryset.filter(stage=etapa)
        if lote:
            queryset = queryset.filter(batch_id=lote)
        if month:
            queryset = queryset.filter(date__month=month)
        if year:
            queryset = queryset.filter(date__year=year)
        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)
