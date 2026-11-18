import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/nico_video.dart';
import '../models/download_item.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/backend_niconico_service.dart';
import '../services/transcript_service.dart';
import '../widgets/media_preview_card.dart';
import 'download_progress_screen.dart';
import 'video_player_screen.dart';
import 'video_unavailable_screen.dart';
import 'watchlist_screen.dart';
import 'download_options_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
    required this.onOpenTab,
    this.transcriptService,
    this.initialUrl,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;
  final ValueChanged<int> onOpenTab;
  final TranscriptService? transcriptService;
  final String? initialUrl;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  final FocusNode _urlFocus = FocusNode();

  NicoVideoInfo? _video;
  List<NicoQuality> _qualities = const [];
  bool _parsing = false;
  bool _backendBacked = false;
  String? _error;
  bool _showClear = false;

  @override
  void initState() {
    super.initState();
    _urlController.addListener(() {
      final hasText = _urlController.text.isNotEmpty;
      if (hasText != _showClear) {
        setState(() => _showClear = hasText);
      }
    });
    final initialUrl = widget.initialUrl;
    if (initialUrl != null && initialUrl.isNotEmpty) {
      _urlController.text = initialUrl;
      _urlController.selection =
          TextSelection.collapsed(offset: initialUrl.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _parseAndPreview();
      });
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _urlFocus.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      _toast('Clipboard is empty');
      return;
    }
    _urlController.text = text;
    _urlController.selection =
        TextSelection.collapsed(offset: _urlController.text.length);
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _parseAndPreview() async {
    final input = _urlController.text.trim();
    if (input.isEmpty) {
      _toast('Paste a Niconico link first');
      return;
    }

    setState(() {
      _parsing = true;
      _error = null;
      _video = null;
      _qualities = const [];
      _backendBacked = false;
    });

    try {
      final resolved = await _resolveVideo(input);
      if (!mounted) return;
      final hasStream = resolved.qualities.any(
        (q) =>
            (q.videoUrl?.isNotEmpty ?? false) ||
            (q.audioUrl?.isNotEmpty ?? false) ||
            q.isBackendResolved,
      );
      final hint = widget.niconicoService.lastResolveError;
      setState(() {
        _video = resolved.video;
        _qualities = resolved.qualities;
        _parsing = false;
        _backendBacked = resolved.backendBacked;
        _error = (!hasStream && hint != null && hint.isNotEmpty) ? hint : null;
      });
      widget.preferences.addParseHistory(input);
      if (widget.preferences.autoDownload) {
        await _startDownload(resolved.video, resolved.qualities);
      }
    } on BackendException catch (error) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _error = null;
      });
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => VideoUnavailableScreen(
            message: error.message,
            onTryAgain: _parseAndPreview,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _error = null;
      });
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => VideoUnavailableScreen(
            message: "We couldn't load this video right now. "
                'Check the link and your connection, then try again.',
            onTryAgain: _parseAndPreview,
          ),
        ),
      );
    }
  }

  /// Direct Niconico resolution first; falls back to the backend job queue
  /// (api.downforge.me) when streams can't be resolved from the device.
  Future<_ResolvedVideo> _resolveVideo(String input) async {
    try {
      final video = await widget.niconicoService.fetchVideo(input);
      var qualities = video.qualities;
      try {
        qualities = await widget.niconicoService.resolveStreams(
          video.id,
          qualities: qualities,
        );
      } catch (_) {
        qualities = video.qualities;
      }
      final hasStream = qualities.any(
        (q) =>
            (q.videoUrl?.isNotEmpty ?? false) ||
            (q.audioUrl?.isNotEmpty ?? false),
      );
      if (hasStream) {
        return _ResolvedVideo(video, qualities, backendBacked: false);
      }
    } catch (_) {
      // direct path failed entirely — try the backend next
    }

    final service = BackendNiconicoService();
    final info = await service.fetchInfo(input);
    final video = info.toNicoVideoInfo();
    return _ResolvedVideo(video, video.qualities, backendBacked: true);
  }

  Future<void> _openDownloadOptions() async {
    final video = _video;
    if (video == null) return;
    final selection = await Navigator.push<DownloadSelection>(
      context,
      MaterialPageRoute<DownloadSelection>(
        builder: (_) => DownloadOptionsScreen(
          video: video,
          qualities: _qualities,
          defaultQualityId: widget.preferences.defaultQualityId,
          initialType: DownloadType.video,
          preferences: widget.preferences,
          onTranscript: _downloadTranscript,
        ),
      ),
    );
    if (selection == null || !mounted) return;
    await _startSelection(video, selection);
  }

  Future<void> _startSelection(
    NicoVideoInfo video,
    DownloadSelection selection,
  ) async {
    final quality = selection.quality;
    final hasStream = (quality.videoUrl?.isNotEmpty ?? false) ||
        (quality.audioUrl?.isNotEmpty ?? false) ||
        quality.isBackendResolved;
    if (!hasStream) {
      _toast(widget.niconicoService.lastResolveError ??
          'No stream URL was returned — try again on another network.');
      return;
    }
    final request = DownloadRequest(
      video: video,
      quality: selection.quality,
      type: selection.type,
      viaBackend: _backendBacked,
    );
    final jobId = await widget.downloadService.startDownload(request);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DownloadProgressScreen(
          jobId: jobId,
          downloadService: widget.downloadService,
          videoTitle: video.title,
        ),
      ),
    );
  }

  Future<void> _startDownload(NicoVideoInfo video, List<NicoQuality> qualities) async {
    final quality = _pickQuality(qualities);
    if (quality == null) {
      _toast('No downloadable stream found for this video');
      return;
    }
    await _startSelection(
      video,
      DownloadSelection(quality: quality, type: DownloadType.video),
    );
  }

  Future<void> _downloadThumbnail() async {
    final video = _video;
    if (video == null) return;
    if (video.thumbnailUrl.isEmpty) {
      _toast('This video has no thumbnail');
      return;
    }
    final jobId = await widget.downloadService.startThumbnailDownload(video);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DownloadProgressScreen(
          jobId: jobId,
          downloadService: widget.downloadService,
          videoTitle: video.title,
        ),
      ),
    );
    if (!mounted) return;
    _toast('Thumbnail saved to the downloads');
  }

  /// Save/remove the currently previewed video in the watchlist.
  Future<void> _toggleWatchlist() async {
    final video = _video;
    if (video == null) return;
    final wasSaved = widget.preferences.isInWatchlist(video.id);
    await widget.preferences.toggleWatchlist(video);
    if (!mounted) return;
    _toast(wasSaved ? 'Removed from watchlist' : 'Saved to watchlist');
    setState(() {});
  }

  Future<void> _downloadTranscript() async {
    final video = _video;
    if (video == null) return;
    final sourceUrl = video.sourceUrl;
    _toast('Preparing transcript...');

    // Transcripts live on the backend (api.downforge.me) — Whisper transcription.
    final item = await _buildTranscriptViaBackend(sourceUrl);
    if (item != null) {
      if (!mounted) return;
      _toast('${item.title} saved');
      setState(() {});
      return;
    }

    // Server unavailable/failed — fall back to on-device timed-text parsing
    final service = widget.transcriptService ?? TranscriptService();
    try {
      final transcript = await service.buildTranscript(video);
      if (!mounted) return;
      final saved =
          await widget.downloadService.saveTranscript(video, transcript);
      if (!mounted) return;
      _toast('${saved.title} saved');
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      _toast('Could not create the transcript: $error');
    }
  }

  /// Ask the backend to transcribe the video. Returns null when the server is
  /// unavailable or can't transcribe it, so the caller can fall back.
  Future<DownloadItem?> _buildTranscriptViaBackend(String sourceUrl) async {
    final video = _video;
    if (video == null) return null;
    final service = BackendNiconicoService();
    try {
      final jobId = await service.startTranscription(
        sourceUrl,
        language: 'ja',
        format: 'txt',
      );
      final result = await service.waitForJob(jobId);
      final text = result.transcript?.trim() ?? '';
      if (text.isEmpty) return null;
      return await widget.downloadService.saveTranscriptText(
        video,
        text,
        qualityLabel: 'Transcript (server)',
      );
    } catch (_) {
      return null;
    }
  }

  NicoQuality? _pickQuality(List<NicoQuality> qualities) {
    if (qualities.isEmpty) return null;
    final preferredId = widget.preferences.defaultQualityId;
    if (preferredId != 'best') {
      for (final quality in qualities) {
        if (quality.id == preferredId && quality.isAvailable) return quality;
      }
    }
    for (final quality in qualities) {
      if (quality.isAvailable &&
          (quality.videoUrl != null || quality.isBackendResolved)) {
        return quality;
      }
    }
    for (final quality in qualities) {
      if (quality.isAvailable) return quality;
    }
    return null;
  }

  void _openMenu() {
    showModalBottomSheet<void>(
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
            const SizedBox(height: 14),
            _MenuTile(
              icon: Icons.settings_rounded,
              label: AppStrings.settings,
              onTap: () {
                Navigator.pop(context);
                widget.onOpenTab(3);
              },
            ),
            _MenuTile(
              icon: Icons.privacy_tip_rounded,
              label: AppStrings.privacyPolicy,
              onTap: () {
                Navigator.pop(context);
                widget.onOpenTab(3);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  List<DownloadItem> get _recentDownloads => widget.downloadService.history
      .take(3)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final recent = _recentDownloads;
    return ColoredBox(
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  _buildHeadline(),
                  _buildHeroCard(),
                  if (_video != null)
                    MediaPreviewCard(
                      video: _video!,
                      qualities: _qualities,
                      onPlay: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => VideoPlayerScreen(
                            video: _video!,
                            qualities: _qualities,
                            downloadService: widget.downloadService,
                            preferences: widget.preferences,
                            transcriptService: widget.transcriptService,
                          ),
                        ),
                      ),
                      onDownload: _openDownloadOptions,
                      onAudio: _openDownloadOptions,
                      onThumbnail: _downloadThumbnail,
                      onTranscript: _downloadTranscript,
                      isSavedToWatchlist: widget.preferences
                          .isInWatchlist(_video!.id),
                      onToggleWatchlist: _toggleWatchlist,
                    ),
                  if (_error != null) _buildErrorCard(),
                  _buildRecentHeader(),
                  for (final item in recent) _buildRecentRow(item),
                  if (recent.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                      child: _buildRecentEmpty(),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
                    child: Text(
                      AppStrings.responsibleCaption,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_parsing) const _LoadingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      AppStrings.appNamePrefix,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      AppStrings.appNameSuffix,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.forest,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 1),
                Text(
                  AppStrings.forNiconico,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.platformWatchlist,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => WatchlistScreen(
                  preferences: widget.preferences,
                  niconicoService: widget.niconicoService,
                  downloadService: widget.downloadService,
                ),
              ),
            ),
            icon: const Icon(Icons.bookmark_rounded, color: AppColors.forest),
          ),
          IconButton(
            tooltip: AppStrings.settings,
            onPressed: _openMenu,
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _buildHeadline() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.homeHeadline,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontSize: 37,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.3,
              height: 1.02,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          Text(
            AppStrings.homeSub,
            style: TextStyle(
              fontSize: 14.5,
              color: AppColors.textColorLight,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.circular(26),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              AppStrings.startWithLink,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.6,
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              AppStrings.nextOfflineFavorite,
              style: TextStyle(
                fontFamily: AppTheme.displayFontFamily,
                fontSize: 22.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
                height: 1.15,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.forestSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  const Icon(Icons.link_rounded, size: 20, color: Color(0xFFCFD8CE)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _urlController,
                      focusNode: _urlFocus,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _parseAndPreview(),
                      cursorColor: AppColors.lime,
                      decoration: const InputDecoration(
                        hintText: AppStrings.pasteLink,
                        hintStyle: TextStyle(
                          color: Color(0xFF8FA79A),
                          fontWeight: FontWeight.w500,
                          fontSize: 13.5,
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
                  if (_showClear)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                      onPressed: _urlController.clear,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFFB9CDC0),
                      ),
                    ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: _pasteFromClipboard,
                    borderRadius: BorderRadius.circular(999),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Text(
                        AppStrings.paste,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.lime,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _parseAndPreview,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppStrings.findVideo,
                      style: TextStyle(
                        fontSize: 15.5,
                        color: AppColors.forestDeep,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.1,
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded, size: 19, color: AppColors.forestDeep),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.redSoftBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.redSoftBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.redDanger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.redDanger,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          TextButton(
            onPressed: _parseAndPreview,
            child: const Text(
              AppStrings.retry,
              style: TextStyle(
                color: AppColors.redDanger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          const Text(
            AppStrings.recentDownloadsLabel,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: () => widget.onOpenTab(1),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                AppStrings.viewAll,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentRow(DownloadItem item) {
    final isAudio = item.type == MediaType.audio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 0,
        child: InkWell(
          onTap: () => widget.onOpenTab(1),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.chipShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.sage,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isAudio ? Icons.music_note_rounded : Icons.play_arrow_rounded,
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
                      const SizedBox(height: 3),
                      Text(
                        _recentMeta(item),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textColorLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.check_circle_rounded, size: 20, color: AppColors.forest),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _recentMeta(DownloadItem item) {
    final type = switch (item.type) {
      MediaType.video => 'Video',
      MediaType.audio => 'Audio',
      MediaType.image => 'Image',
      MediaType.subtitle => 'Transcript',
    };
    final quality = item.qualityLabel?.trim();
    final size = formatFileSize(item.sizeBytes);
    return [
      type,
      if (quality != null && quality.isNotEmpty) quality,
      size,
    ].join(' · ');
  }

  Widget _buildRecentEmpty() {
    return InkWell(
      onTap: () => widget.onOpenTab(1),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.sage,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            Icon(Icons.download_rounded, size: 20, color: AppColors.forest),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nothing saved yet — your downloads will appear here.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.forestDeep,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.forest),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.sage,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: AppColors.forest),
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded,
            size: 20, color: AppColors.grey),
        onTap: onTap,
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: AppColors.overlayBlack55,
        child: Center(
          child: Container(
            width: 176,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  AppStrings.preparing,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
/// Result of the direct→backend fallback resolution.
class _ResolvedVideo {
  const _ResolvedVideo(
    this.video,
    this.qualities, {
    required this.backendBacked,
  });

  final NicoVideoInfo video;
  final List<NicoQuality> qualities;
  final bool backendBacked;
}
