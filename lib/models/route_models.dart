import 'package:latlong2/latlong.dart';

class PilotSectorPolygon {
  final String codigo;
  final String nombre;
  final double riskScore;
  final List<LatLng> coordinates;

  const PilotSectorPolygon({
    required this.codigo,
    required this.nombre,
    required this.riskScore,
    required this.coordinates,
  });

  factory PilotSectorPolygon.fromJson(Map<String, dynamic> json) {
    final raw = (json['coordinates'] as List<dynamic>? ?? []);
    return PilotSectorPolygon(
      codigo: json['codigo'].toString(),
      nombre: json['nombre'].toString(),
      riskScore: (json['risk_score'] as num).toDouble(),
      coordinates: raw
          .map((c) => LatLng(
                (c['lat'] as num).toDouble(),
                (c['lon'] as num).toDouble(),
              ))
          .toList(),
    );
  }
}

class RouteOption {
  final List<LatLng> geometry;
  final List<double> segmentRisks;
  final List<String> segmentSectors;
  final double distanceMeters;
  final double estimatedMinutes;
  final double accumulatedRisk;

  const RouteOption({
    required this.geometry,
    required this.segmentRisks,
    required this.segmentSectors,
    required this.distanceMeters,
    required this.estimatedMinutes,
    required this.accumulatedRisk,
  });

  factory RouteOption.fromJson(Map<String, dynamic> json) {
    final rawCoords = (json['geometry'] as List<dynamic>? ?? []);
    final coords = rawCoords
        .map((c) => LatLng(
              (c['lat'] as num).toDouble(),
              (c['lon'] as num).toDouble(),
            ))
        .toList();

    final risks = (json['segment_risks'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toDouble())
        .toList();

    final sectors = (json['segment_sectors'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();

    return RouteOption(
      geometry: coords,
      segmentRisks: risks,
      segmentSectors: sectors,
      distanceMeters: (json['distance_meters'] as num).toDouble(),
      estimatedMinutes: (json['estimated_minutes'] as num).toDouble(),
      accumulatedRisk: (json['accumulated_risk'] as num).toDouble(),
    );
  }
}

class RouteComparison {
  final double extraDistanceMeters;
  final double extraDistancePercent;
  final double extraMinutes;
  final double riskReductionPercent;

  const RouteComparison({
    required this.extraDistanceMeters,
    required this.extraDistancePercent,
    required this.extraMinutes,
    required this.riskReductionPercent,
  });

  factory RouteComparison.fromJson(Map<String, dynamic> json) {
    return RouteComparison(
      extraDistanceMeters: (json['extra_distance_meters'] as num).toDouble(),
      extraDistancePercent: (json['extra_distance_percent'] as num).toDouble(),
      extraMinutes: (json['extra_minutes'] as num).toDouble(),
      riskReductionPercent: (json['risk_reduction_percent'] as num).toDouble(),
    );
  }
}

class RouteResponse {
  final RouteOption shortestRoute;
  final RouteOption echeleOjoRoute;
  final RouteComparison comparison;
  final String disclaimer;

  const RouteResponse({
    required this.shortestRoute,
    required this.echeleOjoRoute,
    required this.comparison,
    required this.disclaimer,
  });

  factory RouteResponse.fromJson(Map<String, dynamic> json) {
    return RouteResponse(
      shortestRoute:
          RouteOption.fromJson(json['shortest_route'] as Map<String, dynamic>),
      echeleOjoRoute: RouteOption.fromJson(
          json['echele_ojo_route'] as Map<String, dynamic>),
      comparison: RouteComparison.fromJson(
          json['comparison'] as Map<String, dynamic>),
      disclaimer: json['disclaimer']?.toString() ??
          'Estimación basada en exposición a denuncias históricas por sector.',
    );
  }
}
