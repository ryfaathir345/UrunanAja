import 'package:flutter/material.dart';

/// Design tokens warna UrunanAja berdasarkan Figma v4 & DEC-012 (Clean Flat Crisp Slate)
abstract final class AppColors {
  // Brand / Primary
  static const Color primary = Color(0xFF0D9488); // Primary Teal
  static const Color primaryDark = Color(0xFF0F766E);
  static const Color primaryContainer = Color(0xFFCCF2ED);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Surface & Neutral
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0); // 1px / 1.5px flat border

  // Text & Content
  static const Color onSurface = Color(0xFF0F172A); // Slate 900
  static const Color onSurfaceVariant = Color(0xFF64748B); // Slate 500

  // Semantic: Success (Lunas / Selesai)
  static const Color success = Color(0xFF10B981);
  static const Color successContainer = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);
  static const Color onSuccess = Color(0xFF047857);

  // Semantic: Warning (Menunggu Konfirmasi / Menunggu)
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color onWarning = Color(0xFFB45309);

  // Semantic: Error (Belum Bayar / Destruktif)
  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);
  static const Color onError = Color(0xFFB91C1C);

  // Semantic: Info
  static const Color info = Color(0xFF245B9A);

  // Dark-Surface Hero Tokens (Figma v4 / DESIGN.md)
  static const Color darkHighlightTeal = Color(0xFF2BD4BF);
  static const Color darkSubtitle = Color(0xFFB3BFD9);
}
