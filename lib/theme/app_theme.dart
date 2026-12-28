import 'package:flutter/material.dart';

/// Colores de MagneraCoa (`coa-tokens.css` del prototipo).
abstract final class AppColors {
  static const navy = Color(0xFF191862);
  static const navyDeep = Color(0xFF171849);
  static const navySoft = Color(0xFF6A6999);
  static const violet = Color(0xFF8246F4);
  static const success = Color(0xFF306D49);
  static const danger = Color(0xFFD3324B);

  static const page = Color(0xFFF7F8FC);
  static const card = Colors.white;
  static const muted = Color(0xFFF9F9FD);
  static const rowAlt = Color(0xFFF0F0F0);
  static const keyboard = Color(0xFFE8EAF2);
  static const keyFunction = Color(0xFFD5D9E6);
  static const scrim = Color(0x8C0C0C28);

  static const ink = Color(0xFF636971);
  static const inkMuted = Color(0xFF8C9197);
  static const inkNav = Color(0xFFCAD6DF);

  static const border = Color(0xFFDADEE2);
  static const borderStrong = Color(0xFFCAD6DF);

  static const ok = Color(0xFF306D49);
  static const okSoft = Color(0xFFE6F4EC);
  static const warning = Color(0xFF9A5B00);
  static const warningSoft = Color(0xFFFDF0DC);
  static const error = Color(0xFFB3213C);
  static const errorSoft = Color(0xFFFCE9EC);
  static const closed = Color(0xFF4B5563);
  static const closedSoft = Color(0xFFEEF0F2);

  /// Fondo de los controles sobre la barra azul.
  static const onNavySoft = Color(0x1FFFFFFF);

  /// Punto de estado sobre la barra azul y en los avisos.
  static const onNavyOk = Color(0xFF6FD39B);
  static const onNavyWarning = Color(0xFFFFC36B);
  static const onNavyError = Color(0xFFFF9AA8);
}

abstract final class AppShadows {
  static const card = [BoxShadow(color: Color(0x14191862), blurRadius: 3, offset: Offset(0, 1))];
  static const raised = [BoxShadow(color: Color(0x24191862), blurRadius: 16, offset: Offset(0, 4))];
  static const modal = [BoxShadow(color: Color(0x3D191862), blurRadius: 40, offset: Offset(0, 12))];
  static const focusSmall = [BoxShadow(color: Color(0x298246F4), spreadRadius: 3)];
  static const focus = [BoxShadow(color: Color(0x298246F4), spreadRadius: 4)];
}

/// Tamaño mínimo táctil del proyecto.
const double kTouch = 44;

/// Texto con tamaño y alto de línea en px, como en el prototipo.
TextStyle appText(double size, double line, {FontWeight weight = FontWeight.w400, Color color = AppColors.ink}) =>
    TextStyle(fontSize: size, height: line / size, fontWeight: weight, color: color, letterSpacing: 0);

const w600 = FontWeight.w600;
const w700 = FontWeight.w700;

ThemeData appTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Nunito Sans',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        error: AppColors.error,
        surface: AppColors.card,
      ),
      scaffoldBackgroundColor: AppColors.page,
    );
