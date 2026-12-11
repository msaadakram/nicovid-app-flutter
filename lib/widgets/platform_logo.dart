import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_colors.dart';
import '../models/media_platform.dart';

/// Displays a bundled, official platform mark with its brand color.
class PlatformLogo extends StatelessWidget {
  const PlatformLogo({
    super.key,
    required this.platform,
    this.size = 30,
    this.color,
  });

  final MediaPlatform platform;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Color(platform.brandColor);
    // Universal has no single brand mark (and no bundled asset): use a globe
    // icon instead of referencing a missing SVG file.
    if (platform.id == MediaPlatforms.universalId) {
      return Semantics(
        image: true,
        label: '${platform.name} logo',
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(Icons.language_rounded, size: size, color: tint),
        ),
      );
    }
    final asset = platform.logoAsset;
    final child = asset.toLowerCase().endsWith('.svg')
        ? SvgPicture.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
            placeholderBuilder: (_) => _fallback(),
          )
        : Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _fallback(),
          );

    return Semantics(
      image: true,
      label: '${platform.name} logo',
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _fallback() => Center(
    child: Text(
      platform.name.characters.first,
      style: const TextStyle(
        color: AppColors.forest,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
