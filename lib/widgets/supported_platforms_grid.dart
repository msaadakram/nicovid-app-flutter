import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/media_platform.dart';
import 'platform_logo.dart';

/// A complete, offline-capable directory of the website's named platforms.
class SupportedPlatformsGrid extends StatelessWidget {
  const SupportedPlatformsGrid({super.key, this.onPlatformTap});

  final ValueChanged<MediaPlatform>? onPlatformTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.supportedPlatformsLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: AppStrings.labelLetterSpacing(1.8),
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  AppStrings.supportedPlatformsSubtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textColorLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600
                  ? 6
                  : constraints.maxWidth >= 460
                  ? 5
                  : constraints.maxWidth < 300
                  ? 3
                  : 4;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: MediaPlatforms.supported.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (context, index) => _PlatformTile(
                  platform: MediaPlatforms.supported[index],
                  onTap: onPlatformTap == null
                      ? null
                      : () => onPlatformTap!(MediaPlatforms.supported[index]),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.travel_explore_rounded,
                  size: 19,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    AppStrings.universalSupportCaption,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AppColors.forestSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformTile extends StatelessWidget {
  const _PlatformTile({required this.platform, this.onTap});

  final MediaPlatform platform;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(platform.brandColor);
    return Semantics(
      label: '${platform.name} supported',
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          key: ValueKey<String>('platform-${platform.id}'),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
          decoration: BoxDecoration(
            color: brandColor.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: brandColor.withValues(alpha: 0.13)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PlatformLogo(platform: platform, size: 30),
              const SizedBox(height: 7),
              Text(
                platform.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.15,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
