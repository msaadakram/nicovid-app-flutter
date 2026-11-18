import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../core/app_colors.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
import '../services/backend_niconico_service.dart';
import '../services/transcript_service.dart';
import '../widgets/quality_sheet.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.video,
    required this.qualities,
    required this.downloadService,
    this.preferences,
    this.transcriptService,
  });

  final NicoVideoInfo video;
  final List<NicoQuality> qualities;
  final DownloadService downloadService;
  final PreferencesService? preferences;
  final TranscriptService? transcriptService;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _preparePlayer();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  bool get _backendBacked =>
      widget.qualities.any((q) => q.isBackendResolved);

  List<NicoQuality> get _playableQualities => widget.qualities
      .where((q) => (q.videoUrl ?? '').trim().isNotEmpty)
      .toList();

  String get _selectedQualityLabel {
    final usable = _playableQualities;
    if (usable.isEmpty) return '';
    final index = _selectedIndex.clamp(0, usable.length - 1);
    return usable[index].label;
  }

  Future<void> _preparePlayer() async {
    final url = _streamUrl;
    if (url == null) return;
    await _setController(url);
  }

  Future<void> _setController(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onControllerChanged);
      setState(() => _controller = controller);
    } catch (_) {
      await controller.dispose();
      if (mounted) setState(() => _controller = null);
    }
  }

  Future<void> _switchQuality() async {
    final usable = _playableQualities;
    if (usable.length < 2) return;
    final selected = await showModalBottomSheet<NicoQuality>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Quality',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final quality in usable)
              ListTile(
                title: Text(quality.label),
                trailing: quality == usable[_selectedIndex.clamp(0, usable.length - 1)]
                    ? const Icon(Icons.check_rounded, color: AppColors.forest)
                    : null,
                onTap: () => Navigator.pop(context, quality),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final index = usable.indexOf(selected);
    if (index < 0) return;
    final url = usable[index].videoUrl;
    if (url == null || url.trim().isEmpty) return;
    setState(() {
      _selectedIndex = index;
      _controller?.dispose();
      _controller = null;
    });
    await _setController(url);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  String? get _streamUrl {
    final usable = _playableQualities;
    if (usable.isEmpty) return null;
    final index = _selectedIndex.clamp(0, usable.length - 1);
    return usable[index].videoUrl;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (controller != null && controller.value.isInitialized)
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            )
          else
            _buildPlaceholder(),
          Positioned(
            top: 16,
            left: 16,
            child: _CircleButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            top: 16,
            right: 14,
            child: Column(
              children: [
                _CircleButton(
                  icon: widget.preferences != null &&
                          widget.preferences!.isInWatchlist(widget.video.id)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onTap: _toggleWatchlist,
                ),
                const SizedBox(height: 14),
                if (_playableQualities.isNotEmpty)
                  _CircleButton(
                    label: _selectedQualityLabel,
                    onTap: _switchQuality,
                  ),
                if (_playableQualities.isNotEmpty)
                  const SizedBox(height: 14),
                _CircleButton(
                  icon: Icons.graphic_eq_rounded,
                  onTap: () => _download(initialType: DownloadType.audio),
                ),
                const SizedBox(height: 14),
                _CircleButton(
                  icon: Icons.image_rounded,
                  onTap: _downloadThumbnail,
                ),
                const SizedBox(height: 14),
                _CircleButton(
                  icon: Icons.share_rounded,
                  onTap: _share,
                ),
                const SizedBox(height: 14),
                _CircleButton(
                  icon: Icons.more_vert_rounded,
                  onTap: _showMore,
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            bottom: 96,
            right: 90,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.video.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: Color(0xCC000000), blurRadius: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: const Color(0xFF111827),
                      child: const Icon(Icons.person_rounded,
                          color: Colors.white54, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.video.channelName.isEmpty
                            ? 'Niconico'
                            : widget.video.channelName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: Color(0xCC000000), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: AppColors.overlayBlack60,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.video.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFEAEAEA),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: controller != null &&
                                controller.value.isInitialized
                            ? VideoProgressIndicator(
                                controller,
                                allowScrubbing: true,
                                colors: const VideoProgressColors(
                                  playedColor: Colors.white,
                                  bufferedColor: Color(0x66FFFFFF),
                                  backgroundColor: Color(0x33FFFFFF),
                                ),
                              )
                            : const LinearProgressIndicator(
                                value: 0,
                                backgroundColor: Color(0x33FFFFFF),
                              ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _timeLabel(controller),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _download,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Download this video'),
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: const Color(0x2AFFFFFF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x4DFFFFFF), width: 1.5),
            ),
            child: const Icon(Icons.smart_display_rounded,
                color: Colors.white, size: 40),
          ),
          const SizedBox(height: 16),
          const Text(
            'Preview is unavailable for this video',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'Download it to watch in HD',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }


  Future<void> _download({DownloadType initialType = DownloadType.video}) async {
    final selection = await showQualitySheet(
      context,
      qualities: widget.qualities,
      defaultQualityId:
          widget.preferences?.defaultQualityId ?? 'best',
      initialType: initialType,
      preferences: widget.preferences,
      durationSeconds: widget.video.durationSeconds,
    );
    if (selection == null || !mounted) return;
    await widget.downloadService.startDownload(
      DownloadRequest(
        video: widget.video,
        quality: selection.quality,
        type: selection.type,
        viaBackend: _backendBacked,
      ),
    );
    if (!mounted) return;
    _toast(
      selection.isAudio ? 'Audio download started' : 'Download started',
    );
  }

  Future<void> _downloadThumbnail() async {
    if (widget.video.thumbnailUrl.isEmpty) {
      _toast('This video has no thumbnail');
      return;
    }
    await widget.downloadService.startThumbnailDownload(widget.video);
    if (!mounted) return;
    _toast('Thumbnail saved to the downloads');
  }

  Future<void> _downloadTranscript() async {
    final video = widget.video;
    _toast('Preparing transcript...');

    // Transcripts live on the backend — Whisper/Groq transcription.
    try {
      final service = BackendNiconicoService();
      final jobId = await service.startTranscription(
        video.sourceUrl,
        language: widget.preferences?.audioFormat == 'm4a' ? 'ja' : 'ja',
        format: 'txt',
      );
      final result = await service.waitForJob(jobId);
      final text = result.transcript?.trim() ?? '';
      if (text.isEmpty) {
        throw Exception('The server returned an empty transcript');
      }
      final item = await widget.downloadService.saveTranscriptText(
        video,
        text,
        qualityLabel: 'Transcript (server)',
      );
      if (!mounted) return;
      _toast('${item.title} saved');
      return;
    } catch (_) {
      // Backend unavailable/failed — fall back to on-device captions.
    }

    final service = widget.transcriptService ?? TranscriptService();
    try {
      final transcript = await service.buildTranscript(widget.video);
      if (!mounted) return;
      final item = await widget.downloadService
          .saveTranscript(widget.video, transcript);
      if (!mounted) return;
      _toast('${item.title} saved');
    } catch (error) {
      if (!mounted) return;
      _toast('Could not create the transcript: $error');
    }
  }

  Future<void> _share() async {
    await SharePlus.instance.share(
      ShareParams(text: widget.video.sourceUrl),
    );
  }

  void _showMore() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.copy_rounded,
                  color: AppColors.purpleAccent),
              title: const Text('Copy Video Text'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: widget.video.description));
                Navigator.pop(context);
                _toast('Description copied');
              },
            ),
            ListTile(
              leading: const Icon(Icons.tag_rounded, color: AppColors.pinkAccent),
              title: const Text('Copy Hashtag'),
              onTap: () {
                final tags =
                    widget.video.tags.map((tag) => '#$tag').join(' ');
                Clipboard.setData(ClipboardData(text: tags));
                Navigator.pop(context);
                _toast('Tags copied');
              },
            ),
            ListTile(
              leading: const Icon(Icons.article_rounded,
                  color: AppColors.purpleAccent),
              title: const Text('Download Transcript'),
              subtitle: const Text(
                'Subtitles, comments or video details as text',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(context);
                _downloadTranscript();
              },
            ),
            ListTile(
              leading: const Icon(Icons.image_rounded, color: AppColors.pinkAccent),
              title: const Text('Download Thumbnail'),
              onTap: () {
                Navigator.pop(context);
                _downloadThumbnail();
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_rounded,
                  color: Color(0xFFF97316)),
              title: const Text('Copy Download Folder Path'),
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(text: 'Internal Storage/NicoVid'),
                );
                Navigator.pop(context);
                _toast('Download folder path copied');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _timeLabel(VideoPlayerController? controller) {
    if (controller == null || !controller.value.isInitialized) {
      return '00:00/00:00';
    }
    final position = controller.value.position;
    final duration = controller.value.duration;
    return '${_format(position)}/${_format(duration)}';
  }

  static String _format(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _toggleWatchlist() async {
    final preferences = widget.preferences;
    if (preferences == null) return;
    final wasSaved = preferences.isInWatchlist(widget.video.id);
    await preferences.toggleWatchlist(widget.video);
    if (!mounted) return;
    _toast(wasSaved ? 'Removed from watchlist' : 'Saved to watchlist');
    setState(() {});
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    this.icon,
    this.label,
    this.onTap,
  });

  final IconData? icon;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: Color(0x4D000000),
        shape: BoxShape.circle,
        border: Border.fromBorderSide(
          BorderSide(color: Color(0x26FFFFFF)),
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Center(
          child: label != null
              ? Text(
                  label!,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
