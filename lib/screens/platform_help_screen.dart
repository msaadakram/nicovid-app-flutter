import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/media_platform.dart';
import '../widgets/platform_logo.dart';

/// A per-platform help page: how to open/share a link, what formats work, and
/// a shortcut back to Home with this platform selected.
class PlatformHelpScreen extends StatelessWidget {
  const PlatformHelpScreen({super.key, required this.platform});

  final MediaPlatform platform;

  static const Map<String, String> exampleUrls = <String, String>{
    'niconico': 'https://www.nicovideo.jp/watch/sm9',
    'tiktok': 'https://www.tiktok.com/@creator/video/1234567890',
    'instagram': 'https://www.instagram.com/reel/ABC123/',
    'facebook': 'https://www.facebook.com/watch/?v=123456789',
    'twitter': 'https://x.com/creator/status/1234567890',
    'bilibili': 'https://www.bilibili.com/video/BV1xx411c7mD',
    'twitch': 'https://www.twitch.tv/videos/123456789',
    'kick': 'https://kick.com/channel/videos/123',
    'soundcloud': 'https://soundcloud.com/artist/track-name',
    'vimeo': 'https://vimeo.com/123456789',
    'reddit': 'https://www.reddit.com/r/funny/comments/abc/title/',
    'dailymotion': 'https://www.dailymotion.com/video/x123abc',
    'snapchat': 'https://www.snapchat.com/spotlight/ABC123',
    'linkedin': 'https://www.linkedin.com/posts/creator_123',
    'pinterest': 'https://www.pinterest.com/pin/123456789/',
    'twitcasting': 'https://twitcasting.tv/creator/movie/123',
    'threads': 'https://www.threads.net/@creator/post/ABC123',
    'bluesky': 'https://bsky.app/profile/creator/post/abc',
    'rumble': 'https://rumble.com/v123-video-title.html',
    'vk': 'https://vk.com/video-123_456',
    'okru': 'https://ok.ru/video/123456789',
    'tumblr': 'https://www.tumblr.com/creator/123456789',
    'streamable': 'https://streamable.com/abc123',
    'loom': 'https://www.loom.com/share/abc123',
    'bandcamp': 'https://artist.bandcamp.com/track/song',
    'mixcloud': 'https://www.mixcloud.com/artist/mix-name/',
    'ted': 'https://www.ted.com/talks/example_talk',
    'imgur': 'https://imgur.com/gallery/abc123',
    '9gag': 'https://9gag.com/gag/abc123',
    'odysee': 'https://odysee.com/@creator/video-title',
    'coub': 'https://coub.com/view/abc123',
    'medal': 'https://medal.tv/games/game/clips/abc123',
  };

  String get _example =>
      exampleUrls[platform.id] ?? 'https://${platform.domains.first}/...';

  Future<void> _openOfficialSite(BuildContext context) async {
    final uri = Uri.parse('https://${platform.domains.first}');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) _showError(context);
    } catch (_) {
      if (context.mounted) _showError(context);
    }
  }

  void _showError(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.platformHelpNoBrowser)));
  }

  @override
  Widget build(BuildContext context) {
    final tint = Color(platform.brandColor);
    final outputs = <String>[
      if (!platform.audioOnly) AppStrings.typeVideo,
      AppStrings.typeAudio,
      AppStrings.thumbnailLabel,
      AppStrings.typeTranscript,
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(platform.name),
        leading: IconButton(
          tooltip: AppStrings.cancel,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: tint.withValues(alpha: 0.18)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: PlatformLogo(platform: platform, size: 44),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            platform.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            platform.audioOnly
                                ? AppStrings.typeAudio
                                : AppStrings.easyToDownloadSubtitle,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textColorLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _SectionLabel(AppStrings.platformHelpHow),
              const SizedBox(height: 8),
              _HelpStep(number: '1', text: AppStrings.platformHelpStep1),
              _HelpStep(number: '2', text: AppStrings.platformHelpStep2),
              _HelpStep(number: '3', text: AppStrings.platformHelpStep3),
              const SizedBox(height: 18),
              _SectionLabel(AppStrings.platformHelpSupported),
              const SizedBox(height: 8),
              _InfoCard(
                children: [
                  Text(
                    platform.domains.join('  ·  '),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppStrings.platformHelpExample}:',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    _example,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SectionLabel(AppStrings.platformHelpOutputs),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final output in outputs)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sage,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        output,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forestDeep,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                platform.audioOnly
                    ? AppStrings.platformHelpAudioFirst
                    : platform.usesDedicatedApi
                    ? AppStrings.platformHelpDedicated
                    : AppStrings.platformHelpUniversal,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textColorLight,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.platformHelpPublicOnly,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded),
                label: Text(AppStrings.platformHelpUse),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _openOfficialSite(context),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(AppStrings.platformHelpOfficial),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
      letterSpacing: AppStrings.labelLetterSpacing(1.6),
      color: AppColors.textMuted,
    ),
  );
}

class _HelpStep extends StatelessWidget {
  const _HelpStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.forest,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}
