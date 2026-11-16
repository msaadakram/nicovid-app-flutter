import 'package:flutter/material.dart';

/// NicoVid design tokens — modern brand palette.
///
/// Brand: violet primary, deep "ink" hero surfaces, violet-soft tinted
/// containers, gold gradient reserved for premium accents. Neutrals are cool
/// slate (#0F172A family) on a whisper-tinted background (#F6F7FB).
class AppColors {
  const AppColors._();

  // ── Brand ──────────────────────────────────
  static const Color colorPrimary = Color(0xFF7C3AED);
  static const Color colorPrimaryDark = Color(0xFF5B21B6);
  static const Color colorPrimarySoft = Color(0xFFEDE9FE);
  static const Color colorPrimaryLight = Color(0xFFA78BFA);
  static const Color colorTrackSelector = Color(0xFFEDE9FE);

  // Deep brand surfaces for hero/premium areas.
  static const Color ink = Color(0xFF120A2A);
  static const Color inkElevated = Color(0xFF1E1346);
  static const Color inkSoft = Color(0xFF2E1B54);
  static const Color vipBottomBarBg = Color(0xE6120A2A);

  // ── Neutrals ───────────────────────────────
  static const Color bg = Color(0xFFF6F7FB);
  static const Color white = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFF1F2F7);
  static const Color greyLight = Color(0xFFF0F1F6);
  static const Color divider = Color(0xFFEDEFF5);
  static const Color border = Color(0xFFE7E8EF);
  static const Color cardBorder = Color(0xFFE7E8EF);
  static const Color outline = Color(0xFFD9DBE6);
  static const Color grey = Color(0xFFC9CCD9);

  static const Color textColor = Color(0xFF0F172A);
  static const Color textColorLight = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF8B93A7);
  static const Color darkGreyBlue = Color(0xFF1E293B);
  static const Color darkGrey = Color(0xFF334155);

  static const Color bottomNavActive = Color(0xFF7C3AED);
  static const Color bottomNavInactive = Color(0xFF8B93A7);

  // ── Accents ────────────────────────────────
  static const Color nicoPink = Color(0xFFBE185D);
  static const Color nicoPinkDark = Color(0xFF9D174D);
  static const Color nicoBlue = Color(0xFF1877F2);
  static const Color nicoBlueDark = Color(0xFF1D4ED8);
  static const Color nicoGreen = Color(0xFF047857);
  static const Color nicoGreenDark = Color(0xFF065F46);

  static const Color pinkAccent = Color(0xFFDB2777);
  static const Color pinkSoftBorder = Color(0xFFF5C8DA);
  static const Color purpleAccent = Color(0xFF7C3AED);
  static const Color purpleSoftBg = Color(0xFFEDE9FE);
  static const Color orangeAccent = Color(0xFFF97316);
  static const Color emeraldAccent = Color(0xFF059669);
  static const Color tealAccent = Color(0xFF0D9488);

  static const Color goldPrimary = Color(0xFFF59E0B);
  static const Color goldBright = Color(0xFFFDE047);
  static const Color goldSoftBg = Color(0xFFFFFBEB);
  static const Color goldSoftBorder = Color(0xFFFCD34D);
  static const Color tagOfficialText = Color(0xFF1E1346);

  static const Color vipPurpleLight = Color(0xFFC7B9FF);
  static const Color vipIndigo = Color(0xFF818CF8);

  // ── Status ─────────────────────────────────
  static const Color red = Color(0xFFEF4444);
  static const Color redDanger = Color(0xFFDC2626);
  static const Color redSoftBg = Color(0xFFFEF2F2);
  static const Color redSoftBorder = Color(0xFFFEE2E2);

  static const Color greenSoftBg = Color(0xFFECFDF5);
  static const Color greenSoftBorder = Color(0xFFD1FAE5);
  static const Color blueSoftBg = Color(0xFFEFF6FF);
  static const Color blueSoftBorder = Color(0xFFDBEAFE);
  static const Color yellowSoftBg = Color(0xFFFEF3C7);
  static const Color yellowSoftBorder = Color(0xFFFDE68A);
  static const Color pinkSoftBg = Color(0xFFFDF2F8);
  static const Color pinkSoftBgAlt = Color(0xFFFCE7F3);

  // ── Gradients ──────────────────────────────
  static const Color goldGradientStart = Color(0xFFF59E0B);
  static const Color goldGradientCenter = Color(0xFFFF7A00);
  static const Color goldGradientEnd = Color(0xFFC026D3);

  static const Color buttonGradientStart = Color(0xFF6D28D9);
  static const Color buttonGradientCenter = Color(0xFF9333EA);
  static const Color buttonGradientEnd = Color(0xFFC026D3);

  static const Color heroGradientStart = Color(0xFF6D28D9);
  static const Color heroGradientEnd = Color(0xFF120A2A);

  // ── Shadows ────────────────────────────────
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x0F0F172A),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x120F172A),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];
  static const List<BoxShadow> chipShadow = [
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 6,
      offset: Offset(0, 1),
    ),
  ];

  // ── Overlays ───────────────────────────────
  static const Color overlayBlack60 = Color(0x99000000);
  static const Color overlayBlack45 = Color(0x73000000);
  static const Color overlayBlack55 = Color(0x8C000000);

  // ── Rewards (Indigo family) ────────────────
  static const Color rewardsIndigo = Color(0xFF6366F1);
  static const Color rewardsIndigoDark = Color(0xFF4338CA);
  static const Color rewardsPurpleLight = Color(0xFFE0E7FF);
  static const Color rewardsPurpleAccent = Color(0xFFA5B4FC);
  static const Color rewardsPurpleSoft = Color(0xFFC4B5FD);
  static const Color rewardsTextDark = Color(0xFF1E1346);
  static const Color rewardsTeal = Color(0xFF0D9488);
}
