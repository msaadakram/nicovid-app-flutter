import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_theme.dart';
import 'screens/home_shell.dart';
import 'screens/splash_screen.dart';
import 'services/download_service.dart';
import 'services/niconico_service.dart';
import 'services/preferences_service.dart';
import 'services/transcript_service.dart';

class NicoVidApp extends StatelessWidget {
  const NicoVidApp({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
    this.transcriptService,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;
  final TranscriptService? transcriptService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NicoVid',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';
        if (isNiconicoLink(name)) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => HomeShell(
              preferences: preferences,
              niconicoService: niconicoService,
              downloadService: downloadService,
              transcriptService: transcriptService,
              initialUrl: name,
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SplashScreen(
            preferences: preferences,
            niconicoService: niconicoService,
            downloadService: downloadService,
            transcriptService: transcriptService,
          ),
        );
      },
    );
  }
}

/// True when the value points to a Niconico watch page or deep link.
bool isNiconicoLink(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null) return false;
  if (uri.scheme == 'nicovideo') return true;
  if (!uri.host.toLowerCase().contains('nicovideo.jp')) return false;
  return uri.path.contains('/watch/');
}
