import 'package:flutter/material.dart';

import '../../commons/style.dart';
import '../../constants/colors.dart';
import '../../utils/extensions.dart';
import '../../widgets/app_card.dart';

/// Pantalla base reutilizable para módulos secundarios del esqueleto.
class ModulePlaceholderScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final String title;
  final String subtitle;
  final IconData icon;

  const ModulePlaceholderScreen({
    super.key,
    required this.scaffoldKey,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: containerBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: black),
          onPressed: () => scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: secondaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: primaryColor, size: 40),
                ),
                16.height,
                Text(
                  title,
                  style: AppTypography.headline2(),
                  textAlign: TextAlign.center,
                ),
                8.height,
                Text(
                  subtitle,
                  style: AppTypography.body(color: grey, size: 14),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
