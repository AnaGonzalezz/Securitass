"""Limpieza, filtro espacial (Teusaquillo/Chapinero) y partición temporal estricta."""

from typing import Sequence

import geopandas as gpd
import pandas as pd

from src.config import DATA_PROCESSED_DIR, DATA_RAW_DIR, HOLDOUT_MONTHS

DEFAULT_LOCALITIES = ("Teusaquillo", "Chapinero")


def prepare_spatial_sectors(
    localities: Sequence[str] = DEFAULT_LOCALITIES,
) -> gpd.GeoDataFrame:
    """Filtra sectores catastrales pertenecientes a las localidades piloto."""
    loc_path = DATA_RAW_DIR / "delitos_alto_impacto_localidad.geojson"
    sec_path = DATA_RAW_DIR / "incidentes_reportados_sector_catastral.geojson"

    g_loc = gpd.read_file(loc_path)
    g_sec = gpd.read_file(sec_path)

    target_loc = g_loc[g_loc["CMNOMLOCAL"].isin(localities)].copy()
    if target_loc.empty:
        raise ValueError(f"No se encontraron localidades para {localities}")

    # Usar centroide en proyección métrica (EPSG:3116 MAGNA-SIRGAS Bogotá) para evitar
    # asignar sectores limítrofes por simples bordes compartidos.
    sec_metric = g_sec.to_crs(epsg=3116)
    loc_metric = target_loc.to_crs(epsg=3116)[["CMNOMLOCAL", "geometry"]]

    sec_centroids = sec_metric.copy()
    sec_centroids["geometry"] = sec_metric.geometry.centroid

    joined = gpd.sjoin(
        sec_centroids, loc_metric, how="inner", predicate="within"
    ).drop(columns=["index_right"])

    # Restaurar geometría poligonal original en EPSG:4326 y calcular área en km²
    pilot_sectors = g_sec.loc[joined.index].copy()
    pilot_sectors["localidad"] = joined["CMNOMLOCAL"].values
    pilot_sectors["area_km2"] = sec_metric.loc[joined.index].geometry.area.values / 1e6

    # Conservar columnas de identificación y serie anual de hurtos (CMH18..CMH26)
    hurto_cols = [f"CMH{y}CONT" for y in range(18, 27) if f"CMH{y}CONT" in pilot_sectors.columns]
    rina_cols = [f"CMR{y}CONT" for y in range(18, 27) if f"CMR{y}CONT" in pilot_sectors.columns]
    keep_cols = [
        "CMIUSCAT",
        "CMNOMSCAT",
        "localidad",
        "area_km2",
        *hurto_cols,
        *rina_cols,
        "geometry",
    ]
    pilot_sectors = pilot_sectors[keep_cols].reset_index(drop=True)

    out_geojson = DATA_PROCESSED_DIR / "sectores_piloto.geojson"
    pilot_sectors.to_file(out_geojson, driver="GeoJSON")
    print(f"Sectores piloto guardados en {out_geojson}: {len(pilot_sectors)} sectores")
    for loc_name, count in pilot_sectors["localidad"].value_counts().items():
        print(f"  - {loc_name}: {count} sectores catastrales")
    return pilot_sectors


def prepare_temporal_split(holdout_months: int = HOLDOUT_MONTHS) -> None:
    """Agrega la serie diaria de Hurto a Personas y separa los últimos N meses."""
    csv_path = DATA_RAW_DIR / "hurto_personas_bogota.csv"
    df = pd.read_csv(csv_path)

    df["fecha"] = pd.to_datetime(df["fecha_hecho"]).dt.floor("D")
    df["cantidad"] = pd.to_numeric(df["cantidad"], errors="coerce").fillna(0).astype(int)

    daily = (
        df.groupby("fecha", as_index=False)["cantidad"]
        .sum()
        .sort_values("fecha")
        .reset_index(drop=True)
    )

    # Completar días sin registros con 0 para tener una serie temporal continua
    full_idx = pd.date_range(daily["fecha"].min(), daily["fecha"].max(), freq="D")
    daily = (
        daily.set_index("fecha")
        .reindex(full_idx, fill_value=0)
        .rename_axis("fecha")
        .reset_index()
    )

    max_date = daily["fecha"].max()
    cutoff_date = (max_date + pd.Timedelta(days=1)) - pd.DateOffset(months=holdout_months)

    train_df = daily[daily["fecha"] < cutoff_date].copy()
    holdout_df = daily[daily["fecha"] >= cutoff_date].copy()

    train_path = DATA_PROCESSED_DIR / "hurto_personas_train.csv"
    holdout_path = DATA_PROCESSED_DIR / "hurto_personas_holdout_6m.csv"
    train_df.to_csv(train_path, index=False)
    holdout_df.to_csv(holdout_path, index=False)

    print("\nPartición temporal estricta (Hurto a Personas Bogotá):")
    print(f"  Fecha corte (inicio holdout {holdout_months}m): {cutoff_date.date()}")
    print(
        f"  Train   : {len(train_df)} días "
        f"({train_df['fecha'].min().date()} -> {train_df['fecha'].max().date()})"
    )
    print(
        f"  Holdout : {len(holdout_df)} días "
        f"({holdout_df['fecha'].min().date()} -> {holdout_df['fecha'].max().date()})"
    )


def main() -> None:
    DATA_PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    prepare_spatial_sectors()
    prepare_temporal_split()


if __name__ == "__main__":
    main()
