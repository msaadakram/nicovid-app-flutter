import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.downloadService,
  });

  final PreferencesService preferences;
  final DownloadService downloadService;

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
        return 'FHD 1080p';
      case '720':
        return 'HD 720p';
      case '480':
        return 'SD 480p';
      default:
        return 'Best Quality (if available)';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          _toolbar(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _heroCard(),
                const SizedBox(height: 18),
                const _SectionLabel(AppStrings.sectionDownloadStorage),
                _card([
                  _switchRow(
                    icon: Icons.download_rounded,
                    iconColor: AppColors.emeraldAccent,
                    iconBackground: const Color(0xFFECFDF5),
                    iconBorder: const Color(0xFFD1FAE5),
                    title: AppStrings.settingAutoDownload,
                    subtitle: AppStrings.settingAutoDownloadDesc,
                    value: widget.preferences.autoDownload,
                    onChanged: (value) =>
                        widget.preferences.setAutoDownload(value),
                  ),
                  _row(
                    icon: Icons.high_quality_rounded,
                    iconColor: const Color(0xFF2563EB),
                    iconBackground: const Color(0xFFEFF6FF),
                    iconBorder: const Color(0xFFDBEAFE),
                    title: AppStrings.settingDefaultQuality,
                    subtitle: _qualityLabel(
                      widget.preferences.defaultQualityId,
                    ),
                    onTap: () => _pickQuality(context),
                  ),
                  _row(
                    icon: Icons.folder_rounded,
                    iconColor: AppColors.pinkAccent,
                    iconBackground: const Color(0xFFFDF2F8),
                    iconBorder: const Color(0xFFFCE7F3),
                    title: AppStrings.settingStorageFolder,
                    subtitle: AppStrings.settingsDefaultPath,
                  ),
                  _row(
                    icon: Icons.delete_outline_rounded,
                    iconColor: AppColors.redDanger,
                    iconBackground: const Color(0xFFFEE2E2),
                    iconBorder: const Color(0xFFFECACA),
                    title: AppStrings.settingClearCache,
                    subtitle: '0.0 MB',
                    trailing: TextButton(
                      onPressed: () => _toast('Cache cleared'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.redDanger,
                      ),
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 18),
                const _SectionLabel(AppStrings.sectionSupportAbout),
                _card([
                  _row(
                    icon: Icons.system_update_rounded,
                    iconColor: const Color(0xFF2563EB),
                    iconBackground: const Color(0xFFEFF6FF),
                    iconBorder: const Color(0xFFDBEAFE),
                    title: AppStrings.checkForUpdates,
                    onTap: () => _toast('You are running the latest version'),
                  ),
                  _row(
                    icon: Icons.star_rounded,
                    iconColor: const Color(0xFFEAB308),
                    iconBackground: const Color(0xFFFEF3C7),
                    iconBorder: const Color(0xFFFDE68A),
                    title: AppStrings.rateAppName,
                    onTap: () => _toast('Thanks for your feedback!'),
                  ),
                  _row(
                    icon: Icons.share_rounded,
                    iconColor: const Color(0xFF2563EB),
                    iconBackground: const Color(0xFFEFF6FF),
                    iconBorder: const Color(0xFFDBEAFE),
                    title: AppStrings.shareAppName,
                    onTap: () => _toast('Share link copied'),
                  ),
                  _row(
                    icon: Icons.privacy_tip_rounded,
                    iconColor: AppColors.emeraldAccent,
                    iconBackground: const Color(0xFFECFDF5),
                    iconBorder: const Color(0xFFD1FAE5),
                    title: AppStrings.privacyPolicy,
                    onTap: () => _toast('Privacy policy opened'),
                  ),
                  _row(
                    icon: Icons.feedback_rounded,
                    iconColor: AppColors.pinkAccent,
                    iconBackground: const Color(0xFFFDF2F8),
                    iconBorder: const Color(0xFFFCE7F3),
                    title: 'Feedback',
                    onTap: () => _toast('Send us your feedback'),
                  ),
                  _row(
                    icon: Icons.apps_rounded,
                    iconColor: AppColors.purpleAccent,
                    iconBackground: AppColors.white,
                    iconBorder: AppColors.cardBorder,
                    title: AppStrings.moreAppName,
                    onTap: () => _toast('More apps coming soon'),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded,
                  size: 20, color: AppColors.textColor),
            ),
          ),
          const Expanded(
            child: Text(
              AppStrings.settings,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textColor,
              ),
            ),
          ),
          const SizedBox(width: 38),
        ],
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x33FFFFFF)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E1346),
            Color(0xFF2A1654),
            AppColors.colorPrimary,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0x80FFFFFF),
                    width: 2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFF6E00),
                          Color(0xFFFF2E78),
                          Color(0xFFFF007A),
                        ],
                      ),
                    ),
                    child: const Icon(Icons.smart_display_rounded,
                        color: Colors.white, size: 30),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Niconico Video Downloader',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 1.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF59E0B), Color(0xFFEAB308)],
                            ),
                          ),
                          child: const Text(
                            'OFFICIAL',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tagOfficialText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Fast & HD Niconico Downloader',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.vipPurpleLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: const Color(0x40FFFFFF)),
                      ),
                      child: const Text(
                        AppStrings.appVersion,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: const Color(0x33FFFFFF)),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: Text(
                  '⚡ Fast Engine',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              _Dot(),
              Expanded(
                child: Text(
                  '💎 FULL HD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.goldBright,
                  ),
                ),
              ),
              _Dot(),
              Expanded(
                child: Text(
                  '🔒 Secure',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    final rows = <Widget>[];
    for (var index = 0; index < children.length; index++) {
      if (index > 0) {
        rows.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1),
          ),
        );
      }
      rows.add(children[index]);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: rows),
    );
  }

  Widget _row({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required Color iconBorder,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: iconBorder),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textColorLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
            if (trailing == null && onTap != null)
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppColors.grey),
          ],
        ),
      ),
    );
  }

  Widget _switchRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required Color iconBorder,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: iconBorder),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.colorPrimary,
            activeTrackColor: AppColors.colorTrackSelector,
          ),
        ],
      ),
    );
  }

  Future<void> _pickQuality(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            for (final quality in _qualities)
              ListTile(
                title: Text(
                  _qualityLabel(quality),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: quality == widget.preferences.defaultQualityId
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.colorPrimary)
                    : null,
                onTap: () => Navigator.pop(context, quality),
              ),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
    );
  }
}
