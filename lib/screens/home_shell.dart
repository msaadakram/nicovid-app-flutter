import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/transcript_service.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'transcripts_screen.dart';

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
          DownloadsScreen(
            preferences: widget.preferences,
            downloadService: widget.downloadService,
          ),
          TranscriptsScreen(
            preferences: widget.preferences,
            downloadService: widget.downloadService,
            niconicoService: widget.niconicoService,
          ),
          SettingsScreen(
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
        height: 68,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x38000000),
              blurRadius: 24,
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
              icon: Icons.download_rounded,
              label: AppStrings.navDownloads,
              active: currentIndex == 1,
              onTap: () => onSelected(1),
            ),
            _NavItem(
              icon: Icons.notes_rounded,
              label: AppStrings.navTranscripts,
              active: currentIndex == 2,
              onTap: () => onSelected(2),
            ),
            _NavItem(
              icon: Icons.settings_rounded,
              label: AppStrings.navSettings,
              active: currentIndex == 3,
              onTap: () => onSelected(3),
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
    const activeText = AppColors.forestDeep;
    const inactiveText = Color(0xFFDCE5DC);
    return Expanded(
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          splashColor: Colors.white.withValues(alpha: 0.12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: active ? AppColors.lime : Colors.transparent,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: active ? activeText : inactiveText,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: active ? activeText : inactiveText,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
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
