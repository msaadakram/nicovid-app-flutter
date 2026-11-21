import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/download_item.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
import '../widgets/download_item_card.dart';
import '../widgets/file_options_sheet.dart';
import 'download_progress_screen.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({
    super.key,
    required this.preferences,
    required this.downloadService,
  });

  final PreferencesService preferences;
  final DownloadService downloadService;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _tab = 0;
  bool _newestFirst = true;
  String _query = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    int last = -1;
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      final active = widget.downloadService.activeDownloads;
      final signature = Object.hashAll(<Object>[
        active.length,
        widget.downloadService.history.length,
        for (final job in active) ...<Object>[
          job.id,
          job.status.index,
          job.receivedBytes,
          job.totalBytes,
          job.serverProgress.clamp(0, 99).round(),
          job.serverReceivedBytes,
          job.serverTotalBytes,
          job.transcriptState.index,
          job.transcriptProgress.round(),
        ],
      ]);
      if (signature == last) return;
      last = signature;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<DownloadItem> get _items {
    final all = List<DownloadItem>.from(widget.downloadService.history);
    final filtered = switch (_tab) {
      1 => all.where((item) => item.type == MediaType.video).toList(),
      2 => all.where((item) => item.type == MediaType.audio).toList(),
      3 => all.where((item) => item.type != MediaType.video && item.type != MediaType.audio).toList(),
      _ => all,
    };
    final query = _query.trim().toLowerCase();
    final searched = query.isEmpty
        ? filtered
        : filtered
            .where((item) => item.title.toLowerCase().contains(query))
            .toList();
    searched.sort((a, b) => _newestFirst
        ? b.createdAt.compareTo(a.createdAt)
        : a.createdAt.compareTo(b.createdAt));
    return searched;
  }

  int get _activeCount => widget.downloadService.activeDownloads.length;

  int get _totalBytes => widget.downloadService.history
      .fold<int>(0, (sum, item) => sum + item.sizeBytes);

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return ColoredBox(
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(context),
            _buildStatsCard(context),
            _buildSearchField(),
            _buildTabs(),
            Expanded(
              child: items.isEmpty && _activeCount == 0
                  ? _buildEmptyState(context)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
                      children: [
                        if (_activeCount > 0) _buildActiveSection(),
                        if (items.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
                            child: Text(
                              AppStrings.savedOnDevice,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        for (final item in items)
                          DownloadItemCard(
                            item: item,
                            onTap: () => _openOptions(item),
                          ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 18, 24, 0),
                          child: Text(
                            AppStrings.downloadsKeepNote,
                            textAlign: TextAlign.center,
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
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Downloads',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                color: AppColors.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.sortBy,
            onPressed: () => setState(() => _newestFirst = !_newestFirst),
            icon: Icon(
              _newestFirst
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: AppColors.forest,
            ),
          ),
          IconButton(
            tooltip: 'Clear history',
            onPressed: _confirmClearHistory,
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(BuildContext context) {
    final count = widget.downloadService.history.length;
    final mb = (_totalBytes / (1024 * 1024)).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
                  const Text(
                    AppStrings.offlineCollection,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    count == 1 ? '1 saved' : '$count saved',
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFontFamily,
                      fontSize: 27,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.8,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$mb MB\non device',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.45,
                color: Color(0xFFC3D2C7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 50,
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            const Icon(Icons.search_rounded, size: 21, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
                decoration: const InputDecoration(
                  hintText: 'Search downloads',
                  hintStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _query = ''),
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: AppColors.textMuted),
              ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final labels = [
      ('All', 0),
      ('Video', 1),
      ('Audio', 2),
      ('Other', 3),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          for (final (label, index) in labels) ...[
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == index ? AppColors.forest : AppColors.sage,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.1,
                      color: _tab == index
                          ? Colors.white
                          : AppColors.forestDeep,
                    ),
                  ),
                ),
              ),
            ),
            if ((label, index) != labels.last) const SizedBox(width: 6),
          ],
          const SizedBox(width: 6),
          _activePill(),
        ],
      ),
    );
  }

  Widget _activePill() {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _tab == 99 ? AppColors.forest : AppColors.sage,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, size: 15, color: AppColors.forestDeep),
          const SizedBox(width: 4),
          Text(
            'Active $_activeCount',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.forestDeep,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSection() {
    final jobs = widget.downloadService.activeDownloads;
    if (jobs.isEmpty) return const SizedBox.shrink();
    final job = jobs.first;
    final fraction = job.progress;
    final downloaded = job.downloadedBytes;
    final total = job.knownTotalBytes;
    final remaining = job.remainingBytes;
    final speed = job.speedBytesPerSecond;
    final server = job.serverProcessing;
    final percent = job.percent;

    String eta;
    if (server) {
      eta = 'Fetching + muxing on the server';
    } else if (speed > 0 && remaining > 0) {
      final seconds = (remaining / speed).ceil();
      eta = '${formatSpeed(speed)} · ~${_shortDuration(seconds)} left';
    } else if (speed > 0) {
      eta = formatSpeed(speed);
    } else {
      eta = 'Starting…';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openProgress(job),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        server
                            ? 'SERVER PROCESSING · $percent%'
                            : 'DOWNLOADING · $percent%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _cancelJob(job.id),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.redDanger,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 15),
                      label: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  job.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'MP4 · ${job.videoId ?? ''}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textColorLight,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fraction == 0 ? null : fraction,
                    minHeight: 5,
                    backgroundColor: AppColors.sageDeep,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.lime),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        total > 0
                            ? '${formatFileSize(downloaded)} of ${formatFileSize(total)}'
                            : formatFileSize(downloaded),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textColorLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (total > 0)
                      Text(
                        '${formatFileSize(remaining)} left',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.forest,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  eta,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _shortDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return s == 0 ? '${m}m' : '${m}m ${s}s';
  }

  void _openProgress(DownloadProgress job) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DownloadProgressScreen(
          jobId: job.id,
          downloadService: widget.downloadService,
          videoTitle: job.title,
          video: widget.downloadService.videoForJob(job.id),
        ),
      ),
    );
  }

  Future<void> _transcribeFromDownloads(DownloadItem item) async {
    final videoId = item.videoId ?? '';
    if (videoId.isEmpty || (item.sourceUrl ?? '').trim().isEmpty) {
      _toast('This file has no source link to transcribe');
      return;
    }
    if (widget.downloadService.hasTranscript(videoId)) {
      _toast('A transcript for this video is already in Transcripts');
      return;
    }
    _toast('Transcribing…');
    try {
      final saved = await widget.downloadService.transcribeVideo(
        NicoVideoInfo(
          id: videoId,
          // History titles carry a suffix like " (MP3)" — keep the real title.
          title: item.title
              .replaceAll(
                RegExp(r'\s*\((MP3|MP4|M4A|WAV|Thumbnail|Transcript)\)\s*$'),
                '')
              .trim(),
          description: '',
          thumbnailUrl: item.thumbnailPath ?? '',
          durationSeconds: item.durationSeconds ?? 0,
          channelName: '',
          channelId: '',
          registeredAt: null,
          viewCount: 0,
          commentCount: 0,
          likeCount: 0,
          tags: const [],
          qualities: const [],
          sourceUrl: item.sourceUrl!,
        ),
      );
      if (!mounted) return;
      _toast('${saved.title} saved');
    } catch (error) {
      if (!mounted) return;
      _toast(
        error.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? 'Could not generate the transcript'
            : error.toString().replaceFirst('Exception: ', '').trim(),
      );
    }
  }

  Future<void> _cancelJob(String jobId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel download?'),
        content: const Text('The partially downloaded file will be discarded.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.redDanger),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.downloadService.cancelDownload(jobId);
    if (mounted) setState(() {});
  }

  Widget _buildEmptyState(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
          child: IntrinsicHeight(
            child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.download_rounded,
                size: 40,
                color: AppColors.forestDeep,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              AppStrings.downloadsEmptyTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                height: 1.2,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              AppStrings.downloadsEmptyMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textColorLight,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.popUntil(
                context,
                (route) => route.isFirst,
              ),
              child: const Text(AppStrings.pasteFirstLink),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.controlledFilesTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.1,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.controlledFilesBody,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                      color: AppColors.textColorLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${AppStrings.ctrlVideo} · ${AppStrings.ctrlAudio} · ${AppStrings.ctrlTranscripts}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openOptions(DownloadItem item) async {
    final action = await showFileOptionsSheet(context, item: item);
    if (action == null || !mounted) return;
    switch (action) {
      case FileAction.play:
        await OpenFilex.open(item.filePath);
      case FileAction.share:
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(item.filePath)],
            text: item.title,
          ),
        );
      case FileAction.rename:
        final newName = await _promptRename(item);
        if (newName != null && newName.isNotEmpty) {
          await widget.downloadService.renameFile(item, newName);
          setState(() {});
        }
      case FileAction.delete:
        final confirmed = await _confirmDelete();
        if (confirmed) {
          await widget.downloadService.deleteFile(item);
          setState(() {});
        }
      case FileAction.saveToGallery:
        try {
          final path = await widget.downloadService.saveToGallery(item);
          _toast('Saved to gallery: $path');
        } catch (error) {
          _toast('Could not save to gallery: $error');
        }
      case FileAction.extractAudio:
        try {
          await widget.downloadService.extractAudio(item);
          _toast('MP3 created');
          setState(() {});
        } catch (error) {
          _toast('Audio extraction failed: $error');
        }
      case FileAction.transcribe:
        await _transcribeFromDownloads(item);
        break;
      case FileAction.viewLocation:
        await Clipboard.setData(ClipboardData(text: item.filePath));
        _toast('Path copied to clipboard');
      case FileAction.setRingtone:
        _toast('Set as ringtone is not available for this file');
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear downloads history?'),
        content: const Text(
          'This removes the history list but keeps the files on your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.downloadService.clearHistory();
    if (mounted) setState(() {});
  }

  Future<String?> _promptRename(DownloadItem item) async {
    final controller = TextEditingController(text: item.title);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          AppStrings.rename,
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: AppStrings.renameFileHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          AppStrings.deleteMediaTitle,
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(AppStrings.deleteMediaMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              AppStrings.delete,
              style: TextStyle(color: AppColors.redDanger),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
bool fileExists(String path) {
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}
