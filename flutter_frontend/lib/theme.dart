import 'package:flutter/material.dart';

const primaryColor = Color(0xFF0369A1);
const primaryDark = Color(0xFF0C4A6E);
const _surfaceColor = Color(0xFFF9FAFB);
const navBg = Color(0xFF0C4A6E);

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: primaryColor,
    primary: primaryColor,
    surface: _surfaceColor,
    onSurface: const Color(0xFF111827),
  ),
  useMaterial3: true,
  scaffoldBackgroundColor: _surfaceColor,
  appBarTheme: const AppBarTheme(
    backgroundColor: navBg,
    foregroundColor: Colors.white,
    elevation: 0,
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 18,
      fontWeight: FontWeight.w600,
    ),
  ),
  cardTheme: CardThemeData(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Colors.grey.shade200),
    ),
    margin: const EdgeInsets.symmetric(vertical: 4),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: primaryColor,
    foregroundColor: Colors.white,
    elevation: 2,
  ),
  inputDecorationTheme: InputDecorationTheme(
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    filled: true,
    fillColor: Colors.white,
    labelStyle: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
    floatingLabelStyle: const TextStyle(fontSize: 14, color: primaryColor),
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
    titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
    bodyLarge: TextStyle(fontSize: 15, color: Color(0xFF374151)),
    bodyMedium: TextStyle(fontSize: 14, color: Color(0xFF374151)),
    bodySmall: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
  ),
  dialogTheme: DialogThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
  ),
  dividerTheme: DividerThemeData(color: Colors.grey.shade200, space: 1),
  listTileTheme: const ListTileThemeData(
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    minVerticalPadding: 8,
  ),
  dropdownMenuTheme: const DropdownMenuThemeData(
    textStyle: TextStyle(fontSize: 14, color: Color(0xFF374151)),
  ),
);

Color statusColor(String status) {
  switch (status) {
    case 'estimate':
      return const Color(0xFF2563EB);
    case 'approved':
      return const Color(0xFF16A34A);
    case 'in_progress':
      return const Color(0xFFD97706);
    case 'completed':
      return const Color(0xFF0D9488);
    case 'invoiced':
      return const Color(0xFF7C3AED);
    case 'available':
      return const Color(0xFF16A34A);
    case 'occupied':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF6B7280);
  }
}

Color severityColor(String severity) {
  switch (severity) {
    case 'minor':
      return const Color(0xFF2563EB);
    case 'moderate':
      return const Color(0xFFD97706);
    case 'severe':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF6B7280);
  }
}
