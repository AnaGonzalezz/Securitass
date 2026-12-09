"""Experimento reproducible de 100 trayectos aleatorios (Dijkstra vs A*)."""

import json
import random
from typing import List, Tuple

from src.config import ARTIFACTS_DIR
from src.routing import compute_routes, haversine_meters, load_pilot_graph


def sample_od_pairs(
    G, n_pairs: int = 100, min_dist_m: float = 500.0, seed: int = 42
) -> List[Tuple[int, int]]:
    """Muestrea pares origen-destino aleatorios separados al menos min_dist_m."""
    rng = random.Random(seed)
    nodes = list(G.nodes)
    pairs: List[Tuple[int, int]] = []
    while len(pairs) < n_pairs:
        u, v = rng.sample(nodes, 2)
        if haversine_meters(G, u, v) >= min_dist_m:
            pairs.append((u, v))
    return pairs


def evaluate_alpha_sweep(alphas=(0.5, 1.0, 2.0, 3.0, 5.0), n_pairs: int = 100) -> None:
    """Evalúa el compromiso distancia vs exposición en 100 trayectos para varios alpha."""
    G = load_pilot_graph()
    pairs = sample_od_pairs(G, n_pairs=n_pairs)

    results = []
    print(f"=== Evaluación en {n_pairs} trayectos aleatorios (franja: noche) ===")
    for alpha in alphas:
        dist_pcts = []
        risk_pcts = []
        for u, v in pairs:
            res = compute_routes(
                G,
                origin_lat=G.nodes[u]["y"],
                origin_lon=G.nodes[u]["x"],
                dest_lat=G.nodes[v]["y"],
                dest_lon=G.nodes[v]["x"],
                time_slot="noche",
                alpha=alpha,
            )
            dist_pcts.append(res["comparison"]["extra_distance_percent"])
            risk_pcts.append(res["comparison"]["risk_reduction_percent"])

        avg_dist_pct = sum(dist_pcts) / len(dist_pcts)
        avg_risk_pct = sum(risk_pcts) / len(risk_pcts)
        meets_goal = (avg_risk_pct >= 20.0) and (avg_dist_pct <= 10.0)
        row = {
            "alpha": alpha,
            "avg_extra_distance_percent": round(avg_dist_pct, 2),
            "avg_risk_reduction_percent": round(avg_risk_pct, 2),
            "meets_20_10_goal": meets_goal,
        }
        results.append(row)
        print(
            f"  alpha={alpha:<4} | +Distancia: {avg_dist_pct:5.2f}% "
            f"| -Exposición: {avg_risk_pct:5.2f}% | ¿Cumple >=20% / <=10%? {meets_goal}"
        )

    out_path = ARTIFACTS_DIR / "routing_evaluation_100.json"
    out_path.write_text(json.dumps(results, indent=2), encoding="utf-8")
    print(f"\nResultados guardados en {out_path}")


if __name__ == "__main__":
    evaluate_alpha_sweep()
