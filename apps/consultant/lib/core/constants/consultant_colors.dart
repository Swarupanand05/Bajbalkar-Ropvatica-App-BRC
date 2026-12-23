import 'package:flutter/material.dart';

/// Consultant app color palette — Navy Blue + Emerald + Harvest Gold
class ConsultantColors {
  // Primary Navy
  static const Color primary       = Color(0xFF1E3A5F); // Deep Navy Blue
  static const Color primaryDark   = Color(0xFF0F1F35);
  static const Color primaryLight  = Color(0xFF2E5B9E);

  // Accent Emerald (for live / active states)
  static const Color emerald       = Color(0xFF0F5A2B);
  static const Color emeraldLight  = Color(0xFF25D366);

  // Harvest Gold (badges, actions)
  static const Color gold          = Color(0xFFFFA000);
  static const Color goldLight     = Color(0xFFFFD54F);

  // Status colors
  static const Color statusOpen       = Color(0xFFEF4444); // Red
  static const Color statusAssigned   = Color(0xFFF59E0B); // Amber
  static const Color statusInProgress = Color(0xFF3B82F6); // Blue
  static const Color statusResolved   = Color(0xFF10B981); // Emerald
  static const Color statusClosed     = Color(0xFF6B7280); // Grey

  // Backgrounds
  static const Color backgroundLight  = Color(0xFFF0F4F8);
  static const Color surfaceLight     = Color(0xFFFFFFFF);
  static const Color backgroundDark   = Color(0xFF0D1B2A);
  static const Color surfaceDark      = Color(0xFF132238);

  // Text
  static const Color textPrimary      = Color(0xFF0F1F35);
  static const Color textSecondary    = Color(0xFF4A5568);
  static const Color textMuted        = Color(0xFF9CA3AF);

  // Borders
  static const Color border           = Color(0xFFE2E8F0);
  static const Color warningRed       = Color(0xFFEA4335);
}
