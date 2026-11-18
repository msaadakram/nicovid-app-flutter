import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/download_item.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';

/// Full-screen download experience (mockup "Download details"): live progress
/// inside a forest card, pause/cancel actions, and a details list.
class DownloadProgressScreen extends StatefulWidget {
  const DownloadProgressScreen({
    super.key,
    required this.jobId,
    required this.downloadService,
    required this.videoTitle,
    this.video,
  });

  final String jobId;
  final DownloadService downloadService;
  final String videoTitle;
  final NicoVideoInfo? video;

  @override
  State<DownloadProgressScreen> createState() => _DownloadProgressScreenState();
}

class _DownloadProgressScreenState extends State<DownloadProgressScreen> {
  Timer? _timer;
  DownloadProgress? _progress;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => _refresh(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    final jobs = widget.downloadService.activeDownloads;
    DownloadProgress? match;
    for (final job in jobs) {
      if (job.id == widget.jobId) {
        match = job;
        break;
      }
    }
    if (match == null && _progress?.status == DownloadStatus.completed) return;
    if (match?.status == DownloadStatus.completed ||
        match?.status == DownloadStatus.failed ||
        match?.status == DownloadStatus.canceled) {
      _timer?.cancel();
    }
    if (!mounted) return;
    setState(() => _progress = match);
  }

  String get _title => _progress?.title ?? widget.videoTitle;

  double get _fraction {
    final progress = _progress;
    final total = progress?.totalBytes ?? 0;
    final received = progress?.receivedBytes ?? 0;
    if (total <= 0) return 0;
    return (received / total).clamp(0, 1);
  }

  bool get _indeterminate => _fraction == 0 &&
      _progress?.status == DownloadStatus.downloading ||
      _progress?.status == DownloadStatus.queued;

  String get _percentText =>
      '${(_fraction * 100).clamp(0, 100).floor()}%';

  String get _etaText {
    final progress = _progress;
    if (progress == null) return '';
    final status = progress.status;
    if (status == DownloadStatus.paused) return 'Paused';
    if (status == DownloadStatus.processing &&
        progress.totalBytes == 100 &&
        progress.speedBytesPerSecond == 0) {
      return '${progress.receivedBytes.clamp(0, 99)}% · pulling + muxing on the server';
    }
    final total = progress.totalBytes;
    final received = progress.receivedBytes;
    final speed = progress.speedBytesPerSecond;
    final remaining = total - received;
    if (speed > 0 && remaining > 0) {
      final seconds = (remaining / speed).ceil();
      return '${formatSpeed(speed)} · ~${_fmtDuration(seconds)} left';
    }
    if (total <= 0) {
      return formatFileSize(received);
    }
    return '${formatFileSize(received)} of ${formatFileSize(total)}';
  }

  static String _fmtDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return s == 0 ? '${m}m' : '${m}m ${s}s';
  }

  String get _statusLabel {
    final progress = _progress;
    if (progress?.status == DownloadStatus.processing &&
        progress!.totalBytes == 100 &&
        progress.speedBytesPerSecond == 0) {
      return 'SERVER PROCESSING · ${progress.receivedBytes.clamp(0, 99)}%';
    }
    if (progress?.status == DownloadStatus.processing) {
      return 'MUXING ON SERVER';
    }
    return switch (progress?.status) {
        DownloadStatus.queued => 'QUEUED',
        DownloadStatus.downloading => 'DOWNLOADING',
        DownloadStatus.processing => 'PROCESSING',
        DownloadStatus.paused => 'PAUSED',
        DownloadStatus.completed => 'COMPLETE',
        DownloadStatus.failed => 'FAILED',
        DownloadStatus.canceled => 'CANCELED',
        null => 'DOWNLOADING',
    };
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final completed = progress?.status == DownloadStatus.completed;
    final failed = progress?.status == DownloadStatus.failed;
    final paused = progress?.status == DownloadStatus.paused;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _topBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        height: 1.12,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'MP4 video · background download',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textColorLight,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _progressCard(completed, failed, paused),
                    const SizedBox(height: 14),
                    _actionRow(paused, failed, completed),
                    const SizedBox(height: 16),
                    const Text(
                      'DOWNLOAD DETAILS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _detailsCard(),
                    const SizedBox(height: 12),
                    _transcriptQueuedCard(),
                    const SizedBox(height: 14),
                    const Center(
                      child: Text(
                        AppStrings.leavePageCaption,
                        style: TextStyle(
                          fontSize: 11.5,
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

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          ),
          const Expanded(
            child: Text(
              AppStrings.downloadDetails,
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

  Widget _progressCard(bool completed, bool failed, bool paused) {
    final progress = _progress;
    final total = progress?.totalBytes ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: const BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _statusLabel,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                  color: AppColors.lime,
                ),
              ),
              if (completed) ...[
                const Spacer(),
                const Icon(Icons.check_circle_rounded,
                    size: 18, color: AppColors.lime),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                completed ? '100' : _percentText.replaceAll('%', ''),
                style: const TextStyle(
                  fontFamily: AppTheme.displayFontFamily,
                  fontSize: 54,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  letterSpacing: -2,
                  color: Colors.white,
                ),
              ),
              const Text(
                '%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xBBFFFFFF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: _indeterminate ? null : _fraction,
              minHeight: 6,
              backgroundColor: const Color(0x33FFFFFF),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.lime),
            ),
          ),
          const SizedBox(height: 10),
          failed
              ? Text(
                  progress?.errorMessage ?? 'Something went wrong.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFF3C0B8),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                )
              : Row(
                  children: [
                    Text(
                      progress?.status == DownloadStatus.processing &&
                              total == 100 &&
                              (progress?.speedBytesPerSecond ?? 0) == 0
                          ? 'Fetching + muxing on the server'
                          : '${formatFileSize(progress?.receivedBytes ?? 0)} of '
                            '${formatFileSize(total)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFCBD8CE),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _etaText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFCBD8CE),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _actionRow(bool paused, bool failed, bool completed) {
    if (completed) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      );
    }
    if (failed) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: paused ? _resume : _pause,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: paused ? AppColors.forest : AppColors.sage,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    size: 20,
                    color: paused ? Colors.white : AppColors.forestDeep,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    paused ? 'Resume' : 'Pause',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: paused ? Colors.white : AppColors.forestDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: _cancel,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forestDeep,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pause() => widget.downloadService.pauseDownload(widget.jobId);

  Future<void> _resume() => widget.downloadService.resumeDownload(widget.jobId);

  Future<void> _cancel() async {
    await widget.downloadService.cancelDownload(widget.jobId);
    if (mounted) Navigator.pop(context);
  }

  Widget _detailsCard() {
    final name = _fileNameOf(_progress?.title ?? widget.videoTitle);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(
        children: [
          _DetailsRow(label: AppStrings.fileName, value: name),
          const Divider(height: 1, indent: 16, endIndent: 16),
          const _DetailsRow(
            label: AppStrings.location,
            value: AppStrings.settingsDefaultPath,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          const _DetailsRow(
            label: AppStrings.connection,
            value: 'Wi-Fi · ${AppStrings.backgroundDownload}',
          ),
        ],
      ),
    );
  }

  Widget _transcriptQueuedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transcript',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
              color: AppColors.forestDeep,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Save the video first, then generate a transcript from the download sheet or the Transcripts page.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.forest,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  static String _fileNameOf(String title) {
    final base = title.trim().isEmpty ? 'video' : title.trim();
    final sanitized = base.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return '$sanitized.mp4';
  }
}

class _DetailsRow extends StatelessWidget {
  const _DetailsRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textColorLight,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.1,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String formatSpeed(double bytesPerSecond) {
  if (bytesPerSecond <= 0) return '0 B/s';
  const units = ['B/s', 'KB/s', 'MB/s'];
  var size = bytesPerSecond;
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(1)} ${units[unit]}';
}
