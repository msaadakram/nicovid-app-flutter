import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/preferences_service.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key, required this.preferences});

  final PreferencesService preferences;

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  Timer? _timer;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adFree = widget.preferences.adFreeRemaining;
    return Scaffold(
      backgroundColor: const Color(0xFF12082C),
      body: Column(
        children: [
          _toolbar(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
              children: [
                const SizedBox(height: 4),
                const Icon(Icons.card_giftcard_rounded,
                    size: 76, color: AppColors.goldBright),
                const Text(
                  AppStrings.rewardsHeroTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  AppStrings.rewardsHeroSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.vipPurpleLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (adFree > Duration.zero)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: const Color(0xFF818CF8), width: 1.5),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF2E1065),
                          Color(0xFF3B1C7E),
                          Color(0xFF4338CA),
                        ],
                      ),
                    ),
                    child: Text(
                      '👑 Ad-Free Active • ${_formatDuration(adFree)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldBright,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                _streakCard(),
                const SizedBox(height: 10),
                _taskCard(
                  tag: '▶ Daily claim: 0/2',
                  icon: Icons.play_arrow_rounded,
                  iconBackground: const Color(0xFFFEE2E2),
                  iconBorder: const Color(0xFFFECDD3),
                  iconColor: AppColors.red,
                  title: 'Watch Reward Ad',
                  subtitle: 'Ad-free time +5 minutes',
                  buttonLabel: 'Watch & Earn (+5m)',
                  onPressed: () => _grant(Duration(minutes: 5)),
                ),
                const SizedBox(height: 10),
                _taskCard(
                  tag: '▶ Daily claim: 0/1',
                  icon: Icons.star_rounded,
                  iconBackground: const Color(0xFFFEF9C3),
                  iconBorder: const Color(0xFFFEF08A),
                  iconColor: AppColors.goldPrimary,
                  title: 'Daily Bonus Reward Ad',
                  subtitle: 'Ad-free time +5 minutes',
                  buttonLabel: 'Watch Bonus Ad (+5m)',
                  onPressed: () => _grant(Duration(minutes: 5)),
                ),
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                        width: 36,
                        child: Divider(color: AppColors.rewardsIndigo)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'New rewards are on the way.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.rewardsPurpleAccent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(
                        width: 36,
                        child: Divider(color: AppColors.rewardsIndigo)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            padding: const EdgeInsets.all(7),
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
              AppStrings.rewardsTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }

  Widget _streakCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7C3AED),
                    Color(0xFF9333EA),
                    Color(0xFFC026D3),
                  ],
                ),
              ),
              child: Text(
                '🔥 Streak: $_streak/6 Days',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFE0B2)),
                ),
                child: const Icon(Icons.calendar_month_rounded,
                    size: 24, color: Color(0xFFF97316)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '6-Day Check-in Streak ($_streak/6)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.rewardsTextDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Check in 6 days in a row for +30m Ad-Free',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.rewardsIndigo,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var day = 1; day <= 6; day++)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: day == 6 ? 24 : 18,
                        height: day == 6 ? 24 : 18,
                        decoration: BoxDecoration(
                          color: day <= _streak
                              ? const Color(0xFFFFB300)
                              : const Color(0xFFE0E7FF),
                          shape: BoxShape.circle,
                        ),
                        child: day == 6
                            ? const Icon(Icons.card_giftcard_rounded,
                                size: 14, color: AppColors.rewardsIndigoDark)
                            : null,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Day $day',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: day == 6
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: day == 6
                              ? AppColors.rewardsIndigoDark
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton(
              onPressed: () {
                setState(() => _streak = (_streak + 1).clamp(0, 6));
                if (_streak == 6) {
                  _grant(Duration(minutes: 30));
                } else {
                  _toast('Checked in for day $_streak');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: Text(
                'Check In (Day ${_streak + 1}/6)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskCard({
    required String tag,
    required IconData icon,
    required Color iconBackground,
    required Color iconBorder,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7C3AED),
                    Color(0xFF9333EA),
                    Color(0xFFC026D3),
                  ],
                ),
              ),
              child: Text(
                tag,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                  border: Border.all(color: iconBorder),
                ),
                child: Icon(icon, size: 24, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.rewardsTextDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.rewardsIndigo,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: Text(
                buttonLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _grant(Duration duration) async {
    await widget.preferences.grantAdFree(duration);
    if (!mounted) return;
    setState(() {});
    _toast('+${duration.inMinutes}m ad-free unlocked');
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
