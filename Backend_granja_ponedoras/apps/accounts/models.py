from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    class Role(models.TextChoices):
        SUPERUSER = "SUPERUSER", "Superusuario"
        OPERATOR = "OPERATOR", "Operador"
        CLIENT = "CLIENT", "Cliente"

    username = models.CharField(max_length=150, unique=True, db_column="usuario")
    password = models.CharField(max_length=128, db_column="contrasena")
    is_active = models.BooleanField(default=True, db_column="activo")
    nombre = models.CharField(max_length=180, blank=True, default="", db_column="nombre")
    email = models.EmailField(unique=True, db_column="correo")
    role = models.CharField(max_length=20, choices=Role.choices, default=Role.CLIENT, db_column="rol")
    phone = models.CharField(max_length=30, blank=True, db_column="telefono")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "usuario"
        verbose_name = "usuario"
        verbose_name_plural = "usuarios"

    def __str__(self):
        return f"{self.username} ({self.role})"
