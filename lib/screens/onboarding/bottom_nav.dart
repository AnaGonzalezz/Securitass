import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../commons/style.dart';
import '../../constants/colors.dart';
import '../../controllers/navigation_controller.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/custom_drawer.dart';
import '../dashboard/home/home_screen.dart';
import '../dashboard/rutas_screen.dart';
import '../map/echele_ojo_map_screen.dart';

/// Contenedor principal con BottomNavigationBar y Drawer lateral al estilo EVA.
class BottomNavHome extends StatefulWidget {
  final int initialIndex;

  const BottomNavHome({super.key, this.initialIndex = 0});

  @override
  State<BottomNavHome> createState() => _BottomNavHomeState();
}

class _BottomNavHomeState extends State<BottomNavHome> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final NavigationController _navController;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _navController = Get.find<NavigationController>();
    _navController.changeTab(widget.initialIndex);

    _screens = [
      HomeScreen(scaffoldKey: _scaffoldKey),
      EcheleOjoMapScreen(scaffoldKey: _scaffoldKey),
      RutasScreen(scaffoldKey: _scaffoldKey),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await showAppConfirmDialog(
          context,
          title: '¿Salir de la aplicación?',
          message: '¿Estás seguro que deseas salir de la aplicación?',
        );
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: CustomDrawer(scaffoldKey: _scaffoldKey),
        body: Obx(
          () => IndexedStack(
            index: _navController.selectedIndex.value,
            children: _screens,
          ),
        ),
        bottomNavigationBar: Obx(
          () => Container(
            decoration: const BoxDecoration(
              color: white,
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _navController.selectedIndex.value,
              onTap: _navController.changeTab,
              type: BottomNavigationBarType.fixed,
              backgroundColor: white,
              selectedItemColor: primaryColor,
              unselectedItemColor: grey,
              selectedLabelStyle: AppTypography.caption(
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: AppTypography.caption(color: grey),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_rounded),
                  label: 'Inicio',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.map_outlined),
                  activeIcon: Icon(Icons.map_rounded),
                  label: 'Mapa',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.route_outlined),
                  activeIcon: Icon(Icons.route_rounded),
                  label: 'Rutas',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
