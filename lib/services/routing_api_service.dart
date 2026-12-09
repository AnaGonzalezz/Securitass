import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/route_models.dart';

class RoutingApiService {
  static const String _prefKeyBaseUrl = 'echele_ojo_api_base_url';

  static String get defaultBaseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKeyBaseUrl) ?? defaultBaseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    await prefs.setString(_prefKeyBaseUrl, cleaned);
  }

  static Future<Map<String, dynamic>> checkHealth() async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl/health');
    final resp = await http.get(uri).timeout(const Duration(seconds: 6));
    if (resp.statusCode != 200) {
      throw Exception('Error ${resp.statusCode} al conectar con $baseUrl');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static Future<RouteResponse> fetchRoutes({
    required LatLng origin,
    required LatLng destination,
    required String timeSlot,
    required double alpha,
  }) async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl/ruta');
    final body = jsonEncode({
      'origin': {'lat': origin.latitude, 'lon': origin.longitude},
      'destination': {'lat': destination.latitude, 'lon': destination.longitude},
      'time_slot': timeSlot,
      'alpha': alpha,
    });

    final resp = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode != 200) {
      String detail = 'Error ${resp.statusCode}';
      try {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        detail = decoded['detail']?.toString() ?? detail;
      } catch (_) {}
      throw Exception(detail);
    }

    return RouteResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  static Future<List<PilotSectorPolygon>> fetchSectors() async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl/sectores');
    final resp = await http.get(uri).timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      return [];
    }
    final decoded = jsonDecode(resp.body) as List<dynamic>;
    return decoded
        .map((e) => PilotSectorPolygon.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
