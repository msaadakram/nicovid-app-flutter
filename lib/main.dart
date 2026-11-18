import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/download_service.dart';
import 'services/niconico_service.dart';
import 'services/preferences_service.dart';
import 'services/transcript_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final preferences = await PreferencesService.load();
  final niconicoService = NiconicoService();
  final downloadService = DownloadService(preferences: preferences);
  final transcriptService = TranscriptService(service: niconicoService);
  await downloadService.loadHistory();

  runApp(
    NicoVidApp(
      preferences: preferences,
      niconicoService: niconicoService,
      downloadService: downloadService,
      transcriptService: transcriptService,
    ),
  );
}
