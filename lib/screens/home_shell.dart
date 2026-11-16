import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/transcript_service.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'watchlist_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
    this.transcriptService,
    this.initialUrl,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;
  final TranscriptService? transcriptService;
  final String? initialUrl;

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _index = 0;

  void goToTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            preferences: widget.preferences,
            niconicoService: widget.niconicoService,
            downloadService: widget.downloadService,
            onOpenTab: goToTab,
            transcriptService: widget.transcriptService,
            initialUrl: widget.initialUrl,
          ),
          WatchlistScreen(
            preferences: widget.preferences,
            niconicoService: widget.niconicoService,
            downloadService: widget.downloadService,
          ),
          DownloadsScreen(
            preferences: widget.preferences,
            downloadService: widget.downloadService,
          ),
        ],
      ),
      bottomNavigationBar: _BottomNavBar(
        currentIndex: _index,
        onSelected: goToTab,
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({required this.currentIndex, required this.onSelected});

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F0F172A),
              blurRadius: 28,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_rounded,
              label: AppStrings.navHome,
              active: currentIndex == 0,
              onTap: () => onSelected(0),
            ),
            _NavItem(
              icon: Icons.bookmark_rounded,
              label: AppStrings.navStatus,
              active: currentIndex == 1,
              onTap: () => onSelected(1),
            ),
            _NavItem(
              icon: Icons.download_rounded,
              label: AppStrings.navDownloads,
              active: currentIndex == 2,
              onTap: () => onSelected(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.colorPrimaryDark : AppColors.bottomNavInactive;
    return Expanded(
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.colorPrimary.withValues(alpha: 0.12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? AppColors.colorPrimarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: color,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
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
