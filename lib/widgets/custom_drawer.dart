import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../commons/style.dart';
import '../constants/app_constants.dart';
import '../constants/colors.dart';
import '../controllers/auth_controller.dart';
import '../controllers/navigation_controller.dart';
import '../screens/dashboard/server_config_screen.dart';
import 'app_dialog.dart';

/// Menú lateral modular inspirado en la estructura de EVA.
class CustomDrawer extends StatelessWidget {
  final GlobalKey<ScaffoldState>? scaffoldKey;

  const CustomDrawer({
    super.key,
    this.scaffoldKey,
  });

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();
    final NavigationController navController = Get.find<NavigationController>();

    return Drawer(
      backgroundColor: white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryColor, Color(0xFF0257A8)],
              ),
            ),
            child: Obx(() {
              final user = authController.currentUser.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: secondaryColor,
                    child: Icon(Icons.person_rounded,
                        color: primaryColor, size: 32),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? AppConstants.appName,
                    style: AppTypography.title(color: white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? AppConstants.appSubtitle,
                    style: AppTypography.caption(
                      color: white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              );
            }),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _buildSectionHeader('NAVEGACIÓN'),
                _buildDrawerItem(
                  icon: Icons.home_rounded,
                  title: 'Inicio',
                  onTap: () {
                    navController.changeTab(0);
                    Navigator.of(context).pop();
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.map_rounded,
                  title: 'Mapa',
                  onTap: () {
                    navController.changeTab(1);
                    Navigator.of(context).pop();
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.route_rounded,
                  title: 'Rutas',
                  onTap: () {
                    navController.changeTab(2);
                    Navigator.of(context).pop();
                  },
                ),
                const Divider(color: dividerColor, height: 24),
                _buildSectionHeader('SISTEMA'),
                _buildDrawerItem(
                  icon: Icons.cloud_outlined,
                  title: 'Servidor Backend',
                  onTap: () {
                    Navigator.of(context).pop();
                    Get.to(
                      () => ServerConfigScreen(
                        scaffoldKey: scaffoldKey ?? GlobalKey<ScaffoldState>(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(color: dividerColor, height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: errorColor),
            title: Text(
              'Cerrar sesión',
              style: AppTypography.body(
                color: errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () async {
              final confirm = await showAppConfirmDialog(
                context,
                title: '¿Cerrar sesión?',
                message: 'Volverás a la pantalla de inicio de sesión.',
                icon: Icons.logout_rounded,
              );
              if (confirm) {
                await authController.logout();
                Get.offAllNamed(AppConstants.routeAuth);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16, top: 4),
            child: Text(
              'Versión ${AppConstants.appVersion}',
              style: AppTypography.caption(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        label,
        style: AppTypography.caption(
          color: grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: primaryColor),
      title: Text(
        title,
        style: AppTypography.body(fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }
}
