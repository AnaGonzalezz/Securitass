"""Descarga la red peatonal de OSMnx y asigna riesgo por sector catastral."""

import json
from typing import Any

import geopandas as gpd
import networkx as nx
import osmnx as ox
from shapely.geometry import Point

from src.config import ARTIFACTS_DIR, DATA_PROCESSED_DIR, PILOT_PLACES

# Penalización suave para evitar callejones oscuros / pasajes de servicio
HIGHWAY_PENALTY = {
    "primary": 1.0,
    "primary_link": 1.0,
    "secondary": 1.0,
    "secondary_link": 1.0,
    "tertiary": 1.0,
    "tertiary_link": 1.0,
    "residential": 1.02,
    "living_street": 1.02,
    "pedestrian": 1.0,
    "footway": 1.08,
    "path": 1.20,
    "service": 1.25,
    "steps": 1.20,
    "track": 1.30,
}


def _highway_factor(highway_val: Any) -> float:
    """Devuelve factor de preferencia vial para el atributo OSM highway."""
    if isinstance(highway_val, list):
        factors = [HIGHWAY_PENALTY.get(str(h), 1.10) for h in highway_val]
        return min(factors) if factors else 1.10
    return HIGHWAY_PENALTY.get(str(highway_val), 1.10)


def build_pilot_graph() -> nx.MultiDiGraph:
    """Descarga el grafo peatonal de las localidades piloto y lo enriquece con riesgo."""
    print(f"Descargando red peatonal OSMnx para: {PILOT_PLACES} ...")
    G = ox.graph_from_place(PILOT_PLACES, network_type="walk", simplify=True)

    # Conservar el componente fuertemente conectado más grande para evitar nodos aislados
    G = ox.utils_graph.get_largest_component(G, strongly=True)
    print(
        f"Grafo descargado: {G.number_of_nodes()} nodos, {G.number_of_edges()} aristas"
    )

    # Cargar polígonos piloto y diccionario de riesgo
    sectors_gdf = gpd.read_file(DATA_PROCESSED_DIR / "sectores_piloto.geojson")[
        ["CMIUSCAT", "CMNOMSCAT", "localidad", "geometry"]
    ]
    sector_risk = json.loads(
        (ARTIFACTS_DIR / "sector_risk.json").read_text(encoding="utf-8")
    )

    # Calcular punto medio de cada arista para cruce espacial rápido contra sectores
    edge_records = []
    for u, v, k, data in G.edges(keys=True, data=True):
        if "geometry" in data:
            mid = data["geometry"].interpolate(0.5, normalized=True)
        else:
            x1, y1 = G.nodes[u]["x"], G.nodes[u]["y"]
            x2, y2 = G.nodes[v]["x"], G.nodes[v]["y"]
            mid = Point((x1 + x2) / 2.0, (y1 + y2) / 2.0)
        edge_records.append({"u": u, "v": v, "k": k, "geometry": mid})

    edges_gdf = gpd.GeoDataFrame(edge_records, crs="EPSG:4326")
    joined = gpd.sjoin(edges_gdf, sectors_gdf, how="left", predicate="within")
    joined = joined.drop_duplicates(subset=["u", "v", "k"])

    # Índice rápido por (u, v, k)
    risk_lookup = {}
    default_risk = float(
        sum(s["risk_score"] for s in sector_risk.values()) / max(len(sector_risk), 1)
    )
    for row in joined.itertuples():
        code = getattr(row, "CMIUSCAT", None)
        if isinstance(code, str) and code in sector_risk:
            r_score = float(sector_risk[code]["risk_score"])
            sec_name = sector_risk[code]["nombre"]
        else:
            r_score = default_risk
            sec_name = "BORDE_PILOTO"
        risk_lookup[(row.u, row.v, row.k)] = (r_score, sec_name)

    for u, v, k, data in G.edges(keys=True, data=True):
        r_score, sec_name = risk_lookup.get((u, v, k), (default_risk, "BORDE_PILOTO"))
        data["risk_score"] = r_score
        data["sector_name"] = sec_name
        data["alley_factor"] = _highway_factor(data.get("highway"))

    out_path = DATA_PROCESSED_DIR / "pilot_walk_graph.graphml"
    ox.save_graphml(G, out_path)
    print(f"Grafo enriquecido guardado en {out_path}")
    return G


if __name__ == "__main__":
    build_pilot_graph()
