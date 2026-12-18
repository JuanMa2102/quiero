import 'package:flutter/material.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';

/// Tema Material 3 de Quiero.
ThemeData buildVendoLightTheme() {
  const colorScheme = ColorScheme.light(
    primary: VendoColors.primary,
    onPrimary: VendoColors.onPrimary,
    secondary: VendoColors.accent,
    onSecondary: VendoColors.brandWhite,
    primaryContainer: Color(0xFFDBEAFE),
    onPrimaryContainer: VendoColors.brandNavy,
    secondaryContainer: Color(0xFFDBEAFE),
    onSecondaryContainer: VendoColors.brandNavy,
    surface: VendoColors.surface,
    onSurface: VendoColors.textPrimary,
    error: VendoColors.error,
    onError: VendoColors.brandWhite,
    outline: VendoColors.border,
    outlineVariant: VendoColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: VendoColors.background,
    fontFamily: 'Manrope',
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: VendoColors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: VendoColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: VendoColors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: VendoColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: VendoColors.textPrimary,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: VendoColors.textSecondary,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: VendoColors.surface,
      foregroundColor: VendoColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: VendoColors.border)),
    ),
    cardTheme: CardThemeData(
      color: VendoColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VendoSpacing.radius),
        side: const BorderSide(color: VendoColors.border),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VendoColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: VendoSpacing.lg,
        vertical: VendoSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VendoSpacing.radius),
        borderSide: const BorderSide(color: VendoColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VendoSpacing.radius),
        borderSide: const BorderSide(color: VendoColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VendoSpacing.radius),
        borderSide: const BorderSide(color: VendoColors.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, VendoSpacing.minTouchTarget),
        backgroundColor: VendoColors.primary,
        foregroundColor: VendoColors.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VendoSpacing.radius),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, VendoSpacing.minTouchTarget),
        foregroundColor: VendoColors.textPrimary,
        side: const BorderSide(color: VendoColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VendoSpacing.radius),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: VendoColors.surface,
      indicatorColor: colorScheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? VendoColors.primary
                : VendoColors.textSecondary,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? VendoColors.primary
                : VendoColors.textSecondary,
          )),
    ),
    dividerTheme: const DividerThemeData(
      color: VendoColors.border,
      thickness: 1,
      space: 1,
    ),
  );
}
