import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../constants/colors.dart';
import '../../controllers/trip_history_controller.dart';
import '../../models/route_models.dart';
import '../../services/routing_api_service.dart';

class _DemoPreset {
  final String label;
  final LatLng origin;
  final LatLng destination;

  const _DemoPreset({
    required this.label,
    required this.origin,
    required this.destination,
  });
}

class EcheleOjoMapScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const EcheleOjoMapScreen({super.key, required this.scaffoldKey});

  @override
  State<EcheleOjoMapScreen> createState() => _EcheleOjoMapScreenState();
}

class _EcheleOjoMapScreenState extends State<EcheleOjoMapScreen> {
  final MapController _mapController = MapController();

  static const LatLng _pilotCenter = LatLng(4.6365, -74.0760);

  // Colores estilo Waze
  static const Color _wazePurple = Color(0xFF6C2BD9);
  static const Color _wazePurpleDark = Color(0xFF3F138C);
  static const Color _wazeCyan = Color(0xFF38BDF8);
  static const Color _wazeHudBg = Color(0xFF0B0F17);

  static const List<_DemoPreset> _presets = [
    _DemoPreset(
      label: 'UNAL → Calle 45',
      origin: LatLng(4.6381, -74.0840),
      destination: LatLng(4.6326, -74.0676),
    ),
    _DemoPreset(
      label: 'Park Way → Lourdes',
      origin: LatLng(4.6279, -74.0752),
      destination: LatLng(4.6496, -74.0641),
    ),
    _DemoPreset(
      label: 'Hippies → Marly',
      origin: LatLng(4.6472, -74.0628),
      destination: LatLng(4.6382, -74.0666),
    ),
  ];

  static const Map<String, String> _timeSlotLabels = {
    'manana': 'Mañana',
    'tarde': 'Tarde',
    'noche': 'Noche',
    'madrugada': 'Madrugada',
  };

  LatLng? _origin = _presets.first.origin;
  LatLng? _destination = _presets.first.destination;
  bool _pickingOriginNext = false;

  String _timeSlot = 'noche';
  double _alpha = 4.0;
  bool _loading = false;
  bool _showRiskZones = true;
  String? _errorMsg;
  RouteResponse? _routeResponse;
  List<PilotSectorPolygon> _sectors = [];

  // Estado de navegación estilo Waze
  bool _isNavigating = false;
  bool _is3dView = true;
  int _navStepIndex = 0;
  bool _isSimulatingWalk = false;
  Timer? _walkTimer;
  String? _lastAlertSector;

  @override
  void initState() {
    super.initState();
    _loadSectors();
    _calculateRoutes();
  }

  Future<void> _loadSectors() async {
    try {
      final list = await RoutingApiService.fetchSectors();
      if (!mounted) return;
      setState(() => _sectors = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _walkTimer?.cancel();
    super.dispose();
  }

  Future<void> _calculateRoutes() async {
    if (_origin == null || _destination == null) return;
    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    try {
      final res = await RoutingApiService.fetchRoutes(
        origin: _origin!,
        destination: _destination!,
        timeSlot: _timeSlot,
        alpha: _alpha,
      );
      if (!mounted) return;
      setState(() {
        _routeResponse = res;
        _loading = false;
      });
      if (!_isNavigating && res.echeleOjoRoute.geometry.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints([
          ...res.echeleOjoRoute.geometry,
          ...res.shortestRoute.geometry,
        ]);
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.fromLTRB(48, 190, 48, 280),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (_isNavigating) return;
    setState(() {
      if (_origin == null || _pickingOriginNext) {
        _origin = point;
        _pickingOriginNext = false;
      } else {
        _destination = point;
        _pickingOriginNext = true;
      }
    });
    if (_origin != null && _destination != null) {
      _calculateRoutes();
    }
  }

  void _applyPreset(_DemoPreset preset) {
    if (_isNavigating) return;
    setState(() {
      _origin = preset.origin;
      _destination = preset.destination;
      _pickingOriginNext = false;
    });
    _mapController.move(
      LatLng(
        (preset.origin.latitude + preset.destination.latitude) / 2,
        (preset.origin.longitude + preset.destination.longitude) / 2,
      ),
      14.5,
    );
    _calculateRoutes();
  }

  void _startNavigation() {
    final route = _routeResponse?.echeleOjoRoute;
    final comp = _routeResponse?.comparison;
    if (route == null || route.geometry.isEmpty) return;

    if (_origin != null && _destination != null && comp != null) {
      final risks = route.segmentRisks;
      final avgRisk = risks.isEmpty
          ? 0.5
          : risks.reduce((a, b) => a + b) / risks.length;
      final maxRisk =
          risks.isEmpty ? 0.5 : risks.reduce((a, b) => a > b ? a : b);
      final firstSec = route.segmentSectors.isNotEmpty
          ? route.segmentSectors.first
          : 'Origen';
      final lastSec = route.segmentSectors.isNotEmpty
          ? route.segmentSectors.last
          : 'Destino';

      Get.find<TripHistoryController>().addTrip(
        TripRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: '$firstSec → $lastSec',
          originLat: _origin!.latitude,
          originLon: _origin!.longitude,
          destLat: _destination!.latitude,
          destLon: _destination!.longitude,
          timeSlot: _timeSlot,
          alpha: _alpha,
          distanceMeters: route.distanceMeters,
          estimatedMinutes: route.estimatedMinutes,
          riskReductionPercent: comp.riskReductionPercent,
          avgSegmentRisk: avgRisk,
          maxSegmentRisk: maxRisk,
          createdAt: DateTime.now(),
        ),
      );
    }

    setState(() {
      _isNavigating = true;
      _navStepIndex = 0;
      _isSimulatingWalk = true;
      _lastAlertSector = null;
    });
    _mapController.move(route.geometry.first, 17.4);
    if (_is3dView) {
      _mapController.rotate(-_currentBearingDegrees(route));
    }
    _checkNavigationAlert(0);
    _startWalkTimer();
  }

  void _stopNavigation() {
    _walkTimer?.cancel();
    setState(() {
      _isNavigating = false;
      _isSimulatingWalk = false;
      _navStepIndex = 0;
      _lastAlertSector = null;
    });
    _mapController.rotate(0.0);
    if (_origin != null && _destination != null) {
      _mapController.move(
        LatLng(
          (_origin!.latitude + _destination!.latitude) / 2,
          (_origin!.longitude + _destination!.longitude) / 2,
        ),
        14.5,
      );
    }
  }

  void _startWalkTimer() {
    _walkTimer?.cancel();
    _walkTimer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (!mounted || !_isNavigating || !_isSimulatingWalk) return;
      _advanceWalkStep();
    });
  }

  void _advanceWalkStep() {
    final route = _routeResponse?.echeleOjoRoute;
    if (route == null) return;
    if (_navStepIndex + 1 >= route.geometry.length) {
      _walkTimer?.cancel();
      setState(() => _isSimulatingWalk = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Llegaste a tu destino.'),
          backgroundColor: successColor,
        ),
      );
      return;
    }

    final nextIdx = _navStepIndex + 1;
    setState(() => _navStepIndex = nextIdx);
    _mapController.move(route.geometry[nextIdx], 17.4);
    if (_is3dView) {
      _mapController.rotate(-_currentBearingDegrees(route));
    }
    _checkNavigationAlert(nextIdx);
  }

  void _checkNavigationAlert(int idx) {
    final route = _routeResponse?.echeleOjoRoute;
    if (route == null || route.segmentRisks.isEmpty) return;
    final segIdx = idx.clamp(0, route.segmentRisks.length - 1);
    final risk = route.segmentRisks[segIdx];
    final sector = segIdx < route.segmentSectors.length
        ? route.segmentSectors[segIdx]
        : 'SECTOR';

    if (risk >= 0.72 && sector != _lastAlertSector) {
      _lastAlertSector = sector;
      HapticFeedback.heavyImpact();
    }
  }

  double get _currentSegmentRisk {
    final route = _routeResponse?.echeleOjoRoute;
    if (route == null || route.segmentRisks.isEmpty) return 0.0;
    final segIdx = _navStepIndex.clamp(0, route.segmentRisks.length - 1);
    return route.segmentRisks[segIdx];
  }

  String get _currentSegmentSector {
    final route = _routeResponse?.echeleOjoRoute;
    if (route == null || route.segmentSectors.isEmpty) return 'SECTOR PILOTO';
    final segIdx = _navStepIndex.clamp(0, route.segmentSectors.length - 1);
    return route.segmentSectors[segIdx];
  }

  double _currentBearingRadians(RouteOption? route) {
    if (route == null || route.geometry.length < 2) return 0.0;
    final i = _navStepIndex.clamp(0, route.geometry.length - 2);
    final p1 = route.geometry[i];
    final p2 = route.geometry[i + 1];
    final dx = p2.longitude - p1.longitude;
    final dy = p2.latitude - p1.latitude;
    return math.atan2(dx, dy);
  }

  double _currentBearingDegrees(RouteOption? route) {
    return _currentBearingRadians(route) * 180.0 / math.pi;
  }

  List<Polyline> _buildRiskAlertPolylines(RouteOption route) {
    final List<Polyline> lines = [];
    for (int i = 0; i < route.geometry.length - 1; i++) {
      final risk =
          i < route.segmentRisks.length ? route.segmentRisks[i] : 0.0;
      if (risk >= 0.72) {
        lines.add(
          Polyline(
            points: [route.geometry[i], route.geometry[i + 1]],
            color: errorColor.withValues(alpha: 0.9),
            strokeWidth: 7.5,
            strokeCap: StrokeCap.round,
          ),
        );
      }
    }
    return lines;
  }

  double _remainingFraction(RouteOption route) {
    if (route.geometry.length <= 1) return 0.0;
    return (1.0 - (_navStepIndex / (route.geometry.length - 1))).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final shortest = _routeResponse?.shortestRoute;
    final echeleOjo = _routeResponse?.echeleOjoRoute;

    final mapWidget = FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _pilotCenter,
              initialZoom: 14.3,
              backgroundColor: const Color(0xFFF1F5F9),
              onTap: _onMapTap,
            ),
            children: [
              // Mapa base limpio estilo Waze (Esri Light Gray Canvas, sin API key ni ruido de POIs)
              TileLayer(
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.unal.echele_ojo',
              ),
              TileLayer(
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.unal.echele_ojo',
              ),
              // Capa vectorial propia encima con zonas de exposición por sector catastral
              if (_showRiskZones && _sectors.isNotEmpty)
                PolygonLayer(
                  polygons: _sectors.map((sec) {
                    final Color fill;
                    final Color border;
                    if (sec.riskScore >= 0.72) {
                      fill = errorColor.withValues(alpha: 0.15);
                      border = errorColor.withValues(alpha: 0.35);
                    } else if (sec.riskScore >= 0.45) {
                      fill = warningColor.withValues(alpha: 0.10);
                      border = warningColor.withValues(alpha: 0.25);
                    } else {
                      fill = successColor.withValues(alpha: 0.08);
                      border = successColor.withValues(alpha: 0.22);
                    }
                    return Polygon(
                      points: sec.coordinates,
                      color: fill,
                      borderColor: border,
                      borderStrokeWidth: 1.0,
                    );
                  }).toList(),
                ),
              if (shortest != null && shortest.geometry.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: shortest.geometry,
                      color: const Color(0xFF94A3B8),
                      strokeWidth: 4.5,
                      pattern: const StrokePattern.dotted(),
                    ),
                  ],
                ),
              if (echeleOjo != null && echeleOjo.geometry.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    // Borde exterior oscuro estilo Waze
                    Polyline(
                      points: echeleOjo.geometry,
                      color: _wazePurpleDark,
                      strokeWidth: 10.5,
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                    // Relleno morado vibrante estilo Waze
                    Polyline(
                      points: echeleOjo.geometry,
                      color: _wazePurple,
                      strokeWidth: 6.5,
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                    // Tramos de mayor exposición resaltados
                    ..._buildRiskAlertPolylines(echeleOjo),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (_origin != null && !_isNavigating)
                    Marker(
                      point: _origin!,
                      width: 34,
                      height: 34,
                      child: Container(
                        decoration: BoxDecoration(
                          color: successColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 6),
                          ],
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: white,
                          size: 16,
                        ),
                      ),
                    ),
                  if (_destination != null)
                    Marker(
                      point: _destination!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: errorColor,
                        size: 38,
                      ),
                    ),
                  if (_isNavigating &&
                      echeleOjo != null &&
                      _navStepIndex < echeleOjo.geometry.length)
                    Marker(
                      point: echeleOjo.geometry[_navStepIndex],
                      width: 150,
                      height: 92,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Transform.rotate(
                                angle: _currentBearingRadians(echeleOjo),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black38,
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.navigation_rounded,
                                    color: _wazeCyan,
                                    size: 34,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _wazePurple,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Text(
                              _currentSegmentSector,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );

    return Scaffold(
      body: Stack(
        children: [
          if (_isNavigating && _is3dView)
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(-0.46)
                ..scaleByDouble(1.22, 1.22, 1.0, 1.0),
              child: mapWidget,
            )
          else
            mapWidget,

          // HUD superior
          if (_isNavigating)
            _buildWazeTopHud()
          else
            SafeArea(child: _buildPlanningTopBar()),

          // Panel inferior
          Align(
            alignment: Alignment.bottomCenter,
            child: _isNavigating
                ? _buildWazeBottomHud()
                : _buildPlanningBottomSheet(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanningTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            elevation: 4,
            shadowColor: Colors.black12,
            borderRadius: BorderRadius.circular(16),
            color: white,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.menu_rounded, color: black),
                        onPressed: () =>
                            widget.scaffoldKey.currentState?.openDrawer(),
                      ),
                      Expanded(
                        child: Text(
                          _pickingOriginNext
                              ? 'Toca el mapa para fijar ORIGEN'
                              : 'Toca el mapa para fijar DESTINO',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: black,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _showRiskZones
                              ? Icons.layers_rounded
                              : Icons.layers_outlined,
                          color: _showRiskZones ? _wazePurple : grey,
                        ),
                        tooltip: 'Mostrar/ocultar zonas',
                        onPressed: () =>
                            setState(() => _showRiskZones = !_showRiskZones),
                      ),
                      if (_loading)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded,
                              color: _wazePurple),
                          onPressed: _calculateRoutes,
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _timeSlotLabels.entries.map((entry) {
                          final selected = _timeSlot == entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                entry.value,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? white : grey,
                                ),
                              ),
                              selected: selected,
                              selectedColor: _wazePurple,
                              backgroundColor: containerBg,
                              side: BorderSide.none,
                              onSelected: (_) {
                                setState(() => _timeSlot = entry.key);
                                _calculateRoutes();
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _presets.map((preset) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              avatar: const Icon(
                                Icons.bolt_rounded,
                                size: 15,
                                color: _wazePurple,
                              ),
                              backgroundColor: secondaryColor,
                              side: BorderSide.none,
                              label: Text(
                                preset.label,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: () => _applyPreset(preset),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_errorMsg != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: errorColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sin conexión al backend: $_errorMsg',
                      style: const TextStyle(color: white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanningBottomSheet() {
    final comp = _routeResponse?.comparison;
    final echele = _routeResponse?.echeleOjoRoute;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text(
                'Sensibilidad (α):',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _wazePurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _alpha.toStringAsFixed(1),
                  style: const TextStyle(
                    color: _wazePurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              const Row(
                children: [
                  Icon(Icons.more_horiz, color: Color(0xFF94A3B8), size: 18),
                  Text(' Corta  ', style: TextStyle(fontSize: 11)),
                  Icon(Icons.horizontal_rule, color: _wazePurple, size: 18),
                  Text(' Echele Ojo', style: TextStyle(fontSize: 11)),
                ],
              ),
            ],
          ),
          Slider(
            value: _alpha,
            min: 0.0,
            max: 20.0,
            divisions: 40,
            activeColor: _wazePurple,
            onChanged: (v) => setState(() => _alpha = v),
            onChangeEnd: (_) => _calculateRoutes(),
          ),
          if (comp != null && echele != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _metricBadge(
                  'Recorrido',
                  '${echele.distanceMeters.round()} m · ${echele.estimatedMinutes} min',
                  _wazePurple,
                ),
                _metricBadge(
                  'Desvío',
                  '+${comp.extraDistanceMeters.round()} m (${comp.extraDistancePercent.toStringAsFixed(1)}%)',
                  grey,
                ),
                _metricBadge(
                  'Exposición',
                  '-${comp.riskReductionPercent.toStringAsFixed(1)}%',
                  comp.riskReductionPercent > 0 ? successColor : grey,
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Text(
            _routeResponse?.disclaimer ??
                'Exposición a denuncias históricas por sector. No garantiza seguridad.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, color: grey),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: echele == null ? null : _startNavigation,
              icon: const Icon(Icons.navigation_rounded),
              label: const Text(
                'Iniciar recorrido',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _wazePurple,
                foregroundColor: white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Barra superior negra estilo Waze durante la navegación
  Widget _buildWazeTopHud() {
    final risk = _currentSegmentRisk;
    final sector = _currentSegmentSector;
    final isHigh = risk >= 0.72;
    final route = _routeResponse?.echeleOjoRoute;
    final remFrac = route == null ? 0.0 : _remainingFraction(route);
    final remMeters =
        route == null ? 0 : (route.distanceMeters * remFrac).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          color: _wazeHudBg,
          padding: EdgeInsets.fromLTRB(
            18,
            MediaQuery.of(context).padding.top + 10,
            18,
            14,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.turn_slight_right_rounded,
                color: white,
                size: 42,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$remMeters m',
                      style: const TextStyle(
                        color: white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sector,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _wazeCyan,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (isHigh)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: errorColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 8),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mayor historial de denuncias en $sector. Mantente en vía principal.',
                    style: const TextStyle(
                      color: white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Panel inferior estilo Waze: medidor circular de exposición, triángulo de alerta y tarjeta blanca ETA
  Widget _buildWazeBottomHud() {
    final route = _routeResponse?.echeleOjoRoute;
    final remFrac = route == null ? 0.0 : _remainingFraction(route);
    final remMinutes =
        route == null ? 0 : (route.estimatedMinutes * remFrac).ceil();
    final remKm =
        route == null ? '0.0' : ((route.distanceMeters * remFrac) / 1000.0).toStringAsFixed(1);
    final riskPct = (_currentSegmentRisk * 100).round();
    final eta = TimeOfDay.fromDateTime(
      DateTime.now().add(Duration(minutes: remMinutes)),
    );
    final etaText =
        '${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')}';

    final riskRingColor = _currentSegmentRisk >= 0.72
        ? errorColor
        : (_currentSegmentRisk >= 0.45 ? warningColor : successColor);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Medidor circular tipo velocímetro Waze -> Muestra % exposición actual
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _wazeHudBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: riskRingColor, width: 4),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 8),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$riskPct%',
                      style: const TextStyle(
                        color: white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const Text(
                      'riesgo',
                      style: TextStyle(color: Colors.white70, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              // Botón flotante 3D/2D + triángulo amarillo estilo Waze
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() => _is3dView = !_is3dView);
                      if (_is3dView && route != null) {
                        _mapController.rotate(-_currentBearingDegrees(route));
                      } else {
                        _mapController.rotate(0.0);
                      }
                    },
                    child: Container(
                      width: 48,
                      height: 36,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: _wazeHudBg,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _is3dView ? '3D' : '2D',
                          style: const TextStyle(
                            color: _wazeCyan,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _advanceWalkStep,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black26, blurRadius: 8),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.warning_rounded,
                          color: Color(0xFFFACC15),
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Tarjeta blanca inferior estilo Waze
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 12,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton.filledTonal(
                onPressed: () {
                  setState(() => _isSimulatingWalk = !_isSimulatingWalk);
                  if (_isSimulatingWalk) {
                    _startWalkTimer();
                  } else {
                    _walkTimer?.cancel();
                  }
                },
                icon: Icon(
                  _isSimulatingWalk ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      etaText,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: black,
                      ),
                    ),
                    Text(
                      '$remMinutes min · $remKm km',
                      style: const TextStyle(
                        fontSize: 13,
                        color: grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: _stopNavigation,
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: errorColor,
                  foregroundColor: white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricBadge(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 11, color: grey),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
