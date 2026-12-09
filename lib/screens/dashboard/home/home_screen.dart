import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../commons/style.dart';
import '../../../constants/colors.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/navigation_controller.dart';
import '../../../controllers/trip_history_controller.dart';
import '../../../utils/date_format_helper.dart';
import '../../../utils/extensions.dart';
import '../../../widgets/app_card.dart';

/// Pantalla principal (Home) al estilo EVA con estadísticas de trayectos y recorridos.
class HomeScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const HomeScreen({
    super.key,
    required this.scaffoldKey,
  });

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();
    final NavigationController navController = Get.find<NavigationController>();
    final TripHistoryController historyController =
        Get.find<TripHistoryController>();
    final String today = DateFormatHelper.formatDate(DateTime.now());

    return Scaffold(
      backgroundColor: containerBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: black),
          onPressed: () => scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Inicio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined, color: primaryColor),
            tooltip: 'Abrir mapa',
            onPressed: () => navController.changeTab(1),
          ),
        ],
      ),
      body: Obx(() {
        final userName = authController.currentUser.value?.name ?? 'Caminante';
        final recentTrips = historyController.trips.take(2).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                backgroundColor: primaryColor,
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: secondaryColor,
                      child: Icon(
                        Icons.directions_walk_rounded,
                        color: primaryColor,
                        size: 28,
                      ),
                    ),
                    14.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hola, $userName',
                            style: AppTypography.title(color: white),
                          ),
                          4.height,
                          Text(
                            'Teusaquillo y Chapinero · $today',
                            style: AppTypography.caption(
                              color: white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              12.height,
              Row(
                children: [
                  Expanded(
                    child: _SummaryMetricCard(
                      label: 'Trayectos',
                      value: '${historyController.totalTrips}',
                      icon: Icons.route_rounded,
                      color: primaryColor,
                    ),
                  ),
                  12.width,
                  Expanded(
                    child: _SummaryMetricCard(
                      label: 'Recorridos',
                      value:
                          '${historyController.totalKilometers.toStringAsFixed(1)} km',
                      icon: Icons.straighten_rounded,
                      color: successColor,
                    ),
                  ),
                ],
              ),
              12.height,
              Row(
                children: [
                  Expanded(
                    child: _SummaryMetricCard(
                      label: 'Exp. evitada',
                      value:
                          '-${historyController.avgRiskReduction.toStringAsFixed(1)}%',
                      icon: Icons.shield_outlined,
                      color: warningColor,
                    ),
                  ),
                  12.width,
                  Expanded(
                    child: _SummaryMetricCard(
                      label: 'Rutas seguras',
                      value: '${historyController.safeTripsCount}',
                      icon: Icons.verified_user_outlined,
                      color: successColor,
                    ),
                  ),
                ],
              ),
              20.height,
              AppCard(
                onTap: () => navController.changeTab(1),
                backgroundColor: secondaryColor,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: white,
                        size: 22,
                      ),
                    ),
                    14.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Planear nuevo recorrido',
                            style: AppTypography.body(
                              color: primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          2.height,
                          Text(
                            'Compara la ruta más corta vs. Echele Ojo en el mapa.',
                            style: AppTypography.caption(),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: primaryColor,
                    ),
                  ],
                ),
              ),
              20.height,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Últimos recorridos', style: AppTypography.title()),
                  TextButton(
                    onPressed: () => navController.changeTab(2),
                    child: const Text('Ver todos'),
                  ),
                ],
              ),
              8.height,
              if (recentTrips.isEmpty)
                AppCard(
                  child: Text(
                    'Aún no has iniciado recorridos. Ve al Mapa para calcular tu primera ruta.',
                    style: AppTypography.caption(),
                  ),
                )
              else
                ...recentTrips.map(
                  (trip) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RecentTripTile(
                      trip: trip,
                      onTap: () => navController.changeTab(2),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppTypography.caption()),
              Icon(icon, color: color, size: 20),
            ],
          ),
          8.height,
          Text(
            value,
            style: AppTypography.headline2(color: black),
          ),
        ],
      ),
    );
  }
}

class _RecentTripTile extends StatelessWidget {
  final TripRecord trip;
  final VoidCallback onTap;

  const _RecentTripTile({required this.trip, required this.onTap});

  Color _badgeColor() {
    if (trip.avgSegmentRisk < 0.50) return successColor;
    if (trip.avgSegmentRisk < 0.72) return warningColor;
    return errorColor;
  }

  @override
  Widget build(BuildContext context) {
    final color = _badgeColor();
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.route_rounded, color: color, size: 22),
          ),
          12.width,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.title,
                  style: AppTypography.body(fontWeight: FontWeight.w600),
                ),
                4.height,
                Text(
                  '${trip.distanceMeters.round()} m · ${trip.estimatedMinutes.toStringAsFixed(0)} min · ${trip.timeSlot}',
                  style: AppTypography.caption(),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    );
  }
}
