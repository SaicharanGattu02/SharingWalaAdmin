import 'package:flutter/material.dart';

class AppColors {
  // Interactive colour for buttons, links, focus, selection.
  // A calm indigo reads clearly on white and keeps text legible; the
  // brand yellow is kept only for the logo mark (see [brand]).
  static const Color primary = Color(0xFF4F46E5);       // Indigo 600
  static const Color primaryLight = Color(0xFFC7D2FE);  // Indigo 200
  static const Color primaryDark = Color(0xFF4338CA);   // Indigo 700
  static const Color primarySoft = Color(0xFFEEF2FF);   // Indigo 50 (selected backgrounds)
  static const Color accent = Color(0xFF6366F1);        // Indigo 500

  // SharingWala brand yellow: logo / brand mark only, never for UI chrome.
  static const Color brand = Color(0xFFF9CF09);
  static const Color secondyellow = brand;

  // Surface & Background Colors (Modern Slate & Crisp White)
  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightDivider = Color(0xFFF1F5F9);

  // Dark Theme / Admin Dark Mode Colors
  static const Color darkBg = Color(0xFF0F172A);         // Deep Slate 900
  static const Color darkSurface = Color(0xFF1E293B);    // Slate 800
  static const Color darkCard = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);     // Slate 700
  static const Color darkDivider = Color(0xFF1E293B);

  // Typography
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFFF8FAFC);
  static const Color textLightMuted = Color(0xFF94A3B8);
  static const Color unselect = Color(0xFF6B7280);

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);       // Emerald
  static const Color successBg = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);       // Amber
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);         // Rose/Red
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color info = Color(0xFF3B82F6);          // Blue
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color purpleBg = Color(0xFFF5F3FF);

  // Sidebar Specific
  static const Color sidebarDark = Color(0xFF0F172A);
  static const Color sidebarHover = Color(0xFF1E293B);
  static const Color sidebarActive = Color(0xFF1E293B);
}
