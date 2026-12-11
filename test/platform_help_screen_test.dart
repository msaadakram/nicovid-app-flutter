import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/media_platform.dart';
import 'package:nicovid/screens/platform_help_screen.dart';

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
  });

  Future<void> pumpHelp(WidgetTester tester, String platformId) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlatformHelpScreen(platform: MediaPlatforms.byId(platformId)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('video platform help shows steps, domains and link format', (
    tester,
  ) async {
    await pumpHelp(tester, 'tiktok');

    expect(find.text(AppStrings.platformHelpHow), findsOneWidget);
    expect(find.text(AppStrings.platformHelpStep1), findsOneWidget);
    expect(find.text(AppStrings.platformHelpSupported), findsOneWidget);
    expect(find.text('tiktok.com'), findsOneWidget);
    expect(
      find.text('https://www.tiktok.com/@creator/video/1234567890'),
      findsOneWidget,
    );
    expect(find.text(AppStrings.platformHelpUse), findsOneWidget);
    expect(find.text(AppStrings.platformHelpOfficial), findsOneWidget);
    expect(find.text(AppStrings.typeVideo), findsWidgets);
  });

  testWidgets('audio-first platform help hides the video output', (
    tester,
  ) async {
    await pumpHelp(tester, 'soundcloud');

    expect(find.text(AppStrings.platformHelpAudioFirst), findsOneWidget);
    expect(find.text(AppStrings.typeVideo), findsNothing);
    expect(find.text('soundcloud.com'), findsOneWidget);
    expect(find.text(AppStrings.typeAudio), findsWidgets);
  });

  testWidgets('universal platform help explains the shared engine', (
    tester,
  ) async {
    await pumpHelp(tester, 'bilibili');

    expect(find.text(AppStrings.platformHelpUniversal), findsOneWidget);
    expect(find.textContaining('b23.tv'), findsOneWidget);
    expect(find.text(AppStrings.typeTranscript), findsOneWidget);
  });
}
