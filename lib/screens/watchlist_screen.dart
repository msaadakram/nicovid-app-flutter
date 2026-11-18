import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../widgets/empty_state.dart';
import 'home_screen.dart';
import 'video_player_screen.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  @override
  void initState() {
    super.initState();
    widget.preferences.addListener(_onPreferencesChanged);
  }

  @override
  void dispose() {
    widget.preferences.removeListener(_onPreferencesChanged);
    super.dispose();
  }

  void _onPreferencesChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.preferences.watchlist;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(bottom: BorderSide(color: AppColors.divider)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.greenSoftBg,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppColors.greenSoftBorder),
                  ),
                  child: const Icon(Icons.bookmark_rounded,
                      size: 19, color: AppColors.nicoGreen),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        AppStrings.platformWatchlist,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${items.length} saved videos',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textColorLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceTint,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                  ),
                  child: Text(
                    '${items.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkGreyBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? _emptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _WatchlistTile(
                      video: items[index],
                      preferences: widget.preferences,
                      downloadService: widget.downloadService,
                      niconicoService: widget.niconicoService,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return const EmptyState(
      icon: Icons.bookmark_rounded,
      title: 'Your watchlist is empty',
      message: 'Save Niconico videos to keep them ready for download.',
      accent: AppColors.nicoGreen,
      softAccent: AppColors.greenSoftBg,
    );
  }
}

class _WatchlistTile extends StatelessWidget {
  const _WatchlistTile({
    required this.video,
    required this.preferences,
    required this.downloadService,
    required this.niconicoService,
  });

  final NicoVideoInfo video;
  final PreferencesService preferences;
  final DownloadService downloadService;
  final NiconicoService niconicoService;
  bool get _canPlay => video.qualities.any(
        (q) => (q.videoUrl ?? '').trim().isNotEmpty,
      );

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _onTap(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 96,
              height: 56,
              child: video.thumbnailUrl.isEmpty
                  ? Container(color: const Color(0xFF111827))
                  : CachedNetworkImage(
                      imageUrl: video.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) =>
                          Container(color: const Color(0xFF111827)),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (video.channelName.isNotEmpty) video.channelName,
                    _formatDuration(video.durationSeconds),
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => preferences.toggleWatchlist(video),
            icon: const Icon(Icons.bookmark_remove_rounded,
                size: 20, color: AppColors.textColorLight),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context) async {
    if (_canPlay) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => VideoPlayerScreen(
            video: video,
            qualities: video.qualities,
            downloadService: downloadService,
            preferences: preferences,
          ),
        ),
      );
      return;
    }
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Open at Home to download'),
        content: const Text(
          'This video is saved, but it is not streamable from the watchlist. '
          'Opening Home will load it so you can preview and download it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (open == true && context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(
            preferences: preferences,
            niconicoService: niconicoService,
            downloadService: downloadService,
            onOpenTab: (_) {},
            initialUrl: video.sourceUrl,
          ),
        ),
        (route) => route.isFirst,
      );
    }
  }

  static String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }
}
