import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/download_item.dart';
import '../services/download_service.dart';

Future<void> showDownloadProgressSheet(
  BuildContext context, {
  required String jobId,
  required DownloadService downloadService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _DownloadProgressSheet(
      jobId: jobId,
      downloadService: downloadService,
    ),
  );
}

class _DownloadProgressSheet extends StatefulWidget {
  const _DownloadProgressSheet({
    required this.jobId,
    required this.downloadService,
  });

  final String jobId;
  final DownloadService downloadService;

  @override
  State<_DownloadProgressSheet> createState() => _DownloadProgressSheetState();
}

class _DownloadProgressSheetState extends State<_DownloadProgressSheet> {
  Timer? _timer;
  DownloadProgress? _progress;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) => _refresh());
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
    if (match == null && _progress?.status == DownloadStatus.completed) {
      return;
    }
    if (match?.status == DownloadStatus.completed ||
        match?.status == DownloadStatus.failed ||
        match?.status == DownloadStatus.canceled) {
      _timer?.cancel();
    }
    if (!mounted) return;
    setState(() => _progress = match);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final status = progress?.status ?? DownloadStatus.queued;
    final percent = progress?.percent ?? 0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    progress?.title ?? AppStrings.preparingDownload,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textColor,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.colorPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: status == DownloadStatus.completed ? 1 : percent / 100,
                minHeight: 6,
                backgroundColor: AppColors.greyLight,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  _statusLabel(status),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                if (progress != null && progress.totalBytes > 0)
                  Text(
                    '${_formatSize(progress.receivedBytes)} / ${_formatSize(progress.totalBytes)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            if (progress?.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                progress!.errorMessage!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.redDanger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                if (status == DownloadStatus.downloading ||
                    status == DownloadStatus.queued) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => widget.downloadService.pauseDownload(
                        widget.jobId,
                      ),
                      icon: const Icon(Icons.pause_rounded, size: 18),
                      label:  Text(AppStrings.pause),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.colorPrimary,
                        side: const BorderSide(color: AppColors.pinkSoftBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (status == DownloadStatus.completed ||
                          status == DownloadStatus.failed ||
                          status == DownloadStatus.canceled) {
                        Navigator.pop(context);
                        return;
                      }
                      widget.downloadService.cancelDownload(widget.jobId);
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      status == DownloadStatus.completed
                          ? Icons.check_rounded
                          : Icons.close_rounded,
                      size: 18,
                    ),
                    label: Text(
                      status == DownloadStatus.completed
                          ? AppStrings.done
                          : status == DownloadStatus.failed
                              ? AppStrings.close
                              : AppStrings.cancel,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.colorPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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

  static String _statusLabel(DownloadStatus status) {
    switch (status) {
      case DownloadStatus.queued:
        return AppStrings.statusQueued;
      case DownloadStatus.downloading:
        return AppStrings.statusDownloadingDots;
      case DownloadStatus.processing:
        return AppStrings.processing;
      case DownloadStatus.paused:
        return AppStrings.paused;
      case DownloadStatus.completed:
        return AppStrings.statusDownloadCompleted;
      case DownloadStatus.failed:
        return AppStrings.statusDownloadFailed;
      case DownloadStatus.canceled:
        return AppStrings.statusDownloadCanceled;
    }
  }

  static String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }
}
