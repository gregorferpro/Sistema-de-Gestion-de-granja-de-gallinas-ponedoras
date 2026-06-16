from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from apps.clients.models import Client
from apps.orders.models import DeliveryLocation

User = get_user_model()


class UserSerializer(serializers.ModelSerializer):
    contrasena = serializers.CharField(write_only=True, required=False, min_length=6)
    usuario = serializers.CharField(source="username")
    nombre = serializers.CharField(required=False, allow_blank=True)
    correo = serializers.EmailField(source="email")
    rol = serializers.CharField(source="role")
    telefono = serializers.CharField(source="phone", required=False, allow_blank=True)
    activo = serializers.BooleanField(source="is_active", required=False)
    creado_en = serializers.DateTimeField(source="created_at", read_only=True)
    actualizado_en = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = User
        fields = [
            "id",
            "nombre",
            "usuario",
            "correo",
            "rol",
            "telefono",
            "contrasena",
            "activo",
            "creado_en",
            "actualizado_en",
        ]
        read_only_fields = ["id", "creado_en", "actualizado_en"]

    def create(self, validated_data):
        password = validated_data.pop("contrasena", None)
        validated_data["nombre"] = (
            str(validated_data.get("nombre", "")).strip()
            or str(validated_data.get("username", "")).strip()
        )
        user = User(**validated_data)
        if password:
            user.set_password(password)
        else:
            user.set_unusable_password()
        if user.role == User.Role.SUPERUSER:
            user.is_staff = True
            user.is_superuser = True
        user.save()
        return user

    def update(self, instance, validated_data):
        password = validated_data.pop("contrasena", None)
        if "nombre" in validated_data:
            validated_data["nombre"] = str(validated_data["nombre"]).strip()
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        if password:
            instance.set_password(password)
        if instance.role == User.Role.SUPERUSER:
            instance.is_staff = True
            instance.is_superuser = True
        instance.save()
        return instance


class CurrentUserSerializer(UserSerializer):
    class Meta(UserSerializer.Meta):
        read_only_fields = UserSerializer.Meta.fields


class CustomTokenObtainPairSerializer(TokenObtainPairSerializer):
    def to_internal_value(self, data):
        mutable = dict(data)
        if "username" not in mutable and "usuario" in mutable:
            mutable["username"] = mutable["usuario"]
        if "password" not in mutable and "contrasena" in mutable:
            mutable["password"] = mutable["contrasena"]
        return super().to_internal_value(mutable)

    @classmethod
    def get_token(cls, user):
        token = super().get_token(user)
        token["rol"] = user.role
        token["correo"] = user.email
        return token

    def validate(self, attrs):
        normalized_attrs = dict(attrs)
        username_value = normalized_attrs.get(self.username_field, "")
        if isinstance(username_value, str):
            candidate = username_value.strip()
            if "@" in candidate:
                matched_user = User.objects.filter(
                    email__iexact=candidate,
                    is_active=True,
                ).first()
                if matched_user is not None:
                    normalized_attrs[self.username_field] = matched_user.get_username()
            else:
                normalized_attrs[self.username_field] = candidate

        data = super().validate(normalized_attrs)
        user = self.user
        data["user"] = {
            "id": user.id,
            "nombre": user.nombre or user.get_full_name() or user.username,
            "usuario": user.username,
            "correo": user.email,
            "rol": user.role,
            "telefono": user.phone,
            "activo": user.is_active,
            "creado_en": user.created_at,
            "actualizado_en": user.updated_at,
        }
        return data


class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField()


class GoogleTokenSerializer(serializers.Serializer):
    """Serializer for Google OAuth token login."""

    id_token = serializers.CharField(required=True, write_only=True)

    def validate_id_token(self, value):
        """Validate ID token format."""
        if not value or not isinstance(value, str):
            raise serializers.ValidationError("Invalid token format")
        return value

    def to_representation(self, instance):
        """Return login response with tokens and user data."""
        return instance


class ClientRegisterSerializer(serializers.Serializer):
    usuario = serializers.CharField(max_length=150)
    correo = serializers.EmailField()
    contrasena = serializers.CharField(min_length=8, write_only=True)
    nombres = serializers.CharField(max_length=150, required=False, allow_blank=True)
    apellidos = serializers.CharField(max_length=150, required=False, allow_blank=True)
    telefono = serializers.CharField(max_length=30, required=False, allow_blank=True)
    direccion = serializers.CharField(required=False, allow_blank=True)
    referencia = serializers.CharField(required=False, allow_blank=True)
    latitud = serializers.DecimalField(
        max_digits=9,
        decimal_places=6,
        required=False,
        allow_null=True,
    )
    longitud = serializers.DecimalField(
        max_digits=9,
        decimal_places=6,
        required=False,
        allow_null=True,
    )
    tipo_cliente = serializers.ChoiceField(
        choices=Client.ClientType.choices,
        default=Client.ClientType.FINAL_CONSUMER,
    )

    def validate_usuario(self, value):
        normalized = value.strip()
        if not normalized:
            raise serializers.ValidationError("El nombre de usuario es obligatorio")
        if User.objects.filter(username__iexact=normalized).exists():
            raise serializers.ValidationError("Este nombre de usuario ya está en uso")
        return normalized

    def validate_correo(self, value):
        normalized = value.strip().lower()
        if User.objects.filter(email__iexact=normalized).exists():
            raise serializers.ValidationError("Este correo ya está registrado")
        return normalized

    def validate_contrasena(self, value):
        try:
            validate_password(value)
        except DjangoValidationError as error:
            raise serializers.ValidationError(list(error.messages))
        return value

    def create(self, validated_data):
        password = validated_data.pop("contrasena")
        client_type = validated_data.pop(
            "tipo_cliente",
            Client.ClientType.FINAL_CONSUMER,
        )
        first_name = validated_data.get("nombres", "").strip()
        last_name = validated_data.get("apellidos", "").strip()
        username = validated_data["usuario"]
        email = validated_data["correo"]
        phone = validated_data.get("telefono", "").strip()
        address = validated_data.get("direccion", "").strip()
        reference = validated_data.get("referencia", "").strip()
        latitude = validated_data.get("latitud")
        longitude = validated_data.get("longitud")

        user = User.objects.create_user(
            username=username,
            email=email,
            password=password,
            first_name=first_name,
            last_name=last_name,
            phone=phone,
            role=User.Role.CLIENT,
            is_active=True,
        )

        full_name = " ".join(part for part in [first_name, last_name] if part).strip()
        client_name = full_name or username
        user.nombre = client_name
        user.save(update_fields=["nombre"])

        client = Client.objects.create(
            user=user,
            name=client_name,
            phone=phone,
            email=email,
            address=address,
            client_type=client_type,
        )
        if address or reference or latitude is not None or longitude is not None:
            DeliveryLocation.objects.create(
                client=client,
                address=address or "Ubicacion registrada por cliente",
                reference=reference,
                latitude=latitude,
                longitude=longitude,
            )
        return user


class PasswordResetRequestSerializer(serializers.Serializer):
    """Serializer for requesting a password reset."""

    correo = serializers.EmailField(required=True)

    def validate_correo(self, value):
        """Normalize email without revealing account existence."""
        return value.strip().lower()


class PasswordResetConfirmSerializer(serializers.Serializer):
    """Serializer for confirming password reset with token."""

    uid = serializers.CharField(required=True)
    token = serializers.CharField(required=True)
    new_password = serializers.CharField(
        required=True, min_length=8, write_only=True
    )
    confirm_password = serializers.CharField(required=False, write_only=True)

    def validate_new_password(self, value):
        """Apply Django password policy validators."""
        try:
            validate_password(value)
        except DjangoValidationError as error:
            raise serializers.ValidationError(list(error.messages))
        return value

    def validate(self, attrs):
        """Validate that passwords match."""
        confirm_password = attrs.get("confirm_password")
        if confirm_password and attrs.get("new_password") != confirm_password:
            raise serializers.ValidationError(
                {"confirm_password": "Las contraseas no coinciden"}
            )
        return attrs
