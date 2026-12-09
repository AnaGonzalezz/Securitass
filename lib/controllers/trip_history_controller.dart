import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TripRecord {
  final String id;
  final String title;
  final double originLat;
  final double originLon;
  final double destLat;
  final double destLon;
  final String timeSlot;
  final double alpha;
  final double distanceMeters;
  final double estimatedMinutes;
  final double riskReductionPercent;
  final double avgSegmentRisk;
  final double maxSegmentRisk;
  final DateTime createdAt;

  const TripRecord({
    required this.id,
    required this.title,
    required this.originLat,
    required this.originLon,
    required this.destLat,
    required this.destLon,
    required this.timeSlot,
    required this.alpha,
    required this.distanceMeters,
    required this.estimatedMinutes,
    required this.riskReductionPercent,
    required this.avgSegmentRisk,
    required this.maxSegmentRisk,
    required this.createdAt,
  });

  /// Clasificación de seguridad histórica del recorrido
  String get safetyStatus {
    if (avgSegmentRisk < 0.50) return 'Segura';
    if (avgSegmentRisk < 0.72) return 'Moderada';
    return 'Más insegura';
  }

  bool get isSafe => avgSegmentRisk < 0.72;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'originLat': originLat,
        'originLon': originLon,
        'destLat': destLat,
        'destLon': destLon,
        'timeSlot': timeSlot,
        'alpha': alpha,
        'distanceMeters': distanceMeters,
        'estimatedMinutes': estimatedMinutes,
        'riskReductionPercent': riskReductionPercent,
        'avgSegmentRisk': avgSegmentRisk,
        'maxSegmentRisk': maxSegmentRisk,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TripRecord.fromJson(Map<String, dynamic> json) => TripRecord(
        id: json['id'].toString(),
        title: json['title'].toString(),
        originLat: (json['originLat'] as num).toDouble(),
        originLon: (json['originLon'] as num).toDouble(),
        destLat: (json['destLat'] as num).toDouble(),
        destLon: (json['destLon'] as num).toDouble(),
        timeSlot: json['timeSlot'].toString(),
        alpha: (json['alpha'] as num).toDouble(),
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
        estimatedMinutes: (json['estimatedMinutes'] as num).toDouble(),
        riskReductionPercent: (json['riskReductionPercent'] as num).toDouble(),
        avgSegmentRisk: (json['avgSegmentRisk'] as num).toDouble(),
        maxSegmentRisk: (json['maxSegmentRisk'] as num).toDouble(),
        createdAt: DateTime.parse(json['createdAt'].toString()),
      );
}

class TripHistoryController extends GetxController {
  static const String _storageKey = 'echele_ojo_trip_history_v1';

  final RxList<TripRecord> trips = <TripRecord>[].obs;

  @override
  void onInit() {
    super.onInit();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      // Datos iniciales de ejemplo para mostrar la experiencia desde el primer uso
      trips.assignAll([
        TripRecord(
          id: 'seed-1',
          title: 'UNAL → Est. Calle 45',
          originLat: 4.6381,
          originLon: -74.0840,
          destLat: 4.6326,
          destLon: -74.0676,
          timeSlot: 'noche',
          alpha: 5.0,
          distanceMeters: 1340,
          estimatedMinutes: 17.9,
          riskReductionPercent: 8.4,
          avgSegmentRisk: 0.62,
          maxSegmentRisk: 0.81,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        TripRecord(
          id: 'seed-2',
          title: 'Park Way → Lourdes',
          originLat: 4.6279,
          originLon: -74.0752,
          destLat: 4.6496,
          destLon: -74.0641,
          timeSlot: 'tarde',
          alpha: 8.0,
          distanceMeters: 2680,
          estimatedMinutes: 35.7,
          riskReductionPercent: 14.2,
          avgSegmentRisk: 0.48,
          maxSegmentRisk: 0.74,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        TripRecord(
          id: 'seed-3',
          title: 'Hippies → Est. Marly',
          originLat: 4.6472,
          originLon: -74.0628,
          destLat: 4.6382,
          destLon: -74.0666,
          timeSlot: 'madrugada',
          alpha: 1.0,
          distanceMeters: 1120,
          estimatedMinutes: 14.9,
          riskReductionPercent: 2.1,
          avgSegmentRisk: 0.79,
          maxSegmentRisk: 0.94,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ]);
      await _persist();
      return;
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    trips.assignAll(
      decoded
          .map((e) => TripRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> addTrip(TripRecord record) async {
    trips.insert(0, record);
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(trips.map((t) => t.toJson()).toList()),
    );
  }

  int get totalTrips => trips.length;

  double get totalKilometers =>
      trips.fold<double>(0.0, (sum, t) => sum + t.distanceMeters) / 1000.0;

  double get avgRiskReduction {
    if (trips.isEmpty) return 0.0;
    return trips.fold<double>(0.0, (sum, t) => sum + t.riskReductionPercent) /
        trips.length;
  }

  int get safeTripsCount => trips.where((t) => t.isSafe).length;
}
