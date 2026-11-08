import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../core/app_colors.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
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
  bool _showCoachMark = true;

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

  Future<void> _preparePlayer() async {
    final url = _streamUrl;
    if (url == null) return;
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
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  String? get _streamUrl {
    for (final quality in widget.qualities) {
      final url = quality.videoUrl;
      if (url != null && url.isNotEmpty) return url;
    }
    return null;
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
                  label: 'FHD+',
                  background: const LinearGradient(
                    colors: [Color(0xFF0284C7), Color(0xFF06B6D4)],
                  ),
                  onTap: () => _toast('Best available quality selected'),
                ),
                const SizedBox(height: 14),
                _CircleButton(
                  icon: Icons.wallpaper_rounded,
                  onTap: () => _toast('Set as wallpaper after download'),
                ),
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
          if (_showCoachMark) _buildCoachMark(),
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

  Widget _buildCoachMark() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showCoachMark = false),
        child: Container(
          color: const Color(0xD9000000),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: const Color(0x2AFFFFFF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0x4DFFFFFF),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(Icons.download_rounded,
                        color: Colors.white, size: 48),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Save in Full HD',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap the button below to download this video, then share it or extract the audio track.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFFE2E8F0),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => setState(() => _showCoachMark = false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.colorPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Got It',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
    );
    if (selection == null || !mounted) return;
    await widget.downloadService.startDownload(
      DownloadRequest(
        video: widget.video,
        quality: selection.quality,
        type: selection.type,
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
    final service = widget.transcriptService ?? TranscriptService();
    _toast('Preparing transcript...');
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
              title: const Text('View File Location'),
              onTap: () {
                Navigator.pop(context);
                _toast('Downloads are stored in Internal Storage/NicoVid');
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
    this.background,
  });

  final IconData? icon;
  final String? label;
  final VoidCallback? onTap;
  final Gradient? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: background == null ? const Color(0x4D000000) : null,
        gradient: background,
        shape: BoxShape.circle,
        border: background == null
            ? Border.all(color: const Color(0x26FFFFFF))
            : null,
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
