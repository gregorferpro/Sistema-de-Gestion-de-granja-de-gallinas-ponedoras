from django.urls import path
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenRefreshView

from .views import (
    ClientRegisterView,
    CustomTokenObtainPairView,
    GoogleLoginView,
    LogoutView,
    MeView,
    PasswordResetConfirmView,
    PasswordResetRequestView,
    UserViewSet,
)


auth_urlpatterns = [
    path("login/", CustomTokenObtainPairView.as_view(), name="login"),
    path("register/", ClientRegisterView.as_view(), name="client-register"),
    path("google/", GoogleLoginView.as_view(), name="google-login"),
    path("password-reset/", PasswordResetRequestView.as_view(), name="password-reset"),
    path("contrasena-reset/", PasswordResetRequestView.as_view(), name="contrasena-reset"),
    path(
        "password-reset-confirm/",
        PasswordResetConfirmView.as_view(),
        name="password-reset-confirm",
    ),
    path(
        "contrasena-reset-confirm/",
        PasswordResetConfirmView.as_view(),
        name="contrasena-reset-confirm",
    ),
    path("refresh/", TokenRefreshView.as_view(), name="token-refresh"),
    path("logout/", LogoutView.as_view(), name="logout"),
    path("me/", MeView.as_view(), name="me"),
]

router = DefaultRouter()
router.register("", UserViewSet, basename="users")
user_urlpatterns = router.urls

urlpatterns = auth_urlpatterns + user_urlpatterns
