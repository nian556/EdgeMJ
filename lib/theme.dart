/// App 的顏色和外觀設定（初雪粉色版）。要換顏色改這裡就好。
library;

import 'package:flutter/material.dart';

/// 全 App 共用的顏色
abstract final class AppColors {
  static const background = Color(0xFFFFF8F9); // 上半部的淡粉底
  static const sheet = Colors.white; // 結果區塊的白底
  static const ink = Color(0xFF5A3A44); // 主要文字
  static const muted = Color(0xFF8A6671); // 次要文字
  static const soft = Color(0xFFFBEAEE); // 切換鈕的底色
  static const line = Color(0xFFF3DBE1); // 細線、外框
  static const accent = Color(0xFFB24F69); // 按鈕、選中的分頁
  static const frame = Color(0xFFEF8FA8); // 照片上的掃描框
  static const box = Color(0xFFFFC2D1); // 照片上每張牌的框
  static const tileEdge = Color(0xFFF2B3C3); // 牌底部的粉色邊
  static const uncertain = Color(0xFFFFF1C9); // 沒把握的牌（牌面）
  static const uncertainBox = Color(0xFFFFD54F); // 沒把握的牌（照片上的框）
  static const warning = Color(0xFFFFEADB); // 提醒的底色
  static const onWarning = Color(0xFF8A3D12); // 提醒的文字
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent).copyWith(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    surface: AppColors.sheet,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.muted,
    outlineVariant: AppColors.line,
    surfaceTint: Colors.transparent,
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sheet,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle:
          TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: const BorderSide(color: AppColors.line),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.background,
      titleTextStyle:
          TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationTheme(
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.tileEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.sheet,
      elevation: 0,
      height: 68,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
          ? const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w600)
          : const TextStyle(fontSize: 12, color: AppColors.muted)),
    ),
  );
}
