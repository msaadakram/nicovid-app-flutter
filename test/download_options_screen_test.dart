import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_options_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  final video = NicoVideoInfo(
    id: 'sm9',
    title: 'Test video',
    description: 'Description',
    thumbnailUrl: '',
    durationSeconds: 120,
    channelName: 'Channel',
    channelId: '42',
    registeredAt: null,
    viewCount: 10,
    commentCount: 0,
    likeCount: 0,
    tags: const [],
    qualities: const [
      NicoQuality(
        id: '720',
        label: 'HD 720p',
        height: 720,
        videoUrl: 'https://example.test/video.mp4',
        audioUrl: 'https://example.test/audio.mp3',
      ),
    ],
    sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
  );

  Future<void> pumpOptions(
    WidgetTester tester, {
    VoidCallback? onTranscript,
    NicoVideoInfo? source,
  }) async {
    final preferences = await PreferencesService.load();
    final resolvedVideo = source ?? video;
    // Dispose any previous Navigator first: a popped root route leaves its
    // history empty and reusing that state trips a framework assertion.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: DownloadOptionsScreen(
          video: resolvedVideo,
          qualities: resolvedVideo.qualities,
          defaultQualityId: '720',
          preferences: preferences,
          initialType: DownloadType.video,
          onTranscript: onTranscript,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapCta(WidgetTester tester, String text) async {
    final finder = find.textContaining(text);
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Future<void> tapMode(WidgetTester tester, String text) async {
    final finder = find.text(text).first;
    expect(finder, findsOneWidget);
    await tester.tap(finder, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('download options screen starts in video mode', (tester) async {
    await pumpOptions(tester);
    expect(find.text(AppStrings.niconicoVideoFound), findsOneWidget);
    expect(find.text(AppStrings.videoQuality), findsOneWidget);
    expect(find.text(AppStrings.whatWouldYouLikeToSave), findsOneWidget);
    expect(find.textContaining('Download ·'), findsWidgets);

    await tapCta(tester, AppStrings.downloadWithSize('~73 MB'));
    expect(find.byType(DownloadOptionsScreen), findsNothing);
  });

  testWidgets('download options screen switches to audio and transcript', (
    tester,
  ) async {
    var transcriptTapped = false;
    await pumpOptions(tester, onTranscript: () => transcriptTapped = true);

    await tapMode(tester, AppStrings.typeAudio);
    expect(find.textContaining('Download audio ·'), findsWidgets);
    await tapCta(tester, 'Download audio ·');
    expect(find.byType(DownloadOptionsScreen), findsNothing);

    await pumpOptions(tester, onTranscript: () => transcriptTapped = true);
    await tapMode(tester, AppStrings.ctrlTranscripts);
    expect(find.text(AppStrings.generateTranscript), findsWidgets);
    await tapCta(tester, AppStrings.generateTranscript);
    expect(transcriptTapped, isTrue);
  });

  testWidgets('audio-only platforms default to audio and hide video mode', (
    tester,
  ) async {
    final audioVideo = NicoVideoInfo.fromJson(<String, dynamic>{
      ...video.toJson(),
      'platform': 'soundcloud',
      'qualities': <dynamic>[],
    });
    await pumpOptions(tester, source: audioVideo);

    expect(find.text(AppStrings.ctrlVideo), findsNothing);
    expect(find.text(AppStrings.videoQuality), findsNothing);
    expect(find.text(AppStrings.audioQuality), findsOneWidget);
    expect(find.textContaining('Download audio ·'), findsOneWidget);
    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('OPUS'), findsOneWidget);
  });
}
