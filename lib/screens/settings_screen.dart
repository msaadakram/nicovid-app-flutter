import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';

const _privacyUrl = 'https://nicovid-app-policy.pages.dev/privacy';
const _feedbackEmail = 'msaadakram786@gmail.com';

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
  static const List<String> _qualities = ['best', '1080', '720', '480'];

  static String _qualityLabel(String id) {
    switch (id) {
      case '1080':
        return 'FHD 1080p · MP4';
      case '720':
        return 'HD 720p · MP4';
      case '480':
        return 'SD 480p · MP4';
      default:
        return AppStrings.qualityBestAvailable;
    }
  }

  int get _usedMb =>
      widget.downloadService.history.fold<int>(
        0,
        (sum, item) => sum + item.sizeBytes,
      ) ~/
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
            _sectionLabel(AppStrings.sectionLanguage),
            _card([
              _chevronRow(
                icon: Icons.language_rounded,
                title: AppStrings.appLanguage,
                subtitle: widget.preferences.appLanguage.nativeName,
                onTap: () => _pickAppLanguage(context),
              ),
            ]),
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
                title: AppStrings.audioQuality,
                subtitle:
                    '${widget.preferences.audioQuality} kbps · ${widget.preferences.audioFormat.toUpperCase()}',
                onTap: () => _pickAudioQuality(context),
              ),
              _switchRow(
                icon: Icons.auto_awesome_rounded,
                title: AppStrings.settingAutoDownload,
                subtitle: AppStrings.autoDownloadOnPaste,
                value: widget.preferences.autoDownload,
                onChanged: (value) => widget.preferences.setAutoDownload(value),
              ),
            ]),
            _sectionLabel(AppStrings.settingsTranscripts),
            _card([
              _chevronRow(
                icon: Icons.translate_rounded,
                title: AppStrings.sourceLanguage,
                subtitle: widget.preferences.transcriptLanguage == 'en'
                    ? AppStrings.languageEnglish
                    : AppStrings.languageJapanese,
                onTap: () => _pickLanguage(context),
              ),
            ]),
            _sectionLabel(AppStrings.settingsStorageDevice),
            _card([
              _chevronRow(
                icon: Icons.folder_rounded,
                title: AppStrings.downloadsPathTitle,
                subtitle: AppStrings.usedByNicoVid(_usedMb),
                onTap: () => _toast(AppStrings.settingsDefaultPath),
              ),
              _switchRow(
                icon: Icons.save_alt_rounded,
                title: AppStrings.saveToDeviceTitle,
                subtitle: AppStrings.saveToDeviceDesc,
                value: widget.preferences.autoSaveToDevice,
                onChanged: (value) =>
                    widget.preferences.setAutoSaveToDevice(value),
              ),
            ]),
            _sectionLabel(AppStrings.sectionSupportAbout),
            _card([
              _chevronRow(
                icon: Icons.share_rounded,
                title: AppStrings.shareAppName,
                onTap: () => _share(context),
              ),
              _chevronRow(
                icon: Icons.privacy_tip_rounded,
                title: AppStrings.privacyPolicy,
                onTap: () => _openUrl(context, _privacyUrl),
              ),
              _chevronRow(
                icon: Icons.feedback_rounded,
                title: AppStrings.feedback,
                onTap: () => _openUrl(context, 'mailto:$_feedbackEmail'),
              ),
            ]),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _openUrl(context, _privacyUrl),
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
                  onPressed: () => _openUrl(context, 'mailto:$_feedbackEmail'),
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
            Center(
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Text(
        AppStrings.settings,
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
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppStrings.platformNiconico,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    AppStrings.noAccountConnected,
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

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: AppStrings.labelLetterSpacing(1.6),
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
              child: Icon(icon, size: 19, color: iconColor ?? AppColors.forest),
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
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.grey,
            ),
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
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    await SharePlus.instance.share(ShareParams(text: AppStrings.shareText));
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(AppStrings.openUrl(url))));
      }
    }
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
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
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

  Future<void> _pickAudioQuality(BuildContext context) async {
    const options = ['128', '192', '256', '320'];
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
            Text(
              AppStrings.audioBitrate,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final quality in options)
              ListTile(
                title: Text('$quality kbps'),
                trailing: quality == widget.preferences.audioQuality
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
                    : null,
                onTap: () => Navigator.pop(context, quality),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    await widget.preferences.setAudioQuality(selected);
    if (mounted) setState(() {});
  }

  Future<void> _pickLanguage(BuildContext context) async {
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
            Text(
              AppStrings.spokenLanguage,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final entry in [
              ('ja', AppStrings.languageJapanese),
              ('en', AppStrings.languageEnglish),
            ])
              ListTile(
                title: Text(entry.$2),
                trailing: entry.$1 == widget.preferences.transcriptLanguage
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
                    : null,
                onTap: () => Navigator.pop(context, entry.$1),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    await widget.preferences.setTranscriptLanguage(selected);
    if (mounted) setState(() {});
  }

  Future<void> _pickAppLanguage(BuildContext context) async {
    final selected = await showModalBottomSheet<AppLanguage>(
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
            Text(
              AppStrings.appLanguage,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final language in AppLanguage.values)
              ListTile(
                title: Text(language.nativeName),
                subtitle: Text(
                  language == AppLanguage.japanese
                      ? AppStrings.continueInJapanese
                      : AppStrings.continueInEnglish,
                ),
                trailing: language == widget.preferences.appLanguage
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
                    : null,
                onTap: () => Navigator.pop(context, language),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    await widget.preferences.setAppLanguage(selected);
    if (mounted) setState(() {});
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
