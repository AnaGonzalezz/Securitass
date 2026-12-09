"""Descarga e inspección inicial de los datasets oficiales para Echele Ojo."""

from pathlib import Path
from typing import Any, Dict, List

import geopandas as gpd
import pandas as pd
import requests

from src.config import DATA_RAW_DIR

SCJ_MAPSERVER_URL = (
    "https://oaiee.scj.gov.co/agc/rest/services/Tematicos_Pub/CifrasSCJ/MapServer"
)
SOCRATA_HURTO_PERSONAS_URL = "https://www.datos.gov.co/resource/4rxi-8m8d.json"

# Capas clave del MapServer de la Secretaría Distrital de Seguridad (SDSCJ)
SCJ_TARGET_LAYERS = {
    0: "delitos_alto_impacto_localidad",
    3: "incidentes_reportados_upz",
    7: "incidentes_reportados_sector_catastral",
}


def inspect_scj_mapserver() -> List[Dict[str, Any]]:
    """Consulta las capas disponibles en el MapServer de la SDSCJ."""
    print("\n=== 1. Capas disponibles en SDSCJ MapServer ===")
    resp = requests.get(f"{SCJ_MAPSERVER_URL}?f=json", timeout=30)
    resp.raise_for_status()
    data = resp.json()
    layers = data.get("layers", [])
    for layer in layers:
        print(f"  - Layer {layer.get('id')}: {layer.get('name')}")
    return layers


def download_arcgis_layer_geojson(
    layer_id: int, name: str, raw_dir: Path
) -> Path:
    """Descarga una capa completa del MapServer de la SDSCJ en formato GeoJSON."""
    print(f"\n=== Descargando Layer {layer_id} ({name}) ===")
    query_url = f"{SCJ_MAPSERVER_URL}/{layer_id}/query"

    # Consultar metadatos de la capa para saber maxRecordCount
    meta_resp = requests.get(f"{SCJ_MAPSERVER_URL}/{layer_id}?f=json", timeout=30)
    meta_resp.raise_for_status()
    meta = meta_resp.json()
    batch_size = min(int(meta.get("maxRecordCount", 1000) or 1000), 1000)

    all_features: List[Dict[str, Any]] = []
    offset = 0
    while True:
        params = {
            "where": "1=1",
            "outFields": "*",
            "outSR": "4326",
            "f": "geojson",
            "resultOffset": offset,
            "resultRecordCount": batch_size,
        }
        resp = requests.get(query_url, params=params, timeout=60)
        resp.raise_for_status()
        payload = resp.json()
        features = payload.get("features", [])
        if not features:
            break
        all_features.extend(features)
        print(f"  Descargados {len(all_features)} polígonos...")
        if len(features) < batch_size and not payload.get("exceededTransferLimit"):
            break
        offset += len(features)

    out_path = raw_dir / f"{name}.geojson"
    geojson_obj = {"type": "FeatureCollection", "features": all_features}
    import json

    out_path.write_text(json.dumps(geojson_obj, ensure_ascii=False), encoding="utf-8")

    gdf = gpd.read_file(out_path)
    print(f"  Guardado: {out_path.name} | Polígonos: {len(gdf)} | CRS: {gdf.crs}")
    print(f"  Columnas ({len(gdf.columns)}): {list(gdf.columns)[:15]}...")
    return out_path


def download_hurto_personas_bogota(raw_dir: Path) -> Path:
    """Descarga registros de Hurto a Personas en Bogotá D.C. desde datos.gov.co."""
    print("\n=== 3. Descargando Hurto a Personas (datos.gov.co / 4rxi-8m8d) ===")
    sample_resp = requests.get(
        SOCRATA_HURTO_PERSONAS_URL, params={"$limit": 3}, timeout=30
    )
    sample_resp.raise_for_status()
    sample = sample_resp.json()
    if not sample:
        raise RuntimeError("No se obtuvieron filas de muestra de 4rxi-8m8d.")

    cols = list(sample[0].keys())
    print(f"  Columnas Socrata: {cols}")

    # Detectar columna de municipio o código DANE (Bogotá = 11001)
    where_clause = None
    if "cod_muni" in cols:
        where_clause = "cod_muni='11001'"
    elif "municipio" in cols:
        where_clause = "upper(municipio) like '%BOGOT%'"
    elif "departamento" in cols:
        where_clause = "upper(departamento) like '%BOGOT%'"
    print(f"  Filtro SoQL usado: {where_clause}")

    all_rows: List[Dict[str, Any]] = []
    limit = 50000
    offset = 0
    while True:
        params: Dict[str, Any] = {"$limit": limit, "$offset": offset}
        if where_clause:
            params["$where"] = where_clause
        resp = requests.get(SOCRATA_HURTO_PERSONAS_URL, params=params, timeout=60)
        resp.raise_for_status()
        batch = resp.json()
        if not batch:
            break
        all_rows.extend(batch)
        print(f"  Descargadas {len(all_rows)} filas...")
        if len(batch) < limit:
            break
        offset += limit

    df = pd.DataFrame(all_rows)
    out_csv = raw_dir / "hurto_personas_bogota.csv"
    df.to_csv(out_csv, index=False)
    print(f"  Guardado: {out_csv} | Total filas Bogotá: {len(df)}")
    for date_col in ("fecha_hecho", "fecha"):
        if date_col in df.columns:
            print(
                f"  Rango {date_col}: {df[date_col].min()} -> {df[date_col].max()}"
            )
    return out_csv


def main() -> None:
    DATA_RAW_DIR.mkdir(parents=True, exist_ok=True)
    inspect_scj_mapserver()

    for layer_id, name in SCJ_TARGET_LAYERS.items():
        download_arcgis_layer_geojson(layer_id, name, DATA_RAW_DIR)

    download_hurto_personas_bogota(DATA_RAW_DIR)


if __name__ == "__main__":
    main()
