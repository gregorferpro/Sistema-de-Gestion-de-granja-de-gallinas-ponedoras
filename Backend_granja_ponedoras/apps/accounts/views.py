from django.contrib.auth import get_user_model
from django.core.mail import send_mail
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, status, viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from drf_spectacular.utils import extend_schema
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView
from django.conf import settings

from .permissions import IsOwnerOrSuperUser, IsSuperUserRole, is_superuser_role
from .serializers import (
    ClientRegisterSerializer,
    CustomTokenObtainPairSerializer,
    CurrentUserSerializer,
    GoogleTokenSerializer,
    LogoutSerializer,
    PasswordResetConfirmSerializer,
    PasswordResetRequestSerializer,
    UserSerializer,
)
from .services import GoogleOAuthService


User = get_user_model()


def _build_password_reset_url(uid: str, token: str) -> str:
    """Build a frontend reset URL compatible with Flutter Web hash routing."""
    frontend_base = settings.FRONTEND_BASE_URL.strip() or "http://localhost:5173"
    frontend_base = frontend_base.rstrip("/")
    query = f"uid={uid}&token={token}"

    if "#/" in frontend_base or frontend_base.endswith("#"):
        return f"{frontend_base}/reset-password{query}"

    return f"{frontend_base}/#/reset-password{query}"


class CustomTokenObtainPairView(TokenObtainPairView):
    serializer_class = CustomTokenObtainPairSerializer
    permission_classes = []


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]
    serializer_class = LogoutSerializer

    @extend_schema(request=LogoutSerializer, responses={205: None})
    def post(self, request):
        serializer = LogoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        refresh_token = serializer.validated_data["refresh"]
        token = RefreshToken(refresh_token)
        token.blacklist()
        return Response(status=status.HTTP_205_RESET_CONTENT)


class MeView(APIView):
    permission_classes = [IsAuthenticated]
    serializer_class = CurrentUserSerializer

    @extend_schema(responses=CurrentUserSerializer)
    def get(self, request):
        return Response(CurrentUserSerializer(request.user).data)


class GoogleLoginView(APIView):
    """API endpoint for Google Sign-In authentication."""

    permission_classes = []
    serializer_class = GoogleTokenSerializer

    @extend_schema(
        request=GoogleTokenSerializer,
        responses={
            200: {
                "type": "object",
                "properties": {
                    "access": {"type": "string"},
                    "refresh": {"type": "string"},
                    "user": {
                        "type": "object",
                        "properties": {
                            "id": {"type": "integer"},
                            "username": {"type": "string"},
                            "email": {"type": "string"},
                            "role": {"type": "string"},
                            "full_name": {"type": "string"},
                        },
                    },
                },
            },
            400: {"type": "object"},
        },
    )
    def post(self, request):
        """
        Authenticate user with Google ID token.

        Request body:
        {
            "id_token": "google_id_token_here"
        }
        """
        serializer = GoogleTokenSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        id_token_str = serializer.validated_data["id_token"]

        if not settings.GOOGLE_CLIENT_ID:
            return Response(
                {"detail": "Google OAuth no esta configurado en el servidor"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

        # Verify token with Google
        try:
            google_service = GoogleOAuthService(settings.GOOGLE_CLIENT_ID)
            google_payload = google_service.verify_id_token(id_token_str)
        except ValueError:
            return Response(
                {"detail": "Google OAuth no esta configurado en el servidor"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

        if not google_payload:
            return Response(
                {"detail": "Token de Google inválido o expirado"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            # Get or create user from Google data
            user, _ = google_service.get_or_create_user_from_google(google_payload)
        except Exception:
            return Response(
                {"detail": "No se pudo procesar la autenticacion con Google"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Generate JWT tokens
        refresh = RefreshToken.for_user(user)
        refresh["rol"] = user.role
        refresh["correo"] = user.email

        return Response(
            {
                "access": str(refresh.access_token),
                "refresh": str(refresh),
                "user": {
                    "id": user.id,
                    "nombre": user.nombre or user.get_full_name() or user.username,
                    "usuario": user.username,
                    "correo": user.email,
                    "rol": user.role,
                    "telefono": user.phone,
                    "activo": user.is_active,
                    "creado_en": user.created_at,
                    "actualizado_en": user.updated_at,
                },
            },
            status=status.HTTP_200_OK,
        )


class ClientRegisterView(APIView):
    permission_classes = []
    serializer_class = ClientRegisterSerializer

    @extend_schema(
        request=ClientRegisterSerializer,
        responses={
            201: {
                "type": "object",
                "properties": {
                    "access": {"type": "string"},
                    "refresh": {"type": "string"},
                    "user": {
                        "type": "object",
                        "properties": {
                            "id": {"type": "integer"},
                            "username": {"type": "string"},
                            "email": {"type": "string"},
                            "role": {"type": "string"},
                            "full_name": {"type": "string"},
                        },
                    },
                },
            },
            400: {"type": "object"},
        },
    )
    def post(self, request):
        serializer = ClientRegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        refresh = RefreshToken.for_user(user)
        refresh["rol"] = user.role
        refresh["correo"] = user.email

        return Response(
            {
                "access": str(refresh.access_token),
                "refresh": str(refresh),
                "user": {
                    "id": user.id,
                    "nombre": user.nombre or user.get_full_name() or user.username,
                    "usuario": user.username,
                    "correo": user.email,
                    "rol": user.role,
                    "telefono": user.phone,
                    "activo": user.is_active,
                    "creado_en": user.created_at,
                    "actualizado_en": user.updated_at,
                },
            },
            status=status.HTTP_201_CREATED,
        )


class PasswordResetRequestView(APIView):
    """API endpoint for requesting a password reset email."""

    permission_classes = []
    serializer_class = PasswordResetRequestSerializer

    @extend_schema(
        request=PasswordResetRequestSerializer,
        responses={200: {"type": "object"}},
    )
    def post(self, request):
        """
        Request a password reset email.

        Request body:
        {
            "correo": "usuario@ejemplo.com"
        }
        """
        serializer = PasswordResetRequestSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        email = serializer.validated_data["correo"]
        generic_message = (
            "Si el correo existe en nuestro sistema, recibirás instrucciones para recuperar tu contraseña."
        )

        # Find active user by email in a case-insensitive way.
        user = User.objects.filter(email__iexact=email, is_active=True).first()
        if user is None:
            # For security, always return the same success message.
            return Response({"detail": generic_message}, status=status.HTTP_200_OK)

        # Generate password reset token
        from django.contrib.auth.tokens import default_token_generator
        from django.utils.encoding import force_bytes
        from django.utils.http import urlsafe_base64_encode

        uid = urlsafe_base64_encode(force_bytes(user.pk))
        token = default_token_generator.make_token(user)
        reset_url = _build_password_reset_url(uid=uid, token=token)

        send_mail(
            subject="Recuperación de contraseña - Avícola Santiaguito",
            message=(
                "Hola,\n\n"
                "Recibimos una solicitud para restablecer tu contraseña.\n"
                f"Ingresa a este enlace para continuar:\n{reset_url}\n\n"
                "Si no solicitaste este cambio, puedes ignorar este correo."
            ),
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
            fail_silently=True,
        )

        return Response({"detail": generic_message}, status=status.HTTP_200_OK)


class PasswordResetConfirmView(APIView):
    """API endpoint for confirming password reset with token."""

    permission_classes = []
    serializer_class = PasswordResetConfirmSerializer

    @extend_schema(
        request=PasswordResetConfirmSerializer,
        responses={200: {"type": "object"}},
    )
    def post(self, request):
        """
        Confirm password reset with token and UID.

        Request body:
        {
            "uid": "encoded_user_id",
            "token": "reset_token",
            "new_password": "new_password_here",
            "confirm_password": "new_password_here"
        }
        """
        serializer = PasswordResetConfirmSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        uid = serializer.validated_data["uid"]
        token = serializer.validated_data["token"]
        new_password = serializer.validated_data["new_password"]

        # Decode user ID
        from django.contrib.auth.tokens import default_token_generator
        from django.utils.encoding import force_str
        from django.utils.http import urlsafe_base64_decode

        try:
            user_id = force_str(urlsafe_base64_decode(uid))
            user = User.objects.get(pk=user_id)
        except (User.DoesNotExist, ValueError, TypeError):
            return Response(
                {"detail": "Token inválido o expirado"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Verify token
        if not default_token_generator.check_token(user, token):
            return Response(
                {"detail": "Token inválido o expirado"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Update password
        user.set_password(new_password)
        user.save()

        return Response(
            {"detail": "Contraseña actualizada exitosamente"},
            status=status.HTTP_200_OK,
        )


class UserViewSet(viewsets.ModelViewSet):
    serializer_class = UserSerializer
    queryset = User.objects.all().order_by("id")
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["role", "is_active"]
    search_fields = ["username", "email", "first_name", "last_name", "phone"]
    ordering_fields = ["id", "username", "created_at"]

    def get_queryset(self):
        queryset = self.queryset
        role = self.request.query_params.get("rol")
        active = self.request.query_params.get("activo")

        if role:
            queryset = queryset.filter(role=role)
        if active is not None and str(active).strip() != "":
            active_flag = str(active).strip().lower() in {"true", "1", "si", "sí"}
            queryset = queryset.filter(is_active=active_flag)

        if is_superuser_role(self.request.user):
            return queryset
        return queryset.filter(id=self.request.user.id)

    def get_permissions(self):
        if self.action in ["retrieve"]:
            return [IsAuthenticated(), IsOwnerOrSuperUser()]
        return [IsSuperUserRole()]

