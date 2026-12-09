import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/colors.dart';

/// Botón reutilizable con soporte para estilo relleno, con borde y estado de carga.
class AppButton extends StatelessWidget {
  final String text;
  final bool outlined;
  final IconData? icon;
  final double? height;
  final double? fontSize;
  final Color? textColor;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool isLoading;
  final String loadingText;

  const AppButton({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.icon,
    this.outlined = false,
    this.fontSize,
    this.textColor,
    this.backgroundColor,
    this.isLoading = false,
    this.loadingText = 'Cargando...',
  });

  @override
  Widget build(BuildContext context) {
    final Color effectiveBg = outlined
        ? white
        : (isLoading ? Colors.grey.shade400 : (backgroundColor ?? primaryColor));
    final Color effectiveTextColor =
        textColor ?? (outlined ? primaryColor : white);

    return TextButton(
      onPressed: isLoading ? null : onTap,
      style: TextButton.styleFrom(
        backgroundColor: effectiveBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: outlined
              ? const BorderSide(width: 1.5, color: primaryColor)
              : BorderSide.none,
        ),
        minimumSize: Size.fromHeight(height ?? 48),
      ),
      child: isLoading
          ? _buildLoadingContent(effectiveTextColor)
          : _buildNormalContent(effectiveTextColor),
    );
  }

  Widget _buildLoadingContent(Color fgColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(fgColor),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          loadingText,
          style: GoogleFonts.figtree(
            fontSize: fontSize ?? 16,
            color: fgColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildNormalContent(Color fgColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: 8),
        ],
        Text(
          text,
          style: GoogleFonts.figtree(
            fontSize: fontSize ?? 16,
            color: fgColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
