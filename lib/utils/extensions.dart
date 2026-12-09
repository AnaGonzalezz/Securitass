import 'package:flutter/material.dart';

/// Extensiones numéricas para espaciado rápido en layouts.
extension NumExtension on num {
  Widget get height => SizedBox(height: toDouble());
  Widget get width => SizedBox(width: toDouble());
}

/// Extensiones de texto para rutas de recursos locales.
extension StringExtension on String {
  String get image => 'assets/images/$this.png';
  String get icon => 'assets/icons/$this.png';
  String get svg => 'assets/icons/$this.svg';
}
