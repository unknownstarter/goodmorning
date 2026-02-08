import 'package:flutter/material.dart';

/// B&W 미니멀 디자인 시스템
/// Superhero.io 영감 - 흑백 기반, 단일 액센트, 넉넉한 여백
class AppTheme {
  AppTheme._();

  // 배경
  static const Color black = Color(0xFF000000);
  static const Color black2 = Color(0xFF0A0A0A);
  static const Color black3 = Color(0xFF111111);
  static const Color black4 = Color(0xFF1A1A1A);

  // 텍스트
  static const Color white = Color(0xFFFFFFFF);
  static const Color white70 = Color(0xB3FFFFFF);
  static const Color white40 = Color(0x66FFFFFF);
  static const Color white15 = Color(0x26FFFFFF);
  static const Color white08 = Color(0x14FFFFFF);

  // 시맨틱
  static const Color accept = Color(0xFF34C759);
  static const Color reject = Color(0xFFFF3B30);
  static const Color accent = Color(0xFF0A84FF);

  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: black,
        colorScheme: const ColorScheme.dark(
          surface: black,
          primary: white,
          secondary: white70,
          error: reject,
          onSurface: white,
          onPrimary: black,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: white70,
            fontSize: 17,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.3,
          ),
        ),
        textTheme: const TextTheme(
          // 시간 표시 (메인)
          displayLarge: TextStyle(
            fontSize: 80,
            fontWeight: FontWeight.w100,
            color: white,
            letterSpacing: -4,
            height: 1.0,
          ),
          // AM/PM
          displayMedium: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w300,
            color: white40,
            letterSpacing: 2,
          ),
          // 섹션 제목
          headlineMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: white,
            letterSpacing: -0.5,
            height: 1.3,
          ),
          // 카드 제목
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: white,
            letterSpacing: -0.3,
          ),
          titleMedium: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: white,
            letterSpacing: -0.2,
          ),
          // 본문
          bodyLarge: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w400,
            color: white,
            letterSpacing: -0.2,
            height: 1.5,
          ),
          // 보조 텍스트
          bodyMedium: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: white40,
            letterSpacing: -0.2,
            height: 1.5,
          ),
          // 라벨
          labelLarge: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: white,
          ),
          // 캡션
          labelSmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: white40,
            letterSpacing: 0.5,
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return white;
            return white40;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return white40;
            return white15;
          }),
        ),
        dividerTheme: const DividerThemeData(
          color: white08,
          thickness: 0.5,
        ),
      );
}
