import 'package:flutter/material.dart';

/// งานค้างเกินจำนวนนี้ -> ธีมสีแดง, ไม่เกิน -> ธีมสีเขียว
const kBusyThreshold = 5;

/// ชุดสีหลักของแอป (เปลี่ยนตามจำนวนงานค้าง)
@immutable
class AccentPalette extends ThemeExtension<AccentPalette> {
  final Color primary;
  final Color soft;
  final List<Color> headerLight;
  final List<Color> headerDark;
  final bool busy;

  const AccentPalette({
    required this.primary,
    required this.soft,
    required this.headerLight,
    required this.headerDark,
    required this.busy,
  });

  /// งานค้างไม่เกิน 5 — สบาย ๆ 🌿
  static const calm = AccentPalette(
    primary: Color(0xFF00B894),
    soft: Color(0xFF55EFC4),
    headerLight: [Color(0xFF00B894), Color(0xFF00CEC9)],
    headerDark: [Color(0xFF064E3B), Color(0xFF0F766E)],
    busy: false,
  );

  /// งานค้างเกิน 5 — ไฟลุก รีบเคลียร์ 🔥 (ไล่สีแดง -> ส้ม เหมือนไฟ)
  static const busyRed = AccentPalette(
    primary: Color(0xFFE53935),
    soft: Color(0xFFFF8A65),
    // พื้นแดงเข้มเหมือนถ่านไฟ ให้เปลวไฟเหลือง-ส้มเด่นออกมา
    headerLight: [Color(0xFF6E0B0B), Color(0xFFB3261E)],
    headerDark: [Color(0xFF3A0707), Color(0xFF7A1A0A)],
    busy: true,
  );

  static AccentPalette forPending(int pendingTasks) {
    // ดูตัวอย่างธีมโดยไม่ต้องแก้ข้อมูล: flutter run --dart-define=PREVIEW_THEME=busy (หรือ calm)
    if (_previewTheme == 'busy') return busyRed;
    if (_previewTheme == 'calm') return calm;
    return pendingTasks > kBusyThreshold ? busyRed : calm;
  }

  static const _previewTheme = String.fromEnvironment('PREVIEW_THEME');

  List<Color> header(bool isDark) => isDark ? headerDark : headerLight;

  @override
  AccentPalette copyWith({Color? primary, Color? soft, List<Color>? headerLight, List<Color>? headerDark, bool? busy}) {
    return AccentPalette(
      primary: primary ?? this.primary,
      soft: soft ?? this.soft,
      headerLight: headerLight ?? this.headerLight,
      headerDark: headerDark ?? this.headerDark,
      busy: busy ?? this.busy,
    );
  }

  /// ทำให้สีค่อย ๆ เปลี่ยน (MaterialApp จะ animate ธีมให้เอง)
  @override
  AccentPalette lerp(AccentPalette? other, double t) {
    if (other == null) return this;
    List<Color> lerpList(List<Color> a, List<Color> b) =>
        [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!];
    return AccentPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      headerLight: lerpList(headerLight, other.headerLight),
      headerDark: lerpList(headerDark, other.headerDark),
      busy: t < 0.5 ? busy : other.busy,
    );
  }
}

ThemeData buildAppTheme(Brightness brightness, AccentPalette palette) {
  final isDark = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(seedColor: palette.primary, brightness: brightness)
        .copyWith(primary: palette.primary),
    scaffoldBackgroundColor: isDark ? const Color(0xFF12121A) : const Color(0xFFF8F6FE),
    extensions: [palette],
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
    }),
  );
}

/// สีประจำวิชา (วิชาเดียวกันได้สีเดียวกันทุกหน้า) — งานที่ไม่ระบุวิชาใช้สีม่วง
Color courseColor(String? courseName, bool isDark) {
  if (courseName == null || courseName.trim().isEmpty) {
    return isDark ? const Color(0xFF9E86FF) : const Color(0xFF6C5CE7);
  }
  const light = [Color(0xFF6C5CE7), Color(0xFF00CEC9), Color(0xFFFF7675), Color(0xFFFDCB6E), Color(0xFF0984E3)];
  const dark = [Color(0xFFA29BFE), Color(0xFF81ECEC), Color(0xFFFAB1A0), Color(0xFFFFEAA7), Color(0xFF74B9FF)];
  final palette = isDark ? dark : light;
  return palette[courseName.hashCode.abs() % palette.length];
}

/// สีตัวหนังสือที่อ่านชัดบนพื้นสี [background] (พื้นสว่าง = ตัวเข้ม, พื้นเข้ม = ตัวขาว)
Color readableOn(Color background) =>
    background.computeLuminance() > 0.45 ? const Color(0xFF2D3436) : Colors.white;

extension AccentContext on BuildContext {
  /// สีหลักของแอปตอนนี้ (เขียว/แดง ตามงานค้าง)
  Color get accent => Theme.of(this).colorScheme.primary;

  AccentPalette get palette => Theme.of(this).extension<AccentPalette>() ?? AccentPalette.calm;
}
