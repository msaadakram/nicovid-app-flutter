import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
import 'rewards_screen.dart';
import 'vip_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.downloadService,
    this.scrollController,
  });

  final PreferencesService preferences;
  final DownloadService downloadService;
  final ScrollController? scrollController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const List<String> _qualities = [
    'best',
    '1080',
    '720',
    '480',
  ];

  static String _qualityLabel(String id) {
    switch (id) {
      case '1080':
        return 'FHD 1080p · MP4';
      case '720':
        return 'HD 720p · MP4';
      case '480':
        return 'SD 480p · MP4';
      default:
        return 'Best quality available';
    }
  }

  int get _usedMb => widget.downloadService.history
      .fold<int>(0, (sum, item) => sum + item.sizeBytes) ~/
      (1024 * 1024);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildHeader(),
            _buildAccountCard(),
            _sectionLabel(AppStrings.settingsDownloadDefaults),
            _card([
              _chevronRow(
                icon: Icons.high_quality_rounded,
                title: AppStrings.settingDefaultQuality,
                subtitle: _qualityLabel(widget.preferences.defaultQualityId),
                onTap: () => _pickQuality(context),
              ),
              _chevronRow(
                icon: Icons.music_note_rounded,
                title: 'Audio quality',
                subtitle: '192 kbps · M4A',
              ),
              _switchRow(
                icon: Icons.wifi_rounded,
                title: 'Wi-Fi only',
                subtitle: 'Pause on mobile data',
                value: widget.preferences.autoDownload,
                onChanged: (value) =>
                    widget.preferences.setAutoDownload(value),
              ),
            ]),
            _sectionLabel(AppStrings.settingsTranscripts),
            _card([
              _chevronRow(
                icon: Icons.translate_rounded,
                title: 'Source language',
                subtitle: 'Auto-detect',
                onTap: () => _toast('Language auto-detection is on'),
              ),
              _switchRow(
                icon: Icons.schedule_rounded,
                title: 'Include timestamps',
                subtitle: 'Keep [mm:ss] markers in TXT export',
                value: true,
                onChanged: (_) {},
              ),
            ]),
            _sectionLabel(AppStrings.settingsStorageDevice),
            _card([
              _chevronRow(
                icon: Icons.folder_rounded,
                title: AppStrings.downloadsPathTitle,
                subtitle:
                    '$_usedMb MB used · 18.4 GB available',
                onTap: () => _toast(AppStrings.settingsDefaultPath),
              ),
              _storageBar(),
            ]),
            _sectionLabel('PREMIUM'),
            _card([
              _chevronRow(
                icon: Icons.workspace_premium_rounded,
                iconColor: AppColors.goldPrimary,
                iconBackground: AppColors.goldSoftBg,
                title: AppStrings.goPremium,
                subtitle: 'Batch downloads, no ads, more',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => VipScreen(preferences: widget.preferences),
                  ),
                ),
              ),
              _chevronRow(
                icon: Icons.card_giftcard_rounded,
                iconColor: AppColors.forest,
                iconBackground: AppColors.sage,
                title: AppStrings.rewardsTitle,
                subtitle: 'Earn ad-free time with tasks',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        RewardsScreen(preferences: widget.preferences),
                  ),
                ),
              ),
            ]),
            _sectionLabel('SUPPORT & ABOUT'),
            _card([
              _chevronRow(
                icon: Icons.star_rounded,
                iconColor: AppColors.goldPrimary,
                iconBackground: AppColors.goldSoftBg,
                title: AppStrings.rateAppName,
                onTap: () => _toast('Thanks for the support!'),
              ),
              _chevronRow(
                icon: Icons.share_rounded,
                title: AppStrings.shareAppName,
                onTap: () => _toast('Share link copied'),
              ),
              _chevronRow(
                icon: Icons.privacy_tip_rounded,
                title: AppStrings.privacyPolicy,
                onTap: () => _toast('Privacy policy is available in the app'),
              ),
              _chevronRow(
                icon: Icons.feedback_rounded,
                title: 'Feedback',
                onTap: () => _toast('Send us your feedback'),
              ),
            ]),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _toast(AppStrings.privacyPolicy),
                  child: Text(
                    AppStrings.privacyTerms,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                TextButton(
                  onPressed: () => _toast('Email msaadakram786@gmail.com'),
                  child: Text(
                    AppStrings.helpSupport,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                AppStrings.appVersion,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Text(
        'Settings',
        style: TextStyle(
          fontSize: 27,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildAccountCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: const BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        child: const Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Niconico',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Public videos · No account connected',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFC3D2C7),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.smart_display_rounded, color: AppColors.lime, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _storageBar() {
    final used = (_usedMb / 18432.0).clamp(0.02, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: used,
          minHeight: 4,
          backgroundColor: AppColors.sageDeep,
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.forest),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
      rows.add(children[i]);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        child: Column(children: rows),
      ),
    );
  }

  Widget _chevronRow({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    Color? iconBackground,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBackground ?? AppColors.sage,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon,
                  size: 19, color: iconColor ?? AppColors.forest),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.15,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textColorLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: AppColors.grey),
          ],
        ),
      ),
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 19, color: AppColors.forest),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.15,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textColorLight,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Future<void> _pickQuality(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            for (final quality in _qualities)
              ListTile(
                title: Text(
                  _qualityLabel(quality),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: quality == widget.preferences.defaultQualityId
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.forest)
                    : null,
                onTap: () => Navigator.pop(context, quality),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    await widget.preferences.setDefaultQuality(selected);
    if (mounted) setState(() {});
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
