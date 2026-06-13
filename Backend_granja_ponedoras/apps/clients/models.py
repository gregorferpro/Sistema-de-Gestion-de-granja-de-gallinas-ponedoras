from django.conf import settings
from django.db import models


class Client(models.Model):
    class ClientType(models.TextChoices):
        DISTRIBUTOR = "DISTRIBUTOR", "Distribuidor"
        STORE = "STORE", "Tienda"
        FINAL_CONSUMER = "FINAL_CONSUMER", "Consumidor final"

    name = models.CharField(max_length=150, db_column="nombre")
    phone = models.CharField(max_length=30, blank=True, db_column="telefono")
    email = models.EmailField(blank=True, db_column="correo")
    address = models.TextField(blank=True, db_column="direccion")
    client_type = models.CharField(
        max_length=30,
        choices=ClientType.choices,
        default=ClientType.FINAL_CONSUMER,
        db_column="tipo_cliente",
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="client_profiles",
        db_column="usuario_id",
    )
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")
    updated_at = models.DateTimeField(auto_now=True, db_column="actualizado_en")

    class Meta:
        db_table = "cliente"
        verbose_name = "cliente"
        verbose_name_plural = "clientes"

    def __str__(self):
        return self.name
