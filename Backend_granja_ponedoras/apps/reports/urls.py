from django.urls import path

from .views import (
    BatchProfitabilityAPIView,
    MonthlyReportAPIView,
    OrdersStatusAPIView,
    ProductionReportAPIView,
    SalesByCategoryAPIView,
    SalesByClientTypeAPIView,
)


urlpatterns = [
    path("monthly/", MonthlyReportAPIView.as_view(), name="reports-monthly"),
    path("production/", ProductionReportAPIView.as_view(), name="reports-production"),
    path("sales-by-category/", SalesByCategoryAPIView.as_view(), name="reports-sales-by-category"),
    path("sales-by-client-type/", SalesByClientTypeAPIView.as_view(), name="reports-sales-by-client-type"),
    path("batch-profitability/", BatchProfitabilityAPIView.as_view(), name="reports-batch-profitability"),
    path("orders-status/", OrdersStatusAPIView.as_view(), name="reports-orders-status"),
]
