import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Subtle brand-tinted background: whisper-neutral base with soft violet
/// glows in opposite corners. Wrap a screen body to get the modern NicoVid
/// canvas without heavy gradients.
class SoftBackground extends StatelessWidget {
  const SoftBackground({
    super.key,
    required this.child,
    this.glow = true,
  });

  final Widget child;

  /// Turn the corner glows off for plain screens (list views benefit least).
  final bool glow;

  @override
  Widget build(BuildContext context) {
    if (!glow) {
      return ColoredBox(color: AppColors.bg, child: child);
    }
    return ColoredBox(
      color: AppColors.bg,
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -90,
            child: _glow(340, const Color(0x1F7C3AED)),
          ),
          Positioned(
            top: 220,
            left: -140,
            child: _glow(300, const Color(0x14C026D3)),
          ),
          Positioned(
            bottom: -150,
            right: -120,
            child: _glow(360, const Color(0x149333EA)),
          ),
          child,
        ],
      ),
    );
  }

  static Widget _glow(double size, Color color) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
