from django.contrib.auth import get_user_model
from datetime import timedelta
from django.utils import timezone
from rest_framework.test import APITestCase

from .models import FlockBatch, FlockMonitoring, HealthEvent


class FlockTests(APITestCase):
    def test_operator_can_register_monitoring(self):
        user = get_user_model().objects.create_user(
            username="operador",
            email="operador@test.com",
            password="operador123",
            role="OPERATOR",
        )
        batch = FlockBatch.objects.create(
            code="L-001",
            start_date=timezone.localdate(),
            initial_quantity=100,
        )
        self.client.force_authenticate(user=user)
        response = self.client.post(
            "/api/monitoring/",
            {
                "lote_id": batch.id,
                "fecha": str(timezone.localdate()),
                "aves_vivas": 98,
                "mortalidad_diaria": 2,
                "estado_salud": "NORMAL",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        batch.refresh_from_db()
        self.assertEqual(batch.current_quantity, 98)
        self.assertIn("puntaje_riesgo", response.data)
        self.assertIn("nivel_riesgo", response.data)
        self.assertIn("resumen_prediccion", response.data)
        self.assertIn("sugerencias_vacunas", response.data)

    def test_monitoring_risk_endpoint_returns_latest_prediction(self):
        user = get_user_model().objects.create_user(
            username="super",
            email="super@test.com",
            password="super12345",
            role="SUPERUSER",
        )
        batch = FlockBatch.objects.create(
            code="L-002",
            start_date=timezone.localdate() - timedelta(days=3),
            initial_quantity=100,
        )
        self.client.force_authenticate(user=user)

        FlockMonitoring.objects.create(
            batch=batch,
            date=timezone.localdate() - timedelta(days=1),
            alive_birds=100,
            daily_mortality=1,
            average_weight=1.80,
            temperature=23,
            humidity=65,
            health_status=FlockMonitoring.HealthStatus.NORMAL,
            created_by=user,
        )
        HealthEvent.objects.create(
            batch=batch,
            date=timezone.localdate(),
            event_type=HealthEvent.EventType.DISEASE,
            description="Aves con sintomas respiratorios",
            responsible="Veterinario",
            created_by=user,
        )
        FlockMonitoring.objects.create(
            batch=batch,
            date=timezone.localdate(),
            alive_birds=94,
            daily_mortality=6,
            average_weight=1.55,
            temperature=31,
            humidity=82,
            health_status=FlockMonitoring.HealthStatus.ALERT,
            created_by=user,
        )

        response = self.client.get(f"/api/flocks/{batch.id}/risk/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["lote_id"], batch.id)
        self.assertGreaterEqual(response.data["puntaje_riesgo"], 51)
        self.assertIn(response.data["nivel_riesgo"], ["ALERT", "CRITICAL"])
        self.assertTrue(response.data["razones_riesgo"])
        self.assertTrue(response.data["sugerencias_vacunas"])

    def test_risk_endpoint_without_monitoring_returns_partial_prediction(self):
        user = get_user_model().objects.create_user(
            username="operador2",
            email="operador2@test.com",
            password="operador123",
            role="OPERATOR",
        )
        batch = FlockBatch.objects.create(
            code="L-003",
            start_date=timezone.localdate(),
            initial_quantity=120,
        )
        self.client.force_authenticate(user=user)
        response = self.client.get(f"/api/flocks/{batch.id}/risk/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["puntaje_riesgo"], 0)
        self.assertTrue(response.data["es_parcial"])
        self.assertTrue(response.data["sugerencias_vacunas"])

    def test_development_stage_allows_growth_in_alive_birds(self):
        user = get_user_model().objects.create_user(
            username="operador_growth",
            email="operador_growth@test.com",
            password="operador123",
            role="OPERATOR",
        )
        batch = FlockBatch.objects.create(
            code="L-004",
            start_date=timezone.localdate(),
            initial_quantity=100,
            current_quantity=100,
            stage="DEVELOPMENT",
        )
        self.client.force_authenticate(user=user)

        response = self.client.post(
            "/api/monitoring/",
            {
                "lote_id": batch.id,
                "fecha": str(timezone.localdate()),
                "aves_vivas": 120,
                "mortalidad_diaria": 0,
                "estado_salud": "NORMAL",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        batch.refresh_from_db()
        self.assertEqual(batch.current_quantity, 120)
        self.assertEqual(batch.initial_quantity, 120)
