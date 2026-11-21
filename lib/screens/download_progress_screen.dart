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
    _ensureTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _ensureTimer() {
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => _refresh(),
    );
  }

  void _refresh() {
    if (!mounted) return;
    final match = widget.downloadService.progressFor(widget.jobId);
    final transcriptBusy = match?.transcriptState == TranscriptState.queued ||
        match?.transcriptState == TranscriptState.generating;
    final finished = match?.status == DownloadStatus.completed ||
        match?.status == DownloadStatus.failed ||
        match?.status == DownloadStatus.canceled;
    if (finished && !transcriptBusy) {
      _timer?.cancel();
      _timer = null;
    }
    setState(() => _progress = match);
  }

  String get _title => _progress?.title ?? widget.videoTitle;

  double get _fraction => _progress?.progress ?? 0;

  bool get _indeterminate {
    final progress = _progress;
    if (progress == null) return true;
    if (_fraction > 0) return false;
    return progress.status == DownloadStatus.queued ||
        progress.status == DownloadStatus.downloading ||
        progress.status == DownloadStatus.processing;
  }

  String get _percentText => '${_progress?.percent ?? 0}%';

  String get _phaseLine {
    final progress = _progress;
    if (progress == null) return AppStrings.preparingEllipsis;
    switch (progress.status) {
      case DownloadStatus.queued:
        return AppStrings.gettingReady;
      case DownloadStatus.processing:
        final pct = progress.serverProgress.clamp(0, 99).round();
        if (progress.serverProcessing) {
          return pct > 0
              ? AppStrings.serverDownloadingMuxing(pct)
              : AppStrings.preparingOnServer;
        }
        return pct > 0
            ? AppStrings.processingOnDevice(pct)
            : AppStrings.processingWithFfmpeg;
      case DownloadStatus.paused:
        return AppStrings.paused;
      case DownloadStatus.completed:
        return AppStrings.savedToDownloads;
      case DownloadStatus.failed:
        return progress.errorMessage ?? AppStrings.somethingWentWrong;
      case DownloadStatus.canceled:
        return AppStrings.downloadCanceled;
      case DownloadStatus.downloading:
        final remaining = progress.remainingBytes;
        final speed = progress.speedBytesPerSecond;
        final total = progress.knownTotalBytes;
        final totalLabel = total > 0
            ? AppStrings.totalSize(formatFileSize(total))
            : AppStrings.sizeUnknown;
        if (speed > 0 && remaining > 0) {
          return AppStrings.etaWithTotal(
            _fmtDuration((remaining / speed).ceil()),
            totalLabel,
          );
        }
        if (total > 0 && remaining > 0) {
          return AppStrings.remainingWithTotal(
            formatFileSize(remaining),
            totalLabel,
          );
        }
        if (speed > 0) return '$totalLabel · ${formatSpeed(speed)}';
        return AppStrings.startingTransferShort;
    }
  }

  static String _fmtDuration(int seconds) => AppStrings.shortDuration(seconds);

  String get _statusLabel {
    final progress = _progress;
    if (progress == null) return AppStrings.statusPreparing;
    if (progress.status == DownloadStatus.processing) {
      final pct = progress.serverProgress.clamp(0, 99).round();
      final label = progress.serverProcessing
          ? AppStrings.statusServerProcessing
          : AppStrings.statusProcessing;
      return pct > 0 ? '$label · $pct%' : label;
    }
    return switch (progress.status) {
      DownloadStatus.queued => AppStrings.statusQueued,
      DownloadStatus.downloading => AppStrings.statusDownloading,
      DownloadStatus.processing => AppStrings.statusProcessing,
      DownloadStatus.paused => AppStrings.statusPaused,
      DownloadStatus.completed => AppStrings.statusComplete,
      DownloadStatus.failed => AppStrings.statusFailed,
      DownloadStatus.canceled => AppStrings.statusCanceled,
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
                    Text(
                      '${_progress?.isAudio == true ? AppStrings.typeAudio : AppStrings.typeVideo}'
                      ' · ${AppStrings.backgroundDownload}',
                      style: const TextStyle(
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
                    Text(
                      AppStrings.downloadDetailsSection,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: AppStrings.labelLetterSpacing(1.6),
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _detailsCard(),
                    const SizedBox(height: 12),
                    _transcriptCard(),
                    const SizedBox(height: 14),
                    Center(
                      child: Text(
                        completed
                            ? AppStrings.savedInPath(AppStrings.settingsDefaultPath)
                            : AppStrings.leavePageCaption,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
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
           Expanded(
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
    final downloaded = progress?.downloadedBytes ?? 0;
    final total = progress?.knownTotalBytes ?? 0;
    final remaining = progress?.remainingBytes ?? 0;
    final speed = progress?.speedBytesPerSecond ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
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
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: AppStrings.labelLetterSpacing(1.8),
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
                  fontFamilyFallback: AppTheme.fontFamilyFallback,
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
          const SizedBox(height: 14),
          if (failed)
            Text(
              progress?.errorMessage ?? AppStrings.somethingWentWrong,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFF3C0B8),
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _statColumn(
                  AppStrings.statDownloaded,
                  downloaded > 0 ? formatFileSize(downloaded) : '—',
                ),
                _statDivider(),
                _statColumn(
                  AppStrings.statRemaining,
                  (total > 0 || completed)
                      ? formatFileSize(remaining)
                      : '—',
                ),
                _statDivider(),
                _statColumn(
                  AppStrings.statSpeed,
                  completed ? '—' : (speed > 0 ? formatSpeed(speed) : '—'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  paused
                      ? Icons.pause_circle_outline_rounded
                      : Icons.schedule_rounded,
                  size: 14,
                  color: const Color(0xFFCBD8CE),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _phaseLine,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFCBD8CE),
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statColumn(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: AppStrings.labelLetterSpacing(1.1),
              color: Color(0x99FFFFFF),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 30,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0x22FFFFFF),
    );
  }

  Widget _actionRow(bool paused, bool failed, bool completed) {
    final status = _progress?.status;
    final canceled = status == DownloadStatus.canceled;
    if (completed) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => Navigator.pop(context),
          child:  Text(AppStrings.done),
        ),
      );
    }
    if (failed || canceled) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child:  Text(AppStrings.close),
        ),
      );
    }

    final canPause = status == DownloadStatus.downloading ||
        status == DownloadStatus.paused;

    return Row(
      children: [
        if (canPause) ...[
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
                      paused ? AppStrings.resume : AppStrings.pause,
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
        ],
        Expanded(
          flex: canPause ? 1 : 2,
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.close_rounded,
                      size: 18, color: AppColors.redDanger),
                  const SizedBox(width: 6),
                  Text(
                    AppStrings.cancel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.redDanger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pause() async {
    await widget.downloadService.pauseDownload(widget.jobId);
    _refresh();
  }

  Future<void> _resume() async {
    await widget.downloadService.resumeDownload(widget.jobId);
    _ensureTimer();
    _refresh();
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:  Text(AppStrings.cancelDownloadTitle),
        content:  Text(AppStrings.cancelDownloadBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:  Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.redDanger),
            child:  Text(AppStrings.cancelDownloadAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.downloadService.cancelDownload(widget.jobId);
    if (mounted) Navigator.pop(context);
  }

  Widget _detailsCard() {
    final knownName = _progress?.fileName;
    final name = knownName != null && knownName.isNotEmpty
        ? knownName
        : _fileNameOf(_progress?.title ?? widget.videoTitle);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(
        children: [
          _DetailsRow(label: AppStrings.fileName, value: name),
          const Divider(height: 1, indent: 16, endIndent: 16),
           _DetailsRow(
            label: AppStrings.location,
            value: AppStrings.settingsDefaultPath,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
           _DetailsRow(
            label: AppStrings.connection,
            value: AppStrings.backgroundDownload,
          ),
        ],
      ),
    );
  }

  Widget _transcriptCard() {
    final progress = _progress;
    final state = progress?.transcriptState ?? TranscriptState.none;
    final completed = progress?.status == DownloadStatus.completed;
    final canStart = completed && widget.video != null;

    late final String title;
    late final String body;
    late final IconData icon;
    late final Color iconColor;
    late final Color iconBackground;

    switch (state) {
      case TranscriptState.queued:
      case TranscriptState.generating:
        title = AppStrings.transcribeAudio;
        final pct = (progress!.transcriptProgress * 100).clamp(0, 100).round();
        body = pct > 0
            ? AppStrings.whisperListening(pct)
            : AppStrings.whisperListeningDots;
        icon = Icons.graphic_eq_rounded;
        iconColor = AppColors.forest;
        iconBackground = AppColors.sage;
      case TranscriptState.ready:
        title = AppStrings.transcriptReady;
        body = AppStrings.transcriptSavedBody;
        icon = Icons.check_circle_rounded;
        iconColor = AppColors.forest;
        iconBackground = AppColors.sage;
      case TranscriptState.failed:
        title = AppStrings.transcriptFailedTitle;
        body = progress?.transcriptError?.trim().isNotEmpty == true
            ? progress!.transcriptError!.trim()
            : AppStrings.transcriptFailedBody;
        icon = Icons.error_outline_rounded;
        iconColor = AppColors.redDanger;
        iconBackground = const Color(0xFFFBE9E7);
      case TranscriptState.none:
        title = AppStrings.typeTranscript;
        body = completed
            ? AppStrings.transcriptPrompt
            : AppStrings.transcriptAfterDownload;
        icon = Icons.article_rounded;
        iconColor = AppColors.forest;
        iconBackground = AppColors.sage;
    }

    final busy = state == TranscriptState.queued ||
        state == TranscriptState.generating;
    final showAction = canStart &&
        (state == TranscriptState.none || state == TranscriptState.failed);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
                    color: AppColors.forestDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.forest,
              height: 1.4,
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress!.transcriptProgress > 0
                    ? progress.transcriptProgress
                    : null,
                minHeight: 4,
                backgroundColor: AppColors.sageDeep,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.forest),
              ),
            ),
          ],
          if (showAction) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _startTranscript,
                icon: const Icon(Icons.graphic_eq_rounded, size: 17),
                label: Text(
                  state == TranscriptState.failed
                      ? AppStrings.retryTranscription
                      : AppStrings.transcribeAudioAction,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.forest,
                  side: const BorderSide(color: AppColors.sageDeep),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _startTranscript() {
    if (widget.video == null) return;
    _ensureTimer();
    unawaited(widget.downloadService.transcribeJob(widget.jobId));
    setState(() {});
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
