import 'package:flutter/material.dart';

/// NicoVid design tokens — the "NicoSave" editorial system.
///
/// Warm off-white canvas, near-black forest as the conversion surface, and a
/// single confident lime accent for actions and progress. Display serif
/// (Fraunces) for editorial headlines, Plus Jakarta Sans for UI.
class AppColors {
  const AppColors._();

  // ── Canvas & surfaces ──────────────────────
  static const Color bg = Color(0xFFF4F6F3);
  static const Color white = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFEDEFEA);
  static const Color sage = Color(0xFFE5EBDD);
  static const Color sageDeep = Color(0xFFD8DFCE);
  static const Color greyLight = Color(0xFFE9EBE6);
  static const Color divider = Color(0xFFE7EAE4);
  static const Color border = Color(0xFFE3E6DF);
  static const Color cardBorder = Color(0xFFE3E6DF);
  static const Color outline = Color(0xFFCFCFC4);
  static const Color grey = Color(0xFFB9BDB0);

  // ── Forest (brand dark) ────────────────────
  static const Color forest = Color(0xFF182B27);
  static const Color forestDeep = Color(0xFF11201C);
  static const Color forestSoft = Color(0xFF2E443C);
  static const Color forestRaised = Color(0xFF2C4038);
  static const Color forestMist = Color(0xFF3A5046);
  static const Color ink = Color(0xFF14201B);
  static const Color inkElevated = Color(0xFF1B2E28);
  static const Color inkSoft = Color(0xFF24382F);

  // ── Lime accent ────────────────────────────
  static const Color lime = Color(0xFFD2F382);
  static const Color limeBright = Color(0xFFDCFF8E);
  static const Color limeDeep = Color(0xFFAFDA4F);
  static const Color limeDark = Color(0xFF7E9E3A);

  // ── Text ───────────────────────────────────
  static const Color textColor = Color(0xFF141F1A);
  static const Color textColorLight = Color(0xFF5F6E63);
  static const Color textMuted = Color(0xFF8B988C);
  static const Color darkGreyBlue = Color(0xFF23312B);
  static const Color darkGrey = Color(0xFF37443D);

  // ── Legacy brand aliases (mapped) ──────────
  static const Color colorPrimary = forest;
  static const Color colorPrimaryDark = forestDeep;
  static const Color colorPrimarySoft = sage;
  static const Color colorPrimaryLight = forestMist;
  static const Color colorTrackSelector = sage;

  static const Color heroGradientStart = Color(0xFF1E332E);
  static const Color heroGradientEnd = forestDeep;

  // ── Gold (premium cue, retained) ───────────
  static const Color goldPrimary = Color(0xFFE7B93C);
  static const Color goldBright = Color(0xFFFFE066);
  static const Color goldSoftBg = Color(0xFFFBF6DE);
  static const Color goldSoftBorder = Color(0xFFEFE2A0);
  static const Color tagOfficialText = Color(0xFF231F05);

  // ── Semantics / status ─────────────────────
  static const Color nicoPink = Color(0xFFBE3B5B);
  static const Color nicoPinkDark = Color(0xFF9D2B48);
  static const Color nicoBlue = Color(0xFF3E6D9C);
  static const Color nicoBlueDark = Color(0xFF2E5578);
  static const Color nicoGreen = Color(0xFF2F6B4E);
  static const Color nicoGreenDark = Color(0xFF24503A);
  static const Color pinkAccent = Color(0xFFBE3B5B);
  static const Color pinkSoftBorder = Color(0xFFEDCBD4);
  static const Color pinkSoftBg = Color(0xFFFBF0F2);
  static const Color pinkSoftBgAlt = Color(0xFFF6E3E8);
  static const Color purpleAccent = Color(0xFF5E4E8F);
  static const Color purpleSoftBg = Color(0xFFEFECF6);
  static const Color orangeAccent = Color(0xFFC46A2B);
  static const Color emeraldAccent = Color(0xFF2F6B4E);
  static const Color tealAccent = Color(0xFF2E6E62);

  static const Color red = Color(0xFFD84B3F);
  static const Color redDanger = Color(0xFFC0392B);
  static const Color redSoftBg = Color(0xFFFBEDEA);
  static const Color redSoftBorder = Color(0xFFF3C8C1);

  static const Color greenSoftBg = Color(0xFFE7F0E2);
  static const Color greenSoftBorder = Color(0xFFCFE0C6);
  static const Color blueSoftBg = Color(0xFFE9EEF5);
  static const Color blueSoftBorder = Color(0xFFCBD6E4);
  static const Color yellowSoftBg = Color(0xFFFBF6DE);
  static const Color yellowSoftBorder = Color(0xFFEDE3AE);

  // ── Rewards (legacy indigo, retinted to forest/lime) ──
  static const Color rewardsIndigo = Color(0xFF2F6B4E);
  static const Color rewardsIndigoDark = Color(0xFF24503A);
  static const Color rewardsPurpleLight = Color(0xFFE5EBDD);
  static const Color rewardsPurpleAccent = Color(0xFFB9C8AA);
  static const Color rewardsPurpleSoft = Color(0xFFCFD8C2);
  static const Color rewardsTextDark = Color(0xFF14201B);
  static const Color rewardsTeal = Color(0xFF2E6E62);

  static const Color vipPurpleLight = Color(0xFFD8D2EA);
  static const Color vipIndigo = Color(0xFFA9A1CD);
  static const Color vipBottomBarBg = Color(0xE611201C);

  // ── Gradients ──────────────────────────────
  static const Color buttonGradientStart = Color(0xFF3E5C4F);
  static const Color buttonGradientCenter = Color(0xFF2E443C);
  static const Color buttonGradientEnd = Color(0xFF182B27);

  static const Color goldGradientStart = Color(0xFFE7B93C);
  static const Color goldGradientCenter = Color(0xFFF0C754);
  static const Color goldGradientEnd = Color(0xFFD9A62E);

  // ── Shadows ────────────────────────────────
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x140F1714),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x120F1714),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];
  static const List<BoxShadow> chipShadow = [
    BoxShadow(
      color: Color(0x160F1714),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  // ── Overlays ───────────────────────────────
  static const Color overlayBlack60 = Color(0x99000000);
  static const Color overlayBlack45 = Color(0x73000000);
  static const Color overlayBlack55 = Color(0x8C000000);
}
