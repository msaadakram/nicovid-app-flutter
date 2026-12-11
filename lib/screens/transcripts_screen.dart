import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/download_item.dart';
import '../models/nico_video.dart';
import '../models/media_platform.dart';
import '../services/backend_niconico_service.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/ytdlp_service.dart';
import 'transcript_reader_screen.dart';

class TranscriptsScreen extends StatefulWidget {
  const TranscriptsScreen({
    super.key,
    required this.preferences,
    required this.downloadService,
    this.niconicoService,
  });

  final PreferencesService preferences;
  final DownloadService downloadService;
  final NiconicoService? niconicoService;

  @override
  State<TranscriptsScreen> createState() => _TranscriptsScreenState();
}

class _TranscriptsScreenState extends State<TranscriptsScreen> {
  String _query = '';
  int _tab = 0; // 0 = all, 1 = ready
  bool _generating = false;
  double _generateProgress = 0;
  String _generateTitle = '';
  int _lastHistoryLength = -1;

  @override
  void initState() {
    super.initState();
    _generateTitle = AppStrings.preparingEllipsis;
    _lastHistoryLength = widget.downloadService.history.length;
    widget.downloadService.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    widget.downloadService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    final length = widget.downloadService.history.length;
    if (length == _lastHistoryLength) return;
    _lastHistoryLength = length;
    if (mounted) setState(() {});
  }

  List<DownloadItem> get _transcripts {
    final items = widget.downloadService.history
        .where((item) => item.type == MediaType.subtitle)
        .toList();
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return items;
    return items
        .where((item) => item.title.toLowerCase().contains(query))
        .toList();
  }

  static String _durationOf(DownloadItem item) {
    final seconds = item.durationSeconds ?? 0;
    if (seconds <= 0) return '';
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final transcripts = _transcripts;
    return ColoredBox(
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildHeader(),
                  _buildHeadline(),
                  _buildSearch(),
                  _buildFilters(),
                  if (_generating) _buildGeneratingBanner(),
                  if (transcripts.isEmpty)
                    SizedBox(height: 360, child: _buildEmpty())
                  else
                    _buildListSliver(transcripts),
                ],
              ),
            ),
            _buildNewTranscriptButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppStrings.navTranscripts,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                color: AppColors.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.refresh,
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded, color: AppColors.forest),
          ),
        ],
      ),
    );
  }

  Widget _buildHeadline() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.transcriptsHeadline,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontFamilyFallback: AppTheme.fontFamilyFallback,
              fontSize: AppStrings.isJapanese ? 28 : 31,
              fontWeight: FontWeight.w600,
              letterSpacing: AppStrings.labelLetterSpacing(-0.9),
              height: 1.05,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 6),
          Text(
            AppStrings.transcriptsSub,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textColorLight,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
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
            const Icon(
              Icons.search_rounded,
              size: 21,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  hintText: AppStrings.transcriptsSearchHint,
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
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final labels = [
      (AppStrings.transcriptsFilterAll, 0),
      (AppStrings.transcriptsFilterReady, 1),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          for (final (label, index) in labels) ...[
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == index ? AppColors.forest : AppColors.sage,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _tab == index
                          ? Colors.white
                          : AppColors.forestDeep,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ),
            ),
            if (index != labels.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildListSliver(List<DownloadItem> transcripts) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 12),
      child: Column(
        children: [
          for (final item in transcripts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TranscriptRow(
                item: item,
                duration: _durationOf(item),
                onTap: () => _openReader(item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.sage,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.article_rounded,
                size: 38,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppStrings.transcriptsEmptyTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.transcriptsEmptyMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textColorLight,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              child: OutlinedButton.icon(
                onPressed: _generating ? null : _newTranscript,
                icon: const Icon(Icons.link_rounded, size: 18),
                label: Text(
                  AppStrings.transcriptsGenerate,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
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
        ),
      ),
    );
  }

  Widget _buildNewTranscriptButton() {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: InkWell(
        onTap: _generating ? null : _newTranscript,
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
                _generating ? Icons.graphic_eq_rounded : Icons.add_rounded,
                size: 21,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                _generating
                    ? AppStrings.transcribing
                    : AppStrings.newTranscript,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.1,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGeneratingBanner() {
    final pct = (_generateProgress * 100).clamp(0, 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.sage,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.graphic_eq_rounded,
                  size: 17,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _generateTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ),
                Text(
                  pct > 0 ? '$pct%' : '…',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _generateProgress > 0 ? _generateProgress : null,
                minHeight: 4,
                backgroundColor: AppColors.sageDeep,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.forest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _newTranscript() async {
    if (_generating) return;
    final input = await showDialog<String>(
      context: context,
      builder: (context) => const _TranscriptLinkDialog(),
    );
    if (input == null || input.isEmpty || !mounted) return;

    setState(() {
      _generating = true;
      _generateProgress = 0;
      _generateTitle = AppStrings.preparingTranscriptEllipsis;
    });

    try {
      final video = await _resolveVideo(input);
      if (!mounted) return;
      setState(() => _generateTitle = video.title);

      final item = await widget.downloadService.transcribeVideo(
        video,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _generateProgress = value.clamp(0, 1));
        },
      );
      if (!mounted) return;
      setState(() {
        _generating = false;
        _generateProgress = 0;
      });
      _toast(AppStrings.savedTitle(item.title));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _generateProgress = 0;
      });
      _toast(
        error.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? AppStrings.couldNotGenerateTranscript
            : error.toString().replaceFirst('Exception: ', '').trim(),
      );
    }
  }

  Future<NicoVideoInfo> _resolveVideo(String input) async {
    final normalizedUrl = MediaPlatforms.normalizeUrl(input);
    if (normalizedUrl == null) {
      throw BackendException(AppStrings.unsupportedMediaLink);
    }
    if (MediaPlatforms.detect(normalizedUrl).id == MediaPlatforms.niconicoId) {
      try {
        final service = widget.niconicoService ?? NiconicoService();
        return await service.fetchVideo(normalizedUrl);
      } catch (_) {
        // Fall through to on-device yt-dlp extraction below.
      }
    }
    // On-device metadata; the server is contacted later only if Whisper
    // transcription is needed (no published captions).
    return YtdlpService().fetchVideo(normalizedUrl);
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openReader(DownloadItem item) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TranscriptReaderScreen(item: item),
      ),
    );
  }
}

class _TranscriptRow extends StatelessWidget {
  const _TranscriptRow({
    required this.item,
    required this.duration,
    required this.onTap,
  });

  final DownloadItem item;
  final String duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.sage,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.description_rounded,
                    size: 22,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (item.qualityLabel?.trim().isNotEmpty == true)
                            item.qualityLabel!.trim(),
                          if (duration.isNotEmpty) duration,
                          _fileSize(item.sizeBytes),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textColorLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.transcriptsReady,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forest,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _fileSize(int bytes) {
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

/// Dialog that asks for a supported media link to transcribe. It owns its text
/// controller so the controller lives exactly as long as the dialog.
class _TranscriptLinkDialog extends StatefulWidget {
  const _TranscriptLinkDialog();

  @override
  State<_TranscriptLinkDialog> createState() => _TranscriptLinkDialogState();
}

class _TranscriptLinkDialogState extends State<_TranscriptLinkDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppStrings.newTranscript),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.url,
        textInputAction: TextInputAction.go,
        decoration: InputDecoration(hintText: AppStrings.pasteLink),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(AppStrings.transcribeAction),
        ),
      ],
    );
  }
}
