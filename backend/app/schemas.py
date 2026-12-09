"""Esquemas Pydantic para el contrato de la API entre Python y Flutter."""

from typing import List, Literal
from pydantic import BaseModel, Field


TimeSlot = Literal["madrugada", "manana", "tarde", "noche"]


class Coordinate(BaseModel):
    lat: float = Field(..., ge=-90.0, le=90.0, description="Latitud")
    lon: float = Field(..., ge=-180.0, le=180.0, description="Longitud")


class RouteRequest(BaseModel):
    origin: Coordinate
    destination: Coordinate
    time_slot: TimeSlot = Field(
        default="noche",
        description="Franja horaria para estimar exposición histórica",
    )
    alpha: float = Field(
        default=2.0,
        ge=0.0,
        le=20.0,
        description="Sensibilidad al riesgo en Costo = longitud + alpha * riesgo_estimado",
    )


class RouteOption(BaseModel):
    geometry: List[Coordinate]
    segment_risks: List[float] = Field(
        default_factory=list,
        description="Riesgo normalizado [0, 1] de cada tramo entre puntos consecutivos",
    )
    segment_sectors: List[str] = Field(
        default_factory=list,
        description="Nombre del sector catastral de cada tramo",
    )
    distance_meters: float
    estimated_minutes: float
    accumulated_risk: float


class RouteComparison(BaseModel):
    extra_distance_meters: float
    extra_distance_percent: float
    extra_minutes: float
    risk_reduction_percent: float


class RouteResponse(BaseModel):
    shortest_route: RouteOption
    echele_ojo_route: RouteOption
    comparison: RouteComparison
    disclaimer: str = (
        "Estimación basada en exposición a denuncias históricas por sector. "
        "No constituye una garantía de seguridad."
    )
