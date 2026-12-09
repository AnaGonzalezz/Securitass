"""Configuración central del backend Echele Ojo."""

from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_RAW_DIR = BASE_DIR / "data" / "raw"
DATA_PROCESSED_DIR = BASE_DIR / "data" / "processed"
ARTIFACTS_DIR = BASE_DIR / "artifacts"

# Localidades piloto en Bogotá D.C.
PILOT_PLACES = [
    "Teusaquillo, Bogotá, Colombia",
    "Chapinero, Bogotá, Colombia",
]

# Partición temporal estricta: últimos N meses reservados para evaluación final
HOLDOUT_MONTHS = 6

# Velocidad peatonal promedio en m/s (~4.5 km/h) para estimar tiempo a pie
WALKING_SPEED_MPS = 1.25

# Franjas horarias soportadas por el modelo
TIME_SLOTS = ("madrugada", "manana", "tarde", "noche")
