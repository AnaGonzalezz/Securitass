"""Entrenamiento y evaluación del modelo de riesgo vs. línea base simple."""

import json
from typing import Dict, Tuple

import geopandas as gpd
import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_absolute_error, root_mean_squared_error

from src.config import ARTIFACTS_DIR, DATA_PROCESSED_DIR

# Factores relativos por franja horaria (modulación horaria documentada)
TIME_SLOT_FACTORS: Dict[str, float] = {
    "madrugada": 0.75,
    "manana": 0.90,
    "tarde": 1.10,
    "noche": 1.35,
}


def _build_calendar_features(df: pd.DataFrame) -> pd.DataFrame:
    """Construye variables de calendario sin fuga de datos futuros."""
    dates = pd.to_datetime(df["fecha"])
    month = dates.dt.month
    dow = dates.dt.dayofweek
    return pd.DataFrame(
        {
            "year": dates.dt.year,
            "month": month,
            "day_of_week": dow,
            "day_of_month": dates.dt.day,
            "is_weekend": (dow >= 5).astype(int),
            "sin_month": np.sin(2 * np.pi * month / 12.0),
            "cos_month": np.cos(2 * np.pi * month / 12.0),
            "sin_dow": np.sin(2 * np.pi * dow / 7.0),
            "cos_dow": np.cos(2 * np.pi * dow / 7.0),
        }
    )


def evaluate_temporal_model() -> Dict[str, object]:
    """Evalúa Random Forest vs. promedio histórico en el holdout de 6 meses."""
    train_df = pd.read_csv(DATA_PROCESSED_DIR / "hurto_personas_train.csv")
    holdout_df = pd.read_csv(DATA_PROCESSED_DIR / "hurto_personas_holdout_6m.csv")

    train_df["fecha"] = pd.to_datetime(train_df["fecha"])
    holdout_df["fecha"] = pd.to_datetime(holdout_df["fecha"])

    # Usar ventana reciente (desde 2018) coherente con la capa espacial SDSCJ
    train_recent = train_df[train_df["fecha"] >= "2018-01-01"].copy()

    # Línea base 1: promedio fijo de los últimos 12 meses de entrenamiento
    last_12m_cutoff = train_recent["fecha"].max() - pd.DateOffset(months=12)
    baseline_const = float(
        train_recent.loc[train_recent["fecha"] >= last_12m_cutoff, "cantidad"].mean()
    )
    y_true = holdout_df["cantidad"].to_numpy()
    y_pred_const = np.full_like(y_true, fill_value=baseline_const, dtype=float)

    mae_const = float(mean_absolute_error(y_true, y_pred_const))
    rmse_const = float(root_mean_squared_error(y_true, y_pred_const))

    # Modelo Random Forest
    X_train = _build_calendar_features(train_recent)
    y_train = train_recent["cantidad"].to_numpy()
    X_holdout = _build_calendar_features(holdout_df)

    rf = RandomForestRegressor(
        n_estimators=200,
        max_depth=10,
        min_samples_leaf=5,
        random_state=42,
        n_jobs=-1,
    )
    rf.fit(X_train, y_train)
    y_pred_rf = rf.predict(X_holdout)

    mae_rf = float(mean_absolute_error(y_true, y_pred_rf))
    rmse_rf = float(root_mean_squared_error(y_true, y_pred_rf))

    rf_beats = mae_rf < mae_const
    joblib.dump(rf, ARTIFACTS_DIR / "rf_temporal.joblib")

    metrics = {
        "train_rows": int(len(train_recent)),
        "holdout_rows": int(len(holdout_df)),
        "holdout_mean_daily": float(np.mean(y_true)),
        "baseline_12m_const_pred": baseline_const,
        "baseline_mae": mae_const,
        "baseline_rmse": rmse_const,
        "rf_mae": mae_rf,
        "rf_rmse": rmse_rf,
        "rf_beats_baseline": rf_beats,
    }
    print("=== 1. Evaluación Temporal (Holdout 6 meses Bogotá) ===")
    print(f"  Media real en holdout      : {metrics['holdout_mean_daily']:.2f} hurtos/día")
    print(f"  Línea base (media 12m) MAE : {mae_const:.2f} | RMSE: {rmse_const:.2f}")
    print(f"  Random Forest MAE          : {mae_rf:.2f} | RMSE: {rmse_rf:.2f}")
    print(f"  ¿RF supera línea base?     : {rf_beats}")
    return metrics


def evaluate_and_build_sector_risk() -> Tuple[Dict[str, object], Dict[str, dict]]:
    """Evalúa predicción por sector catastral (2025) y genera índice de exposición."""
    gdf = gpd.read_file(DATA_PROCESSED_DIR / "sectores_piloto.geojson")

    # Entrenar con 2018..2024 para predecir 2025 (sin tocar 2026)
    hist_hurto_cols = [f"CMH{y}CONT" for y in range(18, 25)]
    hist_rina_cols = [f"CMR{y}CONT" for y in range(18, 25)]

    X_sec = pd.DataFrame(
        {
            "area_km2": gdf["area_km2"].astype(float),
            "is_chapinero": (gdf["localidad"] == "Chapinero").astype(int),
            "hurto_mean_18_24": gdf[hist_hurto_cols].mean(axis=1),
            "hurto_last_24": gdf["CMH24CONT"].astype(float),
            "hurto_trend_23_24": (
                gdf["CMH24CONT"].astype(float) - gdf["CMH23CONT"].astype(float)
            ),
            "rina_mean_18_24": gdf[hist_rina_cols].mean(axis=1),
        }
    )
    y_2025 = gdf["CMH25CONT"].astype(float).to_numpy()

    # Línea base simple por sector: promedio histórico fijo 2018-2024
    y_base_2025 = X_sec["hurto_mean_18_24"].to_numpy()
    mae_base_sec = float(mean_absolute_error(y_2025, y_base_2025))

    # Random Forest con validación cruzada leave-one-out / K-fold o split espacial
    # Usamos KFold(5) sobre los 88 sectores para no evaluar sobre el mismo train
    from sklearn.model_selection import KFold

    kf = KFold(n_splits=5, shuffle=True, random_state=42)
    y_rf_oof = np.zeros_like(y_2025)
    for tr_idx, va_idx in kf.split(X_sec):
        model = RandomForestRegressor(
            n_estimators=200, max_depth=6, min_samples_leaf=3, random_state=42
        )
        model.fit(X_sec.iloc[tr_idx], y_2025[tr_idx])
        y_rf_oof[va_idx] = model.predict(X_sec.iloc[va_idx])

    mae_rf_sec = float(mean_absolute_error(y_2025, y_rf_oof))
    rf_sec_beats = mae_rf_sec < mae_base_sec

    # Entrenar modelo final sobre 2018-2025 (sin usar 2026) o usar tasa histórica si RF no aporta
    if rf_sec_beats:
        final_rf = RandomForestRegressor(
            n_estimators=200, max_depth=6, min_samples_leaf=3, random_state=42
        )
        final_rf.fit(X_sec, y_2025)
        expected_incidents = final_rf.predict(X_sec)
        joblib.dump(final_rf, ARTIFACTS_DIR / "rf_sector.joblib")
        source_used = "random_forest"
    else:
        expected_incidents = gdf[[f"CMH{y}CONT" for y in range(18, 26)]].mean(axis=1).to_numpy()
        source_used = "historical_mean_fallback"

    # Densidad por km² (evitar división por cero) y normalización robusta [0, 1]
    density = expected_incidents / np.maximum(gdf["area_km2"].to_numpy(), 0.01)
    p95 = float(np.percentile(density, 95)) or 1.0
    risk_norm = np.clip(density / p95, 0.0, 1.0)

    sector_risk: Dict[str, dict] = {}
    for idx, row in gdf.iterrows():
        code = str(row["CMIUSCAT"])
        sector_risk[code] = {
            "nombre": str(row["CMNOMSCAT"]),
            "localidad": str(row["localidad"]),
            "area_km2": round(float(row["area_km2"]), 4),
            "expected_annual_incidents": round(float(expected_incidents[idx]), 2),
            "density_per_km2": round(float(density[idx]), 2),
            "risk_score": round(float(risk_norm[idx]), 4),
        }

    sec_metrics = {
        "n_sectors": int(len(gdf)),
        "baseline_sector_mae_2025": mae_base_sec,
        "rf_sector_oof_mae_2025": mae_rf_sec,
        "rf_beats_baseline": rf_sec_beats,
        "risk_source_selected": source_used,
        "time_slot_factors": TIME_SLOT_FACTORS,
    }
    print("\n=== 2. Evaluación Espacial por Sector Catastral (Año 2025) ===")
    print(f"  Sectores piloto            : {len(gdf)}")
    print(f"  Línea base (media 18-24)   : MAE = {mae_base_sec:.2f} incidentes/sector")
    print(f"  Random Forest (OOF 5-fold) : MAE = {mae_rf_sec:.2f} incidentes/sector")
    print(f"  ¿RF supera línea base?     : {rf_sec_beats} -> Fuente: {source_used}")
    return sec_metrics, sector_risk


def main() -> None:
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)
    temporal_metrics = evaluate_temporal_model()
    sector_metrics, sector_risk = evaluate_and_build_sector_risk()

    eval_report = {
        "temporal_evaluation": temporal_metrics,
        "sector_evaluation": sector_metrics,
    }
    (ARTIFACTS_DIR / "model_evaluation.json").write_text(
        json.dumps(eval_report, indent=2, ensure_ascii=False), encoding="utf-8"
    )
    (ARTIFACTS_DIR / "sector_risk.json").write_text(
        json.dumps(sector_risk, indent=2, ensure_ascii=False), encoding="utf-8"
    )
    print(f"\nArtefactos guardados en {ARTIFACTS_DIR}")


if __name__ == "__main__":
    main()
