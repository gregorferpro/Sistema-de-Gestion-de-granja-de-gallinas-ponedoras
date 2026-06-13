from django.db import models


class Testimonial(models.Model):
    client = models.ForeignKey(
        "clients.Client",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="testimonials",
        db_column="cliente_id",
    )
    name = models.CharField(max_length=80, db_column="nombre")
    comment = models.TextField(db_column="comentario")
    is_active = models.BooleanField(default=True, db_column="activo")
    created_at = models.DateTimeField(auto_now_add=True, db_column="creado_en")

    class Meta:
        db_table = "testimonio_cliente"
        verbose_name = "testimonio"
        verbose_name_plural = "testimonios"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.name}: {self.comment[:30]}"
