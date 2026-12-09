import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../commons/network_utils.dart';
import '../../commons/style.dart';
import '../../constants/app_constants.dart';
import '../../constants/colors.dart';
import '../../utils/extensions.dart';

/// Pantalla inicial (Splash) inspirada en el diseño de EVA.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Get.offAllNamed(AppConstants.routeHome);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final networkProvider = Provider.of<NetworkProvider>(context);

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0377E3),
                  Color(0xFF024E9B),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 6),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.layers_rounded,
                    color: white,
                    size: 56,
                  ),
                ),
                20.height,
                Text(
                  AppConstants.appName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: white,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                8.height,
                Text(
                  AppConstants.appSubtitle,
                  style: AppTypography.body(
                    color: white.withValues(alpha: 0.85),
                    size: 14,
                  ),
                ),
                const Spacer(flex: 5),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(white),
                  ),
                ),
                24.height,
                Text(
                  'Versión ${AppConstants.appVersion}',
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.white70,
                  ),
                ),
                32.height,
              ],
            ),
          ),
          if (!networkProvider.isConnected ||
              networkProvider.isCheckingConnection)
            Positioned(
              top: 40,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: BoxDecoration(
                  color: networkProvider.isCheckingConnection
                      ? warningColor
                      : errorColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  networkProvider.isCheckingConnection
                      ? 'Verificando conexión...'
                      : 'Sin conexión a internet',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption(color: white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
