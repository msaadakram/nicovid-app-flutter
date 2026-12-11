import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';

Future<DownloadSelection?> showQualitySheet(
  BuildContext context, {
  required List<NicoQuality> qualities,
  required String defaultQualityId,
  DownloadType initialType = DownloadType.video,
  PreferencesService? preferences,
  int? durationSeconds,
}) {
  return showModalBottomSheet<DownloadSelection>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _QualitySheet(
      qualities: qualities,
      defaultQualityId: defaultQualityId,
      initialType: initialType,
      preferences: preferences,
      durationSeconds: durationSeconds,
    ),
  );
}

class _QualitySheet extends StatefulWidget {
  const _QualitySheet({
    required this.qualities,
    required this.defaultQualityId,
    required this.initialType,
    this.preferences,
    this.durationSeconds,
  });

  final List<NicoQuality> qualities;
  final String defaultQualityId;
  final DownloadType initialType;
  final PreferencesService? preferences;
  final int? durationSeconds;

  @override
  State<_QualitySheet> createState() => _QualitySheetState();
}

class _QualitySheetState extends State<_QualitySheet> {
  late String _selectedId;
  late bool _autoDownload;
  late DownloadType _type;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.defaultQualityId;
    _autoDownload = widget.preferences?.autoDownload ?? false;
    _type = widget.initialType;
  }

  List<NicoQuality> get _ordered {
    final available = widget.qualities.where((q) => q.isAvailable).toList();
    final ordered = available.isEmpty
        ? List<NicoQuality>.from(widget.qualities)
        : available;
    if (!ordered.any((q) => q.id == _selectedId) && ordered.isNotEmpty) {
      _selectedId = ordered.first.id;
    }
    return ordered;
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _ordered;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.downloadOptions,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _type == DownloadType.audio
                  ? AppStrings.saveAudioAsMp3
                  : AppStrings.pickResolution,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 14),
            _buildTypeSwitch(),
            const SizedBox(height: 14),
            SizedBox(
              height: 186,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ordered.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final quality = ordered[index];
                  return _QualityCard(
                    quality: quality,
                    selected: quality.id == _selectedId,
                    durationSeconds: widget.durationSeconds,
                    onTap: () => setState(() => _selectedId = quality.id),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.buttonGradientStart,
                      AppColors.buttonGradientCenter,
                      AppColors.buttonGradientEnd,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.colorPrimary.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _type == DownloadType.audio
                        ? AppStrings.downloadAudioMp3
                        : AppStrings.downloadNow,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            if (widget.preferences != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.useAsDefault(_ordered.first.label),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textColorLight,
                      ),
                    ),
                  ),
                  Checkbox(
                    value: widget.preferences!.defaultQualityId == _selectedId,
                    activeColor: AppColors.colorPrimary,
                    onChanged: (_) async {
                      await widget.preferences!.setDefaultQuality(_selectedId);
                      setState(() {});
                    },
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.autoDownloadOnPaste,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textColorLight,
                      ),
                    ),
                  ),
                  Switch(
                    value: _autoDownload,
                    activeThumbColor: AppColors.colorPrimary,
                    onChanged: (value) async {
                      setState(() => _autoDownload = value);
                      await widget.preferences!.setAutoDownload(value);
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSwitch() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.greyLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _TypeOption(
            icon: Icons.movie_rounded,
            label: AppStrings.typeVideo,
            selected: _type == DownloadType.video,
            onTap: () => setState(() => _type = DownloadType.video),
          ),
          _TypeOption(
            icon: Icons.graphic_eq_rounded,
            label: AppStrings.typeAudio,
            selected: _type == DownloadType.audio,
            onTap: () => setState(() => _type = DownloadType.audio),
          ),
        ],
      ),
    );
  }

  void _confirm() {
    final match = _ordered.where((q) => q.id == _selectedId);
    if (match.isEmpty) return;
    Navigator.pop(
      context,
      DownloadSelection(quality: match.first, type: _type),
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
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
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? AppColors.colorPrimary
                    : AppColors.textColorLight,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.textColor
                      : AppColors.textColorLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Public helper — estimated payload size for a quality at a given duration.
String estimateQualitySize(NicoQuality quality, int? durationSeconds) =>
    _QualityCard.estimateSize(quality, durationSeconds);

class _QualityCard extends StatelessWidget {
  const _QualityCard({
    required this.quality,
    required this.selected,
    required this.onTap,
    this.durationSeconds,
  });

  final NicoQuality quality;
  final bool selected;
  final VoidCallback onTap;
  final int? durationSeconds;

  bool get _usable =>
      quality.isAvailable &&
      ((quality.videoUrl?.isNotEmpty ?? false) ||
          (quality.audioUrl?.isNotEmpty ?? false) ||
          quality.isBackendResolved);

  static String estimateSize(NicoQuality quality, int? durationSeconds) {
    try {
      if (durationSeconds == null || durationSeconds <= 0) {
        return '—';
      }
      // Use bitrate when present; otherwise estimate from resolution. An
      // audio-only selection has no video dimensions, so it must not inherit
      // the unknown-video fallback (35 Mbps) and inflate the estimate.
      var totalBps = (quality.videoBitrate ?? 0).toDouble();
      final audioOnly =
          quality.id == 'audio' ||
          (quality.height == null &&
              quality.width == null &&
              quality.videoBitrate == null);
      if (totalBps <= 0 && !audioOnly) {
        final h = quality.height ?? 0;
        totalBps = switch (h) {
          144 => 0.3 * 1000 * 1000,
          240 => 0.6 * 1000 * 1000,
          360 => 1.2 * 1000 * 1000,
          480 => 2.5 * 1000 * 1000,
          720 => 5.0 * 1000 * 1000,
          1080 => 8.0 * 1000 * 1000,
          1440 => 16.0 * 1000 * 1000,
          _ => 35.0 * 1000 * 1000,
        };
      }
      totalBps += (quality.audioBitrate ?? 128000).toDouble();
      final totalBytes = ((totalBps / 8) * durationSeconds).round();
      if (totalBytes >= 1024 * 1024 * 1024) {
        return '~${(totalBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
      }
      if (totalBytes >= 1024 * 1024) {
        return '~${(totalBytes / (1024 * 1024)).toStringAsFixed(0)} MB';
      }
      return '~${(totalBytes / 1024).toStringAsFixed(0)} KB';
    } catch (_) {
      return '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _usable ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 116,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.colorPrimary : AppColors.cardBorder,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.colorPrimary.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: selected
                        ? const [
                            Color(0xFF6D28D9),
                            Color(0xFF9333EA),
                            Color(0xFFC026D3),
                          ]
                        : const [Color(0xFFCBD5E1), Color(0xFFE2E8F0)],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        quality.badge,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${quality.height}p',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        estimateSize(quality, durationSeconds),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              quality.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _usable ? AppColors.textColor : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _usable ? AppStrings.mp4Hd : AppStrings.unavailable,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
