import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand Primary & Teal Accents (Figma: #0F766E)
  static const Color primary = Color(0xFF0F766E); // Deep Emerald Teal
  static const Color primaryDark = Color(0xFF0D5F58); // Dark Forest Teal
  static const Color primaryLight = Color(0xFF14B8A6); // Bright Teal Accent
  static const Color primaryBgTint = Color(0xFFF0FDFA); // Teal 50 Soft Surface
  static const Color primarySurface = Color(
    0xFFF0FDFA,
  ); // Soft Accent Background
  static const Color primaryAccentPill = Color(0xFFCCFBF1); // Pill/Border Teal

  // Background & Surfaces (Figma: #F8FAFC, #FFFFFF)
  static const Color background = Color(0xFFF8FAFC); // Slate 50
  static const Color surface = Colors.white;
  static const Color cardBg = Colors.white;

  // Typography & Content (Figma: #0F172A, #334155, #64748B)
  static const Color textHeadline = Color(0xFF0F172A); // Slate 900
  static const Color textNavy = Color(0xFF0B1C30); // Deep Navy/Slate
  static const Color textBody = Color(0xFF334155); // Slate 700
  static const Color textSecondary = Color(0xFF64748B); // Slate 500
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
  static const Color textPlaceholder = Color(0xFF94A3B8); // Slate 400

  // Borders & Dividers (Figma: #E2E8F0, #F1F5F9)
  static const Color borderLight = Color(0xFFE2E8F0); // Slate 200
  static const Color borderSubtle = Color(0xFFF1F5F9); // Slate 100

  // Status & Badges
  static const Color success = Color(0xFF059669); // Emerald 600
  static const Color successLight = Color(0xFFECFDF5); // Emerald 50
  static const Color warning = Color(0xFFD97706); // Amber 600
  static const Color warningLight = Color(0xFFFFFBEB); // Amber 50
  static const Color error = Color(0xFFDC2626); // Red 600
  static const Color errorLight = Color(0xFFFEF2F2); // Red 50
  static const Color info = Color(0xFF0284C7); // Sky 600
  static const Color infoLight = Color(0xFFF0F9FF); // Sky 50
}
