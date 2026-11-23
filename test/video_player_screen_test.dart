import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_progress_screen.dart';
import 'package:nicovid/screens/video_player_screen.dart';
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
    tags: const ['tag1', 'tag2'],
    qualities: const [
      NicoQuality(
        id: '720',
        label: 'HD 720p',
        height: 720,
        videoUrl: 'https://example.test/video.mp4',
      ),
    ],
    sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
  );

  Future<void> pumpPlayer(WidgetTester tester) async {
    final preferences = await PreferencesService.load();
    final service = DownloadService(baseDirectory: '/tmp/nicovid-player-test');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: VideoPlayerScreen(
            video: video,
            qualities: video.qualities,
            downloadService: service,
            preferences: preferences,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('video player screen opens downloads', (tester) async {
    await pumpPlayer(tester);
    expect(find.text(AppStrings.downloadThisVideo), findsOneWidget);

    await tester.tap(find.text(AppStrings.downloadThisVideo));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.downloadOptions), findsOneWidget);
    expect(find.text(AppStrings.downloadNow), findsOneWidget);
    await tester.tap(find.text(AppStrings.downloadNow));
    await tester.pump();
    await tester.pump();
    expect(find.byType(DownloadProgressScreen), findsOneWidget);
  });

  testWidgets('video player screen shares and opens the more menu', (
    tester,
  ) async {
    await pumpPlayer(tester);

    await tester.tap(find.byIcon(Icons.share_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.copyVideoText), findsOneWidget);
    expect(find.text(AppStrings.copyHashtag), findsOneWidget);
    expect(find.text(AppStrings.downloadTranscript), findsOneWidget);
    expect(find.text(AppStrings.downloadThumbnail), findsOneWidget);
    expect(find.text(AppStrings.copyDownloadFolderPath), findsOneWidget);

    await tester.tap(find.text(AppStrings.copyVideoText));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.descriptionCopied), findsOneWidget);
  });

  testWidgets(
    'more menu copies tags and paths and reports missing thumbnails',
    (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await pumpPlayer(tester);

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.copyHashtag));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tagsCopied), findsOneWidget);
      expect(copied, '#tag1 #tag2');

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.downloadThumbnail));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.noThumbnail), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.copyDownloadFolderPath));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.downloadFolderPathCopied), findsOneWidget);
      expect(copied, AppStrings.internalStoragePath);
    },
  );
}
