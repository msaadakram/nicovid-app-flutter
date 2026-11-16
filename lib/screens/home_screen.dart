import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/nico_video.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/transcript_service.dart';
import '../widgets/download_progress_sheet.dart';
import '../widgets/media_preview_card.dart';
import '../widgets/platform_pill.dart';
import '../widgets/quality_sheet.dart';
import '../widgets/soft_background.dart';
import '../widgets/tutorial_card.dart';
import '../widgets/vip_banner_card.dart';
import 'rewards_screen.dart';
import 'settings_screen.dart';
import 'video_player_screen.dart';
import 'vip_screen.dart';

enum HomeMode { video, live, watchlist }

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

  HomeMode _mode = HomeMode.video;
  NicoVideoInfo? _video;
  List<NicoQuality> _qualities = const [];
  bool _parsing = false;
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
    });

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
      if (!mounted) return;
      final hasStream = qualities.any(
        (q) =>
            (q.videoUrl?.isNotEmpty ?? false) ||
            (q.audioUrl?.isNotEmpty ?? false),
      );
      final hint = widget.niconicoService.lastResolveError;
      setState(() {
        _video = video;
        _qualities = qualities;
        _parsing = false;
        _error = (!hasStream && hint != null && hint.isNotEmpty) ? hint : null;
      });
      widget.preferences.addParseHistory(input);
      if (widget.preferences.autoDownload) {
        _startDownload(video, qualities);
      }
    } on NicoException catch (error) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _error = 'Something went wrong while fetching this video.';
      });
    }
  }

  Future<void> _openQualitySheet({DownloadType initialType = DownloadType.video}) async {
    final video = _video;
    if (video == null) return;
    final selection = await showQualitySheet(
      context,
      qualities: _qualities,
      defaultQualityId: widget.preferences.defaultQualityId,
      initialType: initialType,
      preferences: widget.preferences,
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
        (quality.audioUrl?.isNotEmpty ?? false);
    if (!hasStream) {
      _toast(widget.niconicoService.lastResolveError ??
          'No stream URL was returned for this quality. Niconico may be blocking the request — try again on another network.');
      return;
    }
    final request = DownloadRequest(
      video: video,
      quality: selection.quality,
      type: selection.type,
    );
    final jobId = await widget.downloadService.startDownload(request);
    if (!mounted) return;
    await showDownloadProgressSheet(
      context,
      jobId: jobId,
      downloadService: widget.downloadService,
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
    await showDownloadProgressSheet(
      context,
      jobId: jobId,
      downloadService: widget.downloadService,
    );
    if (!mounted) return;
    _toast('Thumbnail saved to the downloads');
  }

  Future<void> _downloadTranscript() async {
    final video = _video;
    if (video == null) return;
    final service = widget.transcriptService ?? TranscriptService();
    _toast('Preparing transcript...');
    try {
      final transcript = await service.buildTranscript(video);
      if (!mounted) return;
      final item = await widget.downloadService.saveTranscript(video, transcript);
      if (!mounted) return;
      _toast('${item.title} saved');
    } catch (error) {
      if (!mounted) return;
      _toast('Could not create the transcript: $error');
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
      if (quality.isAvailable && quality.videoUrl != null) return quality;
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            _MenuTile(
              icon: Icons.settings_rounded,
              label: AppStrings.settings,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(
                      preferences: widget.preferences,
                      downloadService: widget.downloadService,
                    ),
                  ),
                );
              },
            ),
            _MenuTile(
              icon: Icons.workspace_premium_rounded,
              label: AppStrings.goPremium,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => VipScreen(preferences: widget.preferences),
                  ),
                );
              },
            ),
            _MenuTile(
              icon: Icons.card_giftcard_rounded,
              label: AppStrings.rewardsTitle,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => RewardsScreen(preferences: widget.preferences),
                  ),
                );
              },
            ),
            _MenuTile(
              icon: Icons.privacy_tip_rounded,
              label: AppStrings.privacyPolicy,
              onTap: () {
                Navigator.pop(context);
                _toast('Privacy policy is available in Settings');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SoftBackground(
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  _buildPlatformBar(),
                  _buildInputCard(),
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
                      onDownload: _openQualitySheet,
                      onAudio: () =>
                          _openQualitySheet(initialType: DownloadType.audio),
                      onThumbnail: _downloadThumbnail,
                      onTranscript: _downloadTranscript,
                    ),
                  if (_error != null) _buildErrorCard(),
                  TutorialCard(
                    onMore: () => showTutorialDialog(context),
                  ),
                  VipBannerCard(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => VipScreen(preferences: widget.preferences),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_parsing) const _LoadingOverlay(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      AppStrings.appNamePrefix,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.textColor,
                      ),
                    ),
                    Text(
                      AppStrings.appNameSuffix,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.colorPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  AppStrings.tagline,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _HeaderAction(
            tooltip: AppStrings.rewardsTitle,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => RewardsScreen(preferences: widget.preferences),
              ),
            ),
            icon: Icons.card_giftcard_rounded,
          ),
          const SizedBox(width: 8),
          _VipChip(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => VipScreen(preferences: widget.preferences),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _HeaderAction(
            tooltip: AppStrings.settings,
            onPressed: _openMenu,
            icon: Icons.more_vert_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: PlatformPill(
              icon: Icons.play_circle_fill_rounded,
              title: AppStrings.platformNiconico,
              subtitle: AppStrings.platformNiconicoSub,
              color: AppColors.nicoPink,
              subtitleColor: AppColors.nicoPinkDark,
              background: const Color(0xFFFFF1F6),
              selected: _mode == HomeMode.video,
              onTap: () => setState(() => _mode = HomeMode.video),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: PlatformPill(
              icon: Icons.sensors_rounded,
              title: AppStrings.platformLive,
              subtitle: AppStrings.platformLiveSub,
              color: AppColors.nicoBlue,
              subtitleColor: AppColors.nicoBlueDark,
              background: const Color(0xFFEFF6FF),
              selected: _mode == HomeMode.live,
              onTap: () => setState(() => _mode = HomeMode.live),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: PlatformPill(
              icon: Icons.bookmark_rounded,
              title: AppStrings.platformWatchlist,
              subtitle: AppStrings.platformWatchlistSub,
              color: AppColors.nicoGreen,
              subtitleColor: AppColors.nicoGreenDark,
              background: const Color(0xFFECFDF5),
              selected: _mode == HomeMode.watchlist,
              onTap: () {
                setState(() => _mode = HomeMode.watchlist);
                widget.onOpenTab(1);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                const Icon(Icons.link_rounded, size: 21, color: AppColors.colorPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    focusNode: _urlFocus,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textColor,
                      fontWeight: FontWeight.w600,
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _parseAndPreview(),
                    decoration: InputDecoration(
                      hintText: _mode == HomeMode.live
                          ? 'Paste Niconico live link here...'
                          : AppStrings.pasteLink,
                      hintStyle: const TextStyle(
                        color: AppColors.textMuted,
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
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    onPressed: () => _urlController.clear(),
                    icon: const Icon(Icons.close_rounded,
                        size: 18, color: AppColors.textMuted),
                  ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: _pasteFromClipboard,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    margin: const EdgeInsets.all(5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: const BoxDecoration(
                      color: AppColors.colorPrimarySoft,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    child: const Text(
                      AppStrings.paste,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.colorPrimaryDark,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _parseAndPreview,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 50,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.buttonGradientStart,
                    AppColors.buttonGradientCenter,
                    AppColors.buttonGradientEnd,
                  ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D9333EA),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_downward_rounded, size: 19, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    AppStrings.download,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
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
              ),
            ),
          ),
          TextButton(
            onPressed: _parseAndPreview,
            child: const Text(
              AppStrings.retry,
              style: TextStyle(
                color: AppColors.colorPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VipChip extends StatelessWidget {
  const _VipChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [
              AppColors.goldGradientStart,
              AppColors.goldGradientCenter,
              AppColors.goldGradientEnd,
            ],
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded,
                size: 15, color: AppColors.goldBright),
            SizedBox(width: 4),
            Text(
              AppStrings.vipCapsule,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.goldBright,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          splashColor: AppColors.colorPrimary.withValues(alpha: 0.12),
          child: Ink(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Center(
              child: Icon(icon, size: 20, color: AppColors.darkGrey),
            ),
          ),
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
            color: AppColors.colorPrimarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: AppColors.colorPrimaryDark),
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
            color: AppColors.textColor,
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
        color: AppColors.overlayBlack60,
        child: Center(
          child: Container(
            width: 180,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: 12),
                const Text(
                  AppStrings.preparing,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textColor,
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
