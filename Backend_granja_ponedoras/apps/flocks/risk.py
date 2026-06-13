from __future__ import annotations

from datetime import timedelta

from django.db.models import Avg

from .models import FlockMonitoring, HealthEvent


EARLY_WARNING_NOTE = (
    "Alerta temprana basada en registros del sistema. "
    "No reemplaza un diagnostico veterinario definitivo."
)

RISK_LABELS = {
    FlockMonitoring.RiskLevel.NORMAL: "Riesgo sanitario bajo",
    FlockMonitoring.RiskLevel.OBSERVATION: "Riesgo en observacion",
    FlockMonitoring.RiskLevel.ALERT: "Riesgo sanitario moderado",
    FlockMonitoring.RiskLevel.CRITICAL: "Riesgo sanitario critico",
}


def _append_unique(target: list[str], value: str) -> None:
    if value not in target:
        target.append(value)


def _risk_level_from_score(score: int) -> str:
    if score <= 25:
        return FlockMonitoring.RiskLevel.NORMAL
    if score <= 50:
        return FlockMonitoring.RiskLevel.OBSERVATION
    if score <= 75:
        return FlockMonitoring.RiskLevel.ALERT
    return FlockMonitoring.RiskLevel.CRITICAL


def _clamp_score(value: int) -> int:
    return max(0, min(100, value))


def _build_vaccine_suggestions(
    *,
    batch_stage: str,
    risk_level: str,
    disease_events: int,
    treatment_events: int,
    vaccine_events: int,
) -> list[str]:
    suggestions: list[str] = []

    if batch_stage == "DEVELOPMENT":
        suggestions.append(
            "Etapa desarrollo: verificar calendario base (Newcastle/Bronquitis e IBD segun edad).",
        )
    else:
        suggestions.append(
            "Etapa produccion: mantener refuerzos programados (Newcastle/Bronquitis) y control preventivo.",
        )

    if risk_level in [FlockMonitoring.RiskLevel.ALERT, FlockMonitoring.RiskLevel.CRITICAL]:
        suggestions.append(
            "Riesgo alto: priorizar evaluacion veterinaria para definir refuerzo o ajuste del plan vacunal.",
        )
    elif risk_level == FlockMonitoring.RiskLevel.OBSERVATION:
        suggestions.append(
            "Riesgo en observacion: revisar cumplimiento del calendario y vigilancia clinica diaria.",
        )

    if disease_events > 0:
        suggestions.append(
            "Con eventos de enfermedad recientes, no aplicar vacunas sin revision clinica previa.",
        )
    if treatment_events >= 2:
        suggestions.append(
            "Tratamientos repetidos: coordinar con veterinario antes de cualquier refuerzo.",
        )

    if vaccine_events == 0:
        suggestions.append(
            "No hay vacunas registradas esta semana: confirmar si corresponde aplicar dosis programada.",
        )
    else:
        suggestions.append(
            "Se registraron vacunas recientes: monitorear reaccion postvacunal y consumo de agua/alimento.",
        )

    suggestions.append(
        "Estas sugerencias son orientativas y no reemplazan la indicacion veterinaria.",
    )
    return suggestions


def calculate_flock_risk(monitoring_record: FlockMonitoring) -> dict[str, object]:
    score = 0
    reasons: list[str] = []
    recommendations: list[str] = []
    incomplete_data = False

    previous_record = (
        FlockMonitoring.objects.filter(
            batch=monitoring_record.batch,
            date__lt=monitoring_record.date,
        )
        .order_by("-date", "-created_at")
        .first()
    )

    recent_history_qs = (
        FlockMonitoring.objects.filter(
            batch=monitoring_record.batch,
            date__lte=monitoring_record.date,
        )
        .exclude(id=monitoring_record.id)
        .order_by("-date", "-created_at")
    )

    alive_base = max(
        monitoring_record.alive_birds + monitoring_record.daily_mortality,
        1,
    )
    mortality_rate = (monitoring_record.daily_mortality / alive_base) * 100
    if mortality_rate >= 5:
        score += 32
        _append_unique(reasons, "Mortalidad diaria superior a lo esperado.")
        _append_unique(
            recommendations,
            "Activar protocolo sanitario del lote y revisar aves de riesgo.",
        )
    elif mortality_rate >= 3:
        score += 24
        _append_unique(reasons, "Mortalidad diaria elevada.")
        _append_unique(
            recommendations,
            "Reforzar monitoreo sanitario y control de consumo de agua.",
        )
    elif mortality_rate >= 1.5:
        score += 14
        _append_unique(reasons, "Mortalidad diaria por encima del rango normal.")
        _append_unique(
            recommendations,
            "Incrementar observacion de comportamiento y apetito de las aves.",
        )
    elif mortality_rate >= 0.8:
        score += 8
        _append_unique(reasons, "Mortalidad diaria con tendencia al alza.")

    if previous_record is None:
        incomplete_data = True
    else:
        alive_drop = previous_record.alive_birds - monitoring_record.alive_birds
        if alive_drop > 0:
            alive_drop_pct = (alive_drop / max(previous_record.alive_birds, 1)) * 100
            if alive_drop_pct >= 6:
                score += 20
                _append_unique(
                    reasons,
                    "Caida brusca de aves vivas respecto al registro anterior.",
                )
                _append_unique(
                    recommendations,
                    "Verificar causas de perdida y reforzar bioseguridad.",
                )
            elif alive_drop_pct >= 3:
                score += 12
                _append_unique(
                    reasons,
                    "Disminucion importante de aves vivas en el lote.",
                )
            elif alive_drop_pct >= 1:
                score += 6
                _append_unique(reasons, "Variacion negativa de aves vivas.")

        if previous_record.daily_mortality > 0 and (
            monitoring_record.daily_mortality
            > (previous_record.daily_mortality * 1.4)
        ):
            score += 8
            _append_unique(
                reasons,
                "Tendencia creciente de mortalidad frente al registro anterior.",
            )
            _append_unique(
                recommendations,
                "Auditar alimentacion, hidratacion y ventilacion del galpon.",
            )

    recent_avg_mortality = recent_history_qs[:5].aggregate(
        avg_mortality=Avg("daily_mortality"),
    )["avg_mortality"]
    if recent_avg_mortality is not None and recent_avg_mortality > 0:
        if monitoring_record.daily_mortality >= (recent_avg_mortality * 1.5):
            score += 9
            _append_unique(
                reasons,
                "Mortalidad actual superior al promedio reciente del lote.",
            )

    temperature = monitoring_record.temperature
    if temperature is None:
        incomplete_data = True
    else:
        temp_value = float(temperature)
        if temp_value < 13 or temp_value > 32:
            score += 20
            _append_unique(reasons, "Temperatura en rango critico.")
            _append_unique(
                recommendations,
                "Revisar ventilacion, sombreado y control termico del galpon.",
            )
        elif temp_value < 16 or temp_value > 28:
            score += 13
            _append_unique(reasons, "Temperatura fuera de rango recomendado.")
            _append_unique(
                recommendations,
                "Ajustar flujo de aire y fuentes de calor/frio del ambiente.",
            )
        elif temp_value < 18 or temp_value > 24:
            score += 7
            _append_unique(reasons, "Temperatura con desvio moderado.")

    humidity = monitoring_record.humidity
    if humidity is None:
        incomplete_data = True
    else:
        humidity_value = float(humidity)
        if humidity_value < 35 or humidity_value > 85:
            score += 18
            _append_unique(reasons, "Humedad en rango critico.")
            _append_unique(
                recommendations,
                "Corregir ventilacion y humedad de cama para estabilizar ambiente.",
            )
        elif humidity_value < 45 or humidity_value > 75:
            score += 12
            _append_unique(reasons, "Humedad fuera de rango recomendado.")
        elif humidity_value < 50 or humidity_value > 70:
            score += 7
            _append_unique(reasons, "Humedad con desvio moderado.")

    if monitoring_record.health_status == FlockMonitoring.HealthStatus.ALERT:
        score += 16
        _append_unique(reasons, "Estado sanitario reportado en alerta.")
        _append_unique(
            recommendations,
            "Mantener monitoreo cercano y seguimiento de signos clinicos.",
        )
    elif monitoring_record.health_status == FlockMonitoring.HealthStatus.CRITICAL:
        score += 30
        _append_unique(reasons, "Estado sanitario reportado como critico.")
        _append_unique(
            recommendations,
            "Notificar de inmediato al responsable veterinario del lote.",
        )

    weight_value = monitoring_record.average_weight
    if weight_value is None:
        incomplete_data = True
    else:
        if previous_record is None or previous_record.average_weight is None:
            incomplete_data = True
        else:
            previous_weight = float(previous_record.average_weight)
            if previous_weight > 0:
                weight_delta_pct = (
                    (float(weight_value) - previous_weight) / previous_weight
                ) * 100
                if weight_delta_pct <= -12:
                    score += 16
                    _append_unique(
                        reasons,
                        "Caida fuerte en el peso promedio frente al registro anterior.",
                    )
                    _append_unique(
                        recommendations,
                        "Evaluar formulacion de alimento y estado digestivo.",
                    )
                elif weight_delta_pct <= -6:
                    score += 10
                    _append_unique(
                        reasons,
                        "Disminucion de peso promedio en el lote.",
                    )
                elif weight_delta_pct >= 15:
                    score += 5
                    _append_unique(
                        reasons,
                        "Variacion atipica de peso promedio detectada.",
                    )

    recent_window_start = monitoring_record.date - timedelta(days=7)
    recent_events = HealthEvent.objects.filter(
        batch=monitoring_record.batch,
        date__gte=recent_window_start,
        date__lte=monitoring_record.date,
    )
    disease_events = recent_events.filter(event_type=HealthEvent.EventType.DISEASE).count()
    treatment_events = recent_events.filter(event_type=HealthEvent.EventType.TREATMENT).count()
    observation_events = recent_events.filter(event_type=HealthEvent.EventType.OBSERVATION).count()
    vaccine_events = recent_events.filter(event_type=HealthEvent.EventType.VACCINE).count()

    if disease_events >= 2:
        score += 24
        _append_unique(reasons, "Multiples eventos de enfermedad recientes.")
        _append_unique(
            recommendations,
            "Revisar historico clinico y plan de contencion sanitaria.",
        )
    elif disease_events == 1:
        score += 16
        _append_unique(reasons, "Evento de enfermedad reciente en el lote.")
        _append_unique(
            recommendations,
            "Dar seguimiento diario a aves con signos de enfermedad.",
        )

    if treatment_events >= 2:
        score += 10
        _append_unique(reasons, "Incremento de tratamientos sanitarios recientes.")
    elif treatment_events == 1:
        score += 6
        _append_unique(reasons, "Tratamiento sanitario reciente registrado.")

    if observation_events >= 3:
        score += 6
        _append_unique(
            reasons,
            "Alta frecuencia de observaciones sanitarias en la ultima semana.",
        )

    final_score = _clamp_score(int(round(score)))
    risk_level = _risk_level_from_score(final_score)
    risk_label = RISK_LABELS[risk_level]

    if incomplete_data:
        _append_unique(
            reasons,
            "Datos incompletos para prediccion precisa.",
        )
        _append_unique(
            recommendations,
            "Completar peso, temperatura y humedad en cada registro diario.",
        )

    if not recommendations:
        recommendations.append("Mantener monitoreo diario y bioseguridad preventiva.")

    vaccine_suggestions = _build_vaccine_suggestions(
        batch_stage=monitoring_record.batch.stage,
        risk_level=risk_level,
        disease_events=disease_events,
        treatment_events=treatment_events,
        vaccine_events=vaccine_events,
    )

    summary = (
        f"{risk_label}. {EARLY_WARNING_NOTE}"
        if not incomplete_data
        else f"{risk_label}. Datos incompletos para prediccion precisa. {EARLY_WARNING_NOTE}"
    )

    return {
        "risk_score": final_score,
        "risk_level": risk_level,
        "risk_label": risk_label,
        "reasons": reasons,
        "recommendations": recommendations,
        "vaccine_suggestions": vaccine_suggestions,
        "prediction_summary": summary,
        "is_partial": incomplete_data,
    }


def apply_flock_risk(
    monitoring_record: FlockMonitoring,
    *,
    persist: bool = True,
) -> dict[str, object]:
    risk_data = calculate_flock_risk(monitoring_record)
    monitoring_record.risk_score = int(risk_data["risk_score"])
    monitoring_record.risk_level = str(risk_data["risk_level"])
    monitoring_record.prediction_summary = str(risk_data["prediction_summary"])
    monitoring_record.risk_reasons = list(risk_data["reasons"])
    monitoring_record.recommendations = list(risk_data["recommendations"])
    monitoring_record.vaccine_suggestions = list(risk_data["vaccine_suggestions"])
    if persist:
        monitoring_record.save(
            update_fields=[
                "risk_score",
                "risk_level",
                "prediction_summary",
                "risk_reasons",
                "recommendations",
                "vaccine_suggestions",
            ],
        )
    return risk_data
