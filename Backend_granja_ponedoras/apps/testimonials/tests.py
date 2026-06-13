from rest_framework.test import APITestCase

from .models import Testimonial


class PublicTestimonialsTests(APITestCase):
    def test_can_create_public_testimonial(self):
        response = self.client.post(
            "/api/public/testimonials/",
            {"nombre": "Carlos Perez", "comentario": "Excelente servicio y huevos frescos."},
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(Testimonial.objects.count(), 1)
        self.assertEqual(Testimonial.objects.first().name, "Carlos Perez")

    def test_list_only_active_testimonials(self):
        Testimonial.objects.create(
            name="Activo",
            comment="Comentario visible para clientes.",
            is_active=True,
        )
        Testimonial.objects.create(
            name="Oculto",
            comment="Comentario oculto.",
            is_active=False,
        )

        response = self.client.get("/api/public/testimonials/")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["nombre"], "Activo")
