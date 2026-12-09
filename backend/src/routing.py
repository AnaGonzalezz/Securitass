"""Motor de enrutamiento peatonal: Dijkstra (línea base) y A* ponderado."""

import math
from pathlib import Path
from typing import Any, Dict, List, Tuple

import networkx as nx
import osmnx as ox

from src.config import DATA_PROCESSED_DIR, WALKING_SPEED_MPS
from src.train_model import TIME_SLOT_FACTORS

EARTH_RADIUS_M = 6371000.0


def load_pilot_graph(graph_path: Path = DATA_PROCESSED_DIR / "pilot_walk_graph.graphml") -> nx.MultiDiGraph:
    """Carga el grafo peatonal desde GraphML y convierte atributos numéricos."""
    G = ox.load_graphml(graph_path)
    for _, _, _, data in G.edges(keys=True, data=True):
        data["length"] = float(data.get("length", 1.0))
        data["risk_score"] = float(data.get("risk_score", 0.5))
        data["alley_factor"] = float(data.get("alley_factor", 1.0))
    return G


def haversine_meters(G: nx.MultiDiGraph, u: int, v: int) -> float:
    """Heurística admisible para A*: distancia geodésica en metros."""
    lat1 = math.radians(G.nodes[u]["y"])
    lon1 = math.radians(G.nodes[u]["x"])
    lat2 = math.radians(G.nodes[v]["y"])
    lon2 = math.radians(G.nodes[v]["x"])
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    a = (
        math.sin(dlat / 2.0) ** 2
        + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2.0) ** 2
    )
    return 2.0 * EARTH_RADIUS_M * math.asin(min(1.0, math.sqrt(a)))


def _best_edge_data(G: nx.MultiDiGraph, u: int, v: int, weight_fn) -> Dict[str, Any]:
    """Selecciona la arista paralela de menor costo entre u y v."""
    edges_dict = G.get_edge_data(u, v)
    best_data = None
    best_cost = float("inf")
    for _, data in edges_dict.items():
        c = weight_fn(data)
        if c < best_cost:
            best_cost = c
            best_data = data
    return best_data


def _summarize_path(
    G: nx.MultiDiGraph,
    path: List[int],
    time_factor: float,
    weight_fn,
) -> Dict[str, Any]:
    """Calcula geometría, riesgo por tramo, distancia, tiempo y exposición acumulada."""
    coords: List[Dict[str, float]] = []
    segment_risks: List[float] = []
    segment_sectors: List[str] = []
    total_length = 0.0
    total_risk = 0.0

    for i, node in enumerate(path):
        coords.append(
            {
                "lat": float(G.nodes[node]["y"]),
                "lon": float(G.nodes[node]["x"]),
            }
        )
        if i + 1 < len(path):
            edge = _best_edge_data(G, path[i], path[i + 1], weight_fn)
            length = float(edge["length"])
            risk = float(edge["risk_score"])
            sector = str(edge.get("sector_name", "SECTOR"))
            total_length += length
            total_risk += length * risk * time_factor
            segment_risks.append(round(risk, 3))
            segment_sectors.append(sector)

    return {
        "geometry": coords,
        "segment_risks": segment_risks,
        "segment_sectors": segment_sectors,
        "distance_meters": round(total_length, 1),
        "estimated_minutes": round((total_length / WALKING_SPEED_MPS) / 60.0, 1),
        "accumulated_risk": round(total_risk, 2),
    }


def compute_routes(
    G: nx.MultiDiGraph,
    origin_lat: float,
    origin_lon: float,
    dest_lat: float,
    dest_lon: float,
    time_slot: str = "noche",
    alpha: float = 1.5,
) -> Dict[str, Any]:
    """Calcula ruta base (Dijkstra) y ruta Echele Ojo (A*) entre dos coordenadas."""
    time_factor = TIME_SLOT_FACTORS.get(time_slot, 1.0)
    orig_node = ox.distance.nearest_nodes(G, X=origin_lon, Y=origin_lat)
    dest_node = ox.distance.nearest_nodes(G, X=dest_lon, Y=dest_lat)

    # 1. Línea base: Dijkstra optimizado solo por longitud en metros
    base_weight_fn = lambda d: float(d["length"])
    shortest_path = nx.shortest_path(G, orig_node, dest_node, weight="length")
    shortest_summary = _summarize_path(G, shortest_path, time_factor, base_weight_fn)

    # 2. Echele Ojo: A* con Costo = longitud * factor_via + alpha * longitud * riesgo * factor_horario
    # Al ser costo >= length, la distancia haversine es 100% admisible.
    def safe_edge_cost(u: int, v: int, edge_dict: Dict[int, Dict[str, Any]]) -> float:
        best = float("inf")
        for data in edge_dict.values():
            length = float(data["length"])
            alley = float(data["alley_factor"])
            risk = float(data["risk_score"])
            cost = length * alley + alpha * length * risk * time_factor
            if cost < best:
                best = cost
        return best

    safe_weight_fn = lambda d: (
        float(d["length"]) * float(d["alley_factor"])
        + alpha * float(d["length"]) * float(d["risk_score"]) * time_factor
    )
    safe_path = nx.astar_path(
        G,
        orig_node,
        dest_node,
        heuristic=lambda u, v: haversine_meters(G, u, v),
        weight=safe_edge_cost,
    )
    safe_summary = _summarize_path(G, safe_path, time_factor, safe_weight_fn)

    base_dist = max(shortest_summary["distance_meters"], 1.0)
    base_risk = max(shortest_summary["accumulated_risk"], 1e-6)
    extra_dist = safe_summary["distance_meters"] - shortest_summary["distance_meters"]
    extra_dist_pct = (extra_dist / base_dist) * 100.0
    risk_reduction_pct = (
        (shortest_summary["accumulated_risk"] - safe_summary["accumulated_risk"])
        / base_risk
    ) * 100.0

    return {
        "shortest_route": shortest_summary,
        "echele_ojo_route": safe_summary,
        "comparison": {
            "extra_distance_meters": round(extra_dist, 1),
            "extra_distance_percent": round(extra_dist_pct, 2),
            "extra_minutes": round(
                safe_summary["estimated_minutes"]
                - shortest_summary["estimated_minutes"],
                1,
            ),
            "risk_reduction_percent": round(risk_reduction_pct, 2),
        },
    }
