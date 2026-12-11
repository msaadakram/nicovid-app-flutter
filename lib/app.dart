import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_strings.dart';
import 'core/app_theme.dart';
import 'models/media_platform.dart';
import 'screens/home_shell.dart';
import 'screens/language_screen.dart';
import 'screens/splash_screen.dart';
import 'services/download_service.dart';
import 'services/niconico_service.dart';
import 'services/preferences_service.dart';

class NicoVidApp extends StatefulWidget {
  const NicoVidApp({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;

  @override
  State<NicoVidApp> createState() => _NicoVidAppState();
}

class _NicoVidAppState extends State<NicoVidApp> {
  late AppLanguage _language;
  late bool _chosen;

  /// True once the app has booted past the splash (or past the first-launch
  /// language picker) so a language change returns straight to the home tab.
  bool _booted = false;

  /// A Niconico link received before the first-launch language choice. It is
  /// handed to the home screen once the user picks a language.
  String? _pendingInitialUrl;

  @override
  void initState() {
    super.initState();
    _language = widget.preferences.appLanguage;
    _chosen = widget.preferences.hasChosenLanguage;
    AppStrings.language = _language;
    widget.preferences.addListener(_onPreferencesChanged);
  }

  @override
  void dispose() {
    widget.preferences.removeListener(_onPreferencesChanged);
    super.dispose();
  }

  void _onPreferencesChanged() {
    final language = widget.preferences.appLanguage;
    final chosen = widget.preferences.hasChosenLanguage;
    if (language == _language && chosen == _chosen) return;
    setState(() {
      _language = language;
      _chosen = chosen;
      _booted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Every screen reads its copy from AppStrings, so keep the active
    // language in sync before building the tree.
    AppStrings.language = _language;

    return MaterialApp(
      key: ValueKey<String>('nicovid-${_language.code}-$_booted'),
      title: 'NicoVid',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: _language.locale,
      supportedLocales: const [Locale('en'), Locale('ja')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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

        // The language choice always comes first, even when the app was opened
        // from a Niconico link. Keep that link for the home screen afterwards.
        if (!_chosen) {
          if (isSupportedMediaLink(name)) _pendingInitialUrl = name;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => LanguageScreen(preferences: widget.preferences),
          );
        }

        final initialUrl = isSupportedMediaLink(name)
            ? name
            : _pendingInitialUrl;
        if (initialUrl != null) {
          _pendingInitialUrl = null;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => HomeShell(
              preferences: widget.preferences,
              niconicoService: widget.niconicoService,
              downloadService: widget.downloadService,
              initialUrl: initialUrl,
            ),
          );
        }
        if (_booted) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => HomeShell(
              preferences: widget.preferences,
              niconicoService: widget.niconicoService,
              downloadService: widget.downloadService,
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SplashScreen(
            preferences: widget.preferences,
            niconicoService: widget.niconicoService,
            downloadService: widget.downloadService,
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

/// True for NicoNico deep links and every named website platform registered in
/// the Android manifest. Other Universal URLs can always be pasted in Home.
bool isSupportedMediaLink(String value) =>
    isNiconicoLink(value) || MediaPlatforms.isKnownDeepLink(value);
