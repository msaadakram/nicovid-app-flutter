import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/preferences_service.dart';

class VipScreen extends StatefulWidget {
  const VipScreen({super.key, required this.preferences});

  final PreferencesService preferences;

  @override
  State<VipScreen> createState() => _VipScreenState();
}

class _VipScreenState extends State<VipScreen> {
  String _selectedPlan = 'yearly';

  static const Map<String, List<_Plan>> _plans = {
    'yearly': [
      _Plan('Yearly', '\$29.99 / Year', '3-DAY FREE TRIAL', true),
    ],
    'monthly': [
      _Plan('Monthly', '\$7.99 / Month', 'Standard billing', false),
    ],
    'weekly': [
      _Plan('Weekly', '\$2.99 / Week', 'Flexible weekly access', false),
    ],
  };

  int get _trialDays => _selectedPlan == 'yearly' ? 365 : 30;

  @override
  Widget build(BuildContext context) {
    final vipActive = widget.preferences.vipActive;
    final plan = _plans[_selectedPlan]!.first;
    return Scaffold(
      backgroundColor: const Color(0xFF12082C),
      body: Column(
        children: [
          _toolbar(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
              children: [
                const SizedBox(height: 2),
                const Icon(Icons.workspace_premium_rounded,
                    size: 80, color: AppColors.goldBright),
                const SizedBox(height: 6),
                const Text(
                  AppStrings.vipHeroTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Enjoy zero ads, batch downloads, and\nunlimited premium tools with NicoVid VIP.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.vipPurpleLight,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                if (vipActive)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF818CF8), width: 1.5),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF2E1065),
                          Color(0xFF3B1C7E),
                          Color(0xFF4338CA),
                        ],
                      ),
                    ),
                    child: const Text(
                      AppStrings.vipStatusActive,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldBright,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                _privilegesCard(),
                const SizedBox(height: 10),
                const Text(
                  AppStrings.vipChoosePlan,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in _plans.entries) ...[
                  _PlanCard(
                    plan: entry.value.first,
                    selected: _selectedPlan == entry.key,
                    onTap: () => setState(() => _selectedPlan = entry.key),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          _bottomBar(plan),
        ],
      ),
    );
  }

  Widget _toolbar() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF2B1A5C),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF4C358A)),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded,
                  size: 16, color: Colors.white),
            ),
          ),
          const Expanded(
            child: Text(
              AppStrings.vipToolbarTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _toast('No active subscriptions found'),
            child: const Text(
              AppStrings.vipRestorePurchases,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.goldBright,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _privilegesCard() {
    const features = [
      (
        'Ad-free Experience',
        'No banners, interstitials, or reward popups.',
        Icons.block_rounded,
        Color(0xFFFFE4E6),
        AppColors.pinkAccent,
      ),
      (
        'Premium Actions',
        'Use premium tools without watching ads.',
        Icons.speed_rounded,
        Color(0xFFFEF3C7),
        Color(0xFFEAB308),
      ),
      (
        '1-Tap MP3 audio extraction',
        'Convert any video to high-quality MP3.',
        Icons.graphic_eq_rounded,
        Color(0xFFEDE9FE),
        AppColors.purpleAccent,
      ),
      (
        'One-Tap Ringtone & Wallpaper Setup',
        'Set wallpapers and phone ringtones in 1 tap.',
        Icons.notifications_active_rounded,
        Color(0xFFFFEDD5),
        Color(0xFFF97316),
      ),
      (
        'Batch Download Watchlists',
        'Download whole watchlists at once.',
        Icons.inventory_2_rounded,
        Color(0xFFFCE7F3),
        AppColors.pinkAccent,
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6366F1),
                  Color(0xFF4338CA),
                  Color(0xFF312E81),
                ],
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.workspace_premium_rounded,
                    size: 12, color: Colors.white),
                SizedBox(width: 4),
                Text(
                  'PREMIUM PRIVILEGES',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final feature in features)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: feature.$4,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(feature.$3, size: 16, color: feature.$5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature.$1,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textColor,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          feature.$2,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textColorLight,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar(_Plan plan) {
    final vipActive = widget.preferences.vipActive;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      color: AppColors.vipBottomBarBg,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: vipActive
                  ? null
                  : () async {
                      await widget.preferences
                          .activateVip(days: _trialDays);
                      if (!context.mounted) return;
                      setState(() {});
                      _toast('🎉 Welcome to VIP! All features unlocked.');
                    },
              borderRadius: BorderRadius.circular(30),
              child: Container(
                height: 44,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF6E00),
                      Color(0xFFFF2E78),
                      Color(0xFFFF007A),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      vipActive
                          ? AppStrings.vipStatusActive
                          : _selectedPlan == 'yearly'
                              ? AppStrings.vipBtnStartTrial
                              : AppStrings.vipSubscribeNow,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Color(0x33FFFFFF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chevron_right_rounded,
                          size: 11, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '🔒 Google Play Secure Checkout',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.vipPurpleLight,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Subscriptions renew automatically unless canceled. Cancel anytime in Google Play.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _toast('Terms of Service'),
                  child: const Text(
                    AppStrings.vipTermsOfService,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.vipPurpleLight,
                    ),
                  ),
                ),
                const Text(
                  '•',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                TextButton(
                  onPressed: () => _toast('Privacy Policy'),
                  child: const Text(
                    AppStrings.vipPrivacyPolicy,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.vipPurpleLight,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Plan {
  const _Plan(this.title, this.price, this.subtitle, this.popular);

  final String title;
  final String price;
  final String subtitle;
  final bool popular;
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final _Plan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFFDF7) : AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.goldPrimary : AppColors.cardBorder,
            width: selected ? 2 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: selected ? AppColors.goldPrimary : AppColors.grey,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    plan.subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: plan.popular
                          ? const Color(0xFFF97316)
                          : AppColors.textColorLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        plan.price,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (plan.popular)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B00), Color(0xFFFF007A)],
                  ),
                ),
                child: const Text(
                  'BEST VALUE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: selected ? AppColors.goldPrimary : AppColors.grey,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
