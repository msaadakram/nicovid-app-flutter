import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/app_strings.dart';
import 'services/download_service.dart';
import 'services/niconico_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final preferences = await PreferencesService.load();
  // Apply the saved language before the first frame so every screen starts
  // in the right language.
  AppStrings.language = preferences.appLanguage;
  final niconicoService = NiconicoService();
  final downloadService = DownloadService(preferences: preferences);
  await downloadService.loadHistory();

  runApp(
    NicoVidApp(
      preferences: preferences,
      niconicoService: niconicoService,
      downloadService: downloadService,
    ),
  );
}
