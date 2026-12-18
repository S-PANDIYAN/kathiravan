import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const deepTeal = Color(0xff002621);
  static const seaFoam = Color(0xffa0d0c6);
  static const primary = Color(0xff064e3b);
  static const primaryContainer = Color(0xff0a3d36);
  static const primaryLight = Color(0xff0f5c5a);
  static const primaryAccent = Color(0xff10b981);
  static const surface = Color(0xfff1fcf7);
  static const surfaceContainerLow = Color(0xffebf6f1);
  static const onSurfaceVariant = Color(0xff404846);
}

final appTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'Jakarta',
  fontFamilyFallback: const ['Tamil'],
  scaffoldBackgroundColor: Colors.white,
  colorScheme: const ColorScheme.light(
    primary: AppColors.deepTeal,
    primaryContainer: AppColors.primaryContainer,
    secondary: Color(0xffd97706),
    error: Color(0xffba1a1a),
    surface: AppColors.surface,
    onSurface: Color(0xff141d1b),
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: Color(0xff707976),
  ),
  dividerTheme: const DividerThemeData(color: Color(0xffdce6e2), thickness: 1),
  inputDecorationTheme: const InputDecorationThemeData(
    hintStyle: TextStyle(
        fontFamily: 'Jakarta',
        fontFamilyFallback: ['Tamil'],
        fontSize: 14,
        color: Color(0xff697d79)),
    filled: true,
    fillColor: AppColors.surface,
    prefixIconColor: AppColors.primaryLight,
    contentPadding: EdgeInsets.symmetric(vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(32)),
      borderSide: BorderSide(color: Color(0xffcadbd5)),
    ),
    border:
        OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(32))),
  ),
);
