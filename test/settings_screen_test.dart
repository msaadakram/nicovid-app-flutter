import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/screens/settings_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('settings screen exercises language and download controls', (
    tester,
  ) async {
    final preferences = await PreferencesService.load();
    final service = DownloadService(
      baseDirectory: '/tmp/nicovid-settings-test',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SettingsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.settings), findsOneWidget);
    expect(find.text(AppStrings.platformNiconico), findsOneWidget);
    expect(find.text(AppStrings.settingDefaultQuality), findsOneWidget);
    expect(find.text(AppStrings.settingAutoDownload), findsOneWidget);

    // Default video quality can be changed.
    await tester.tap(find.text(AppStrings.settingDefaultQuality));
    await tester.pumpAndSettle();
    expect(find.text('FHD 1080p · MP4'), findsOneWidget);
    await tester.tap(find.text('FHD 1080p · MP4'));
    await tester.pumpAndSettle();
    expect(preferences.defaultQualityId, '1080');

    // Auto-download can be toggled off.
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text(AppStrings.settingAutoDownload), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(preferences.autoDownload, isTrue);

    // App language can be switched to Japanese.
    await tester.tap(find.text(AppStrings.appLanguage));
    await tester.pumpAndSettle();
    expect(find.text(AppLanguage.japanese.nativeName), findsOneWidget);
    await tester.tap(find.text(AppLanguage.japanese.nativeName));
    await tester.pumpAndSettle();
    expect(preferences.appLanguage, AppLanguage.japanese);

    expect(preferences.appLanguage, AppLanguage.japanese);
    expect(find.text(AppStrings.settings), findsOneWidget);
    expect(find.text(AppStrings.platformNiconico), findsOneWidget);
  });

  testWidgets('settings updates audio, transcript and storage options', (
    tester,
  ) async {
    final preferences = await PreferencesService.load();
    final service = DownloadService(
      baseDirectory: '/tmp/nicovid-settings-test',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SettingsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Audio quality picker persists the chosen bitrate.
    await tester.ensureVisible(find.text(AppStrings.audioQuality));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.audioQuality));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.audioBitrate), findsOneWidget);
    await tester.tap(find.text('320 kbps'));
    await tester.pumpAndSettle();
    expect(preferences.audioQuality, '320');
    expect(find.text('320 kbps · MP3'), findsOneWidget);

    // Transcript source language picker.
    await tester.ensureVisible(find.text(AppStrings.sourceLanguage));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.sourceLanguage));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.spokenLanguage), findsOneWidget);
    await tester.tap(find.text(AppStrings.languageEnglish).last);
    await tester.pumpAndSettle();
    expect(preferences.transcriptLanguage, 'en');

    // Storage row explains the app-managed download path.
    await tester.ensureVisible(find.text(AppStrings.downloadsPathTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.downloadsPathTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.settingsDefaultPath), findsOneWidget);
    expect(find.text(AppStrings.appVersion), findsOneWidget);
  });
}
