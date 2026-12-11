import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/nico_video.dart';
import '../models/media_platform.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
import '../widgets/quality_sheet.dart' show estimateQualitySize;

/// Full-screen "Download options" flow (mockup sheet): one screen with the
/// three modes — Video / Audio / Transcript — sharing one layout.
class DownloadOptionsScreen extends StatefulWidget {
  const DownloadOptionsScreen({
    super.key,
    required this.video,
    required this.qualities,
    required this.defaultQualityId,
    required this.preferences,
    required this.initialType,
    this.onTranscript,
  });

  final NicoVideoInfo video;
  final List<NicoQuality> qualities;
  final String defaultQualityId;
  final PreferencesService preferences;
  final DownloadType initialType;
  final VoidCallback? onTranscript;

  @override
  State<DownloadOptionsScreen> createState() => _DownloadOptionsScreenState();
}

enum _SaveMode { video, audio, transcript }

class _DownloadOptionsScreenState extends State<DownloadOptionsScreen> {
  late _SaveMode _mode;
  late String _selectedId;
  String _audioFormat = 'mp3';
  String _audioQuality = '192';

  bool get _audioOnly => MediaPlatforms.isAudioOnly(widget.video.platform);

  List<NicoQuality> get _usableQualities {
    final queue = widget.qualities.where((q) => q.isAvailable).toList();
    if (queue.isEmpty) return widget.qualities;
    return queue;
  }

  NicoQuality get _quality {
    final usable = _usableQualities;
    if (usable.isEmpty) {
      return NicoQuality(id: 'best', label: AppStrings.bestQuality);
    }
    return usable.firstWhere(
      (q) => q.id == _selectedId,
      orElse: () => usable.first,
    );
  }

  @override
  void initState() {
    super.initState();
    _mode = _audioOnly || widget.initialType == DownloadType.audio
        ? _SaveMode.audio
        : _SaveMode.video;
    _selectedId = widget.defaultQualityId;
    if (!_usableQualities.any((q) => q.id == _selectedId) &&
        _usableQualities.isNotEmpty) {
      _selectedId = _usableQualities.first.id;
    }
    _audioFormat = widget.preferences.audioFormat;
    _audioQuality = widget.preferences.audioQuality;
  }

  static String _qualityMeta(NicoQuality q) {
    final parts = <String>[
      'MP4',
      if (q.height != null) '${q.height}p',
      if (q.videoBitrate != null && q.videoBitrate! > 0)
        '${(q.videoBitrate! / 1000).round()} kbps',
    ];
    return parts.join(' · ');
  }

  static String _formatDuration(int seconds) {
    final d = Duration(seconds: seconds);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _subLine {
    final channel = widget.video.channelName.trim();
    final base = _formatDuration(widget.video.durationSeconds);
    return [
      if (channel.isNotEmpty) channel,
      base,
      AppStrings.publicVideo,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _foundCard(),
                    const SizedBox(height: 18),
                    Text(
                      AppStrings.whatWouldYouLikeToSave,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _modeRow(),
                    const SizedBox(height: 18),
                    Text(
                      AppStrings.downloadSettingsLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: AppStrings.labelLetterSpacing(1.6),
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_mode == _SaveMode.video) _videoSettings(),
                    if (_mode == _SaveMode.audio) _audioSettings(),
                    if (_mode == _SaveMode.transcript) _transcriptSettings(),
                    const SizedBox(height: 10),
                    _saveToRow(),
                    const SizedBox(height: 18),
                    _ctaButton(),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        _mode == _SaveMode.video
                            ? AppStrings.videoAndTranscriptSeparate
                            : _mode == _SaveMode.transcript
                            ? AppStrings.onlyTranscriptSaved
                            : AppStrings.audioOnlyNote,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          ),
          Expanded(
            child: Text(
              AppStrings.downloadOptionsTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _foundCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.niconicoVideoFound,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: AppStrings.labelLetterSpacing(1.5),
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.video.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              height: 1.18,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _subLine,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textColorLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeRow() {
    return Row(
      children: [
        if (!_audioOnly) ...[
          _ModeTile(
            icon: Icons.smart_display_rounded,
            label: AppStrings.ctrlVideo,
            selected: _mode == _SaveMode.video,
            onTap: () => setState(() => _mode = _SaveMode.video),
          ),
          const SizedBox(width: 10),
        ],
        _ModeTile(
          icon: Icons.music_note_rounded,
          label: AppStrings.ctrlAudio,
          selected: _mode == _SaveMode.audio,
          onTap: () => setState(() => _mode = _SaveMode.audio),
        ),
        const SizedBox(width: 10),
        _ModeTile(
          icon: Icons.article_rounded,
          label: AppStrings.ctrlTranscripts,
          selected: _mode == _SaveMode.transcript,
          onTap: () => setState(() => _mode = _SaveMode.transcript),
        ),
      ],
    );
  }

  Widget _videoSettings() {
    final q = _quality;
    return _SettingsCard(
      children: [
        _SettingsRow(
          title: AppStrings.videoQuality,
          subtitle:
              'MP4 · ${_qualityMeta(q)} · ${estimateQualitySize(q, widget.video.durationSeconds)}',
          trailing: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.forest,
            size: 22,
          ),
          onTap: _pickQuality,
        ),
      ],
    );
  }

  Widget _audioSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final format in const [
              'MP3',
              'M4A',
              'WAV',
              'FLAC',
              'AAC',
              'OPUS',
            ])
              _FormatChip(
                label: format,
                selected: _audioFormat == format.toLowerCase(),
                onTap: () {
                  setState(() => _audioFormat = format.toLowerCase());
                  widget.preferences.setAudioFormat(_audioFormat);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        _SettingsCard(
          children: [
            _SettingsRow(
              title: AppStrings.audioQuality,
              subtitle: '$_audioQuality kbps · ${_formatLabel(_audioQuality)}',
              trailing: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.forest,
                size: 22,
              ),
              onTap: _pickAudioQuality,
            ),
          ],
        ),
      ],
    );
  }

  String _formatLabel(String quality) {
    switch (quality) {
      case '128':
        return '96–128 kbps · ${AppStrings.qualityLow}';
      case '192':
        return '192 kbps · ${AppStrings.qualityRecommended}';
      case '256':
        return '256 kbps · ${AppStrings.qualityHigh}';
      case '320':
        return '320 kbps · ${AppStrings.qualityBest}';
      default:
        return '192 kbps · ${AppStrings.qualityRecommended}';
    }
  }

  Future<void> _pickAudioQuality() async {
    final options = const ['128', '192', '256', '320'];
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
            for (final q in options)
              ListTile(
                title: Text('$q kbps'),
                trailing: q == _audioQuality
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
                    : null,
                onTap: () => Navigator.pop(context, q),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    setState(() => _audioQuality = selected);
    await widget.preferences.setAudioQuality(selected);
  }

  Widget _transcriptSettings() {
    final language = widget.preferences.transcriptLanguage;
    return _SettingsCard(
      children: [
        _SettingsRow(
          title: AppStrings.sourceLanguage,
          subtitle: language == 'en'
              ? AppStrings.languageEnglish
              : AppStrings.languageJapanese,
          trailing: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.forest,
            size: 22,
          ),
          onTap: _pickTranscriptLanguage,
        ),
        _SettingsRow(
          title: AppStrings.exportFormat,
          subtitle: AppStrings.exportFormatPlainText,
          trailing: Icon(
            Icons.check_rounded,
            color: AppColors.forest,
            size: 22,
          ),
        ),
        _SettingsRow(
          title: AppStrings.aiOriginalLanguage,
          subtitle: AppStrings.reviewBeforeSharing,
        ),
      ],
    );
  }

  Future<void> _pickTranscriptLanguage() async {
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
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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

  Widget _saveToRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text(
            AppStrings.saveTo,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textColorLight,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.settingsDefaultPath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.1,
              ),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.textMuted,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _ctaButton() {
    final isTranscript = _mode == _SaveMode.transcript;
    final duration = widget.video.durationSeconds;
    final size = _mode == _SaveMode.audio
        ? estimateQualitySize(
            NicoQuality(
              id: 'audio',
              label: AppStrings.typeAudio,
              videoBitrate: 0,
              audioBitrate: (int.tryParse(_audioQuality) ?? 192) * 1000,
            ),
            duration,
          )
        : estimateQualitySize(_quality, duration);
    final label = isTranscript
        ? AppStrings.generateTranscript
        : _mode == _SaveMode.audio
        ? AppStrings.downloadAudioWithSize(size)
        : AppStrings.downloadWithSize(size);
    return InkWell(
      onTap: _onCta,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isTranscript ? Icons.article_rounded : Icons.download_rounded,
              size: 19,
              color: AppColors.white,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.1,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCta() {
    if (_mode == _SaveMode.transcript) {
      Navigator.pop(context);
      widget.onTranscript?.call();
      return;
    }
    final quality = _mode == _SaveMode.audio
        ? _usableQualities.firstWhere(
            (q) => q.id == _selectedId,
            orElse: () => _usableQualities.isEmpty
                ? NicoQuality(
                    id: 'audio',
                    label: '${AppStrings.typeAudio} 192 kbps',
                  )
                : _usableQualities.first,
          )
        : _quality;
    Navigator.pop(
      context,
      DownloadSelection(
        quality: quality,
        type: _mode == _SaveMode.audio
            ? DownloadType.audio
            : DownloadType.video,
      ),
    );
  }

  Future<void> _pickQuality() async {
    final usable = _usableQualities;
    final selected = await showModalBottomSheet<NicoQuality>(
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
            for (final q in usable)
              ListTile(
                title: Text(
                  q.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                trailing: q.id == _selectedId
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.forest,
                      )
                    : null,
                onTap: () => Navigator.pop(context, q),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null) return;
    setState(() => _selectedId = selected.id);
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 84,
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : AppColors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected ? AppColors.cardShadow : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 24,
                color: selected ? Colors.white : AppColors.ink,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.1,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : AppColors.sage,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.forestDeep,
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
      rows.add(children[i]);
    }
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(children: rows),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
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
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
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
            ?trailing,
          ],
        ),
      ),
    );
  }
}
