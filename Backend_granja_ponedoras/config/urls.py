from django.contrib import admin
from django.urls import include, path
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView

from apps.accounts import urls as accounts_urls
from apps.inventory.views import PublicCatalogAPIView
from apps.reports.views import DashboardSummaryAPIView


urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/auth/", include((accounts_urls.auth_urlpatterns, "auth"))),
    path("api/users/", include((accounts_urls.user_urlpatterns, "users"))),
    path("api/clients/", include("apps.clients.urls")),
    path("api/orders/", include("apps.orders.urls")),
    path("api/", include("apps.flocks.urls")),
    path("api/production/", include("apps.production.urls")),
    path("api/inventory/", include("apps.inventory.urls")),
    path("api/public/catalog/", PublicCatalogAPIView.as_view(), name="public-catalog"),
    path("api/public/testimonials/", include("apps.testimonials.urls")),
    path("api/sales/", include("apps.sales.urls")),
    path("api/expenses/", include("apps.expenses.urls")),
    path("api/reports/", include("apps.reports.urls")),
    path("api/dashboard/summary/", DashboardSummaryAPIView.as_view(), name="dashboard-summary"),
    path("api/notifications/", include("apps.notifications.urls")),
    path("api/schema/", SpectacularAPIView.as_view(), name="schema"),
    path("api/docs/", SpectacularSwaggerView.as_view(url_name="schema"), name="swagger-ui"),
]
