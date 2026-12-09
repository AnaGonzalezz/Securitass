"""Punto de entrada FastAPI para el servicio de enrutamiento Echele Ojo."""

import json
from contextlib import asynccontextmanager

import geopandas as gpd
import networkx as nx
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from app.schemas import RouteRequest, RouteResponse
from src.config import ARTIFACTS_DIR, DATA_PROCESSED_DIR
from src.routing import compute_routes, load_pilot_graph


def _load_sector_polygons() -> list:
    """Carga polígonos simplificados de los sectores piloto con su risk_score."""
    gdf = gpd.read_file(DATA_PROCESSED_DIR / "sectores_piloto.geojson")
    risk_map = json.loads(
        (ARTIFACTS_DIR / "sector_risk.json").read_text(encoding="utf-8")
    )
    sectors = []
    for _, row in gdf.iterrows():
        code = str(row["CMIUSCAT"])
        info = risk_map.get(code, {})
        geom = row.geometry.simplify(0.00015, preserve_topology=True)
        polys = [geom] if geom.geom_type == "Polygon" else list(geom.geoms)
        for poly in polys:
            coords = [
                {"lat": round(float(y), 5), "lon": round(float(x), 5)}
                for x, y in poly.exterior.coords
            ]
            sectors.append(
                {
                    "codigo": code,
                    "nombre": info.get("nombre", str(row["CMNOMSCAT"])),
                    "risk_score": float(info.get("risk_score", 0.5)),
                    "coordinates": coords,
                }
            )
    return sectors


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Carga el grafo peatonal y sectores en memoria al iniciar el servidor."""
    app.state.graph = load_pilot_graph()
    app.state.sectors = _load_sector_polygons()
    yield
    app.state.graph = None
    app.state.sectors = []


app = FastAPI(
    title="Echele Ojo API",
    description=(
        "Servicio de cálculo de rutas peatonales en Teusaquillo y Chapinero "
        "ponderando distancia y exposición histórica a denuncias de hurto."
    ),
    version="0.2.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health() -> dict:
    """Verifica que el servicio y el grafo estén activos."""
    graph = getattr(app.state, "graph", None)
    return {
        "status": "ok",
        "service": "echele-ojo-backend",
        "graph_loaded": graph is not None,
        "nodes": graph.number_of_nodes() if graph is not None else 0,
        "edges": graph.number_of_edges() if graph is not None else 0,
    }


@app.get("/sectores")
def get_sectors() -> list:
    """Devuelve los sectores catastrales piloto con su índice de exposición."""
    return getattr(app.state, "sectors", [])


@app.post("/ruta", response_model=RouteResponse)
def calculate_route(payload: RouteRequest) -> RouteResponse:
    """Calcula la ruta más corta (Dijkstra) y la ruta Echele Ojo (A*)."""
    graph = getattr(app.state, "graph", None)
    if graph is None:
        raise HTTPException(status_code=503, detail="Grafo peatonal no cargado.")

    try:
        result = compute_routes(
            graph,
            origin_lat=payload.origin.lat,
            origin_lon=payload.origin.lon,
            dest_lat=payload.destination.lat,
            dest_lon=payload.destination.lon,
            time_slot=payload.time_slot,
            alpha=payload.alpha,
        )
    except nx.NetworkXNoPath as exc:
        raise HTTPException(
            status_code=422,
            detail="No se encontró una ruta peatonal entre los puntos indicados.",
        ) from exc

    return RouteResponse(**result)
