import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../commons/style.dart';
import '../../constants/colors.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/trip_history_controller.dart';
import '../../utils/date_format_helper.dart';
import '../../utils/extensions.dart';
import '../../widgets/app_card.dart';

/// Pantalla de historial de rutas tomadas con indicador de seguridad histórica.
class RutasScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const RutasScreen({super.key, required this.scaffoldKey});

  @override
  State<RutasScreen> createState() => _RutasScreenState();
}

class _RutasScreenState extends State<RutasScreen> {
  String _filter = 'todas';

  Color _statusColor(TripRecord trip) {
    if (trip.avgSegmentRisk < 0.50) return successColor;
    if (trip.avgSegmentRisk < 0.72) return warningColor;
    return errorColor;
  }

  IconData _statusIcon(TripRecord trip) {
    if (trip.avgSegmentRisk < 0.50) return Icons.verified_user_rounded;
    if (trip.avgSegmentRisk < 0.72) return Icons.shield_outlined;
    return Icons.warning_amber_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final TripHistoryController history = Get.find<TripHistoryController>();
    final NavigationController nav = Get.find<NavigationController>();

    return Scaffold(
      backgroundColor: containerBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: black),
          onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Mis Rutas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_outlined,
                color: primaryColor),
            tooltip: 'Nueva ruta',
            onPressed: () => nav.changeTab(1),
          ),
        ],
      ),
      body: Obx(() {
        final filtered = history.trips.where((trip) {
          if (_filter == 'seguras') return trip.isSafe;
          if (_filter == 'inseguras') return !trip.isSafe;
          return true;
        }).toList();

        return Column(
          children: [
            Container(
              width: double.infinity,
              color: white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _filterChip('Todas', 'todas'),
                  8.width,
                  _filterChip('Seguras', 'seguras'),
                  8.width,
                  _filterChip('Más inseguras', 'inseguras'),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No hay rutas registradas en esta categoría.',
                          style: AppTypography.body(color: grey),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => 12.height,
                      itemBuilder: (context, index) {
                        final trip = filtered[index];
                        final color = _statusColor(trip);
                        return AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(_statusIcon(trip),
                                      color: color, size: 22),
                                  10.width,
                                  Expanded(
                                    child: Text(
                                      trip.title,
                                      style: AppTypography.body(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      trip.safetyStatus,
                                      style: AppTypography.caption(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              10.height,
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _infoPill(
                                    Icons.straighten_rounded,
                                    '${trip.distanceMeters.round()} m',
                                  ),
                                  _infoPill(
                                    Icons.schedule_rounded,
                                    '${trip.estimatedMinutes.toStringAsFixed(0)} min',
                                  ),
                                  _infoPill(
                                    Icons.wb_twilight_rounded,
                                    trip.timeSlot.toUpperCase(),
                                  ),
                                  _infoPill(
                                    Icons.shield_rounded,
                                    '-${trip.riskReductionPercent.toStringAsFixed(1)}%',
                                  ),
                                ],
                              ),
                              10.height,
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Exposición media: ${(trip.avgSegmentRisk * 100).round()}% · ${DateFormatHelper.formatDate(trip.createdAt)}',
                                    style: AppTypography.caption(),
                                  ),
                                  TextButton(
                                    onPressed: () => nav.changeTab(1),
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 28),
                                    ),
                                    child: const Text('Ver en mapa'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          color: selected ? white : grey,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedColor: primaryColor,
      backgroundColor: containerBg,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _infoPill(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: grey),
        4.width,
        Text(text, style: AppTypography.caption(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
