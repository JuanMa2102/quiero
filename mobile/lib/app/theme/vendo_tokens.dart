import 'package:flutter/material.dart';

/// Tokens visuales centralizados de Quiero (Eben Tec).
abstract final class VendoColors {
  // Marca
  static const Color brandNavy = Color(0xFF0F172A);
  static const Color brandWhite = Color(0xFFFFFFFF);
  static const Color brandBlue = Color(0xFF2563EB);

  // Modo claro
  static const Color background = Color(0xFFF1F5F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFF6FF);
  static const Color textPrimary = brandNavy;
  static const Color textSecondary = Color(0xFF475569);
  static const Color border = Color(0xFFCBD5E1);
  static const Color primary = brandBlue;
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color accent = brandBlue;
  static const Color success = Color(0xFF166534);
  static const Color warning = Color(0xFF92400E);
  static const Color error = Color(0xFFB91C1C);

  // Modo oscuro (referencia futura)
  static const Color darkBackground = Color(0xFF18181B);
  static const Color darkSurface = Color(0xFF27272A);
  static const Color darkSurfaceMuted = Color(0xFF303036);
  static const Color darkTextPrimary = Color(0xFFFAFAFA);
  static const Color darkTextSecondary = Color(0xFFD4D4D8);
  static const Color darkBorder = Color(0xFF3F3F46);
}

abstract final class VendoSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double minTouchTarget = 48;
  static const double radius = 14;
}
