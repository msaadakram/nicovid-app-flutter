import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_options_screen.dart';
import 'package:nicovid/screens/transcript_reader_screen.dart';
import 'package:nicovid/screens/video_unavailable_screen.dart';
import 'package:nicovid/screens/vip_screen.dart';
import 'package:nicovid/screens/rewards_screen.dart';
import 'package:nicovid/screens/watchlist_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders the app screens to PNG goldens (390x844 @3x) for the design
/// deliverable. Not a behavioural test — just a deterministic renderer.
void main() {
  const size = Size(1170, 2532);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<NicoVidApp> pumpApp(WidgetTester tester, {String? initialUrl}) async {
    final preferences = await PreferencesService.load();
    final app = NicoVidApp(
      preferences: preferences,
      niconicoService: NiconicoService(),
      downloadService: DownloadService(),
    );
    await tester.pumpWidget(app);
    return app;
  }

  testWidgets('00 splash', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/00_splash.png'),
    );
  });

  Future<void> pumpPastSplash(WidgetTester tester) async {
    await tester.pumpWidget(
      await pumpApp(tester),
    );
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  testWidgets('01 home', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPastSplash(tester);
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/01_home.png'),
    );
  });

  testWidgets('02 downloads tab', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPastSplash(tester);
    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/02_downloads.png'),
    );
  });

  testWidgets('03 transcripts tab', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPastSplash(tester);
    await tester.tap(find.text('Transcripts'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/03_transcripts.png'),
    );
  });

  testWidgets('04 settings tab', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPastSplash(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/04_settings.png'),
    );
  });

  testWidgets('05 download options', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await PreferencesService.load();
    const video = NicoVideoInfo(
      id: 'sm12345678',
      title: 'A walk through Kyoto',
      description: 'Weekend Journal',
      thumbnailUrl: '',
      durationSeconds: 482,
      channelName: 'Weekend Journal',
      channelId: '42',
      registeredAt: null,
      viewCount: 12800,
      commentCount: 420,
      likeCount: 1337,
      tags: ['kyoto', 'travel'],
      qualities: [
        NicoQuality(id: '720', label: 'HD 720p', height: 720, width: 1280),
        NicoQuality(id: '480', label: 'SD 480p', height: 480, width: 854),
      ],
      sourceUrl: 'https://www.nicovideo.jp/watch/sm12345678',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: DownloadOptionsScreen(
            video: video,
            qualities: video.qualities,
            defaultQualityId: '720',
            initialType: DownloadType.video,
            preferences: preferences,
          )),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DownloadOptionsScreen),
      matchesGoldenFile('goldens/05_download_options.png'),
    );
  });

  testWidgets('06 transcript reader', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      final directory =
          await Directory.systemTemp.createTemp('nicovid_golden');
      final file = File('${directory.path}/transcript.srt');
      await file.writeAsString('''
1
00:00:00,000 --> 00:00:04,500
Today, we're exploring Kyoto on foot, away from the busiest streets.

2
00:00:18,000 --> 00:00:23,000
Our first stop is a quiet path along the river.
You can hear the city waking up.

3
00:00:41,000 --> 00:00:46,000
Take your time here.
Some of the best discoveries are the little ones.

4
00:01:05,000 --> 00:01:10,500
This narrow lane has been unchanged for over two hundred years.
''', flush: true);

      final item = DownloadItem(
        id: 'subtitle_golden',
        title: 'A walk through Kyoto',
        filePath: file.path,
        type: MediaType.subtitle,
        sizeBytes: 2048,
        createdAt: DateTime(2026, 11, 16, 9, 41),
        durationSeconds: 482,
        qualityLabel: 'English',
      );

      await tester.pumpWidget(
        MaterialApp(
        theme: AppTheme.light(),
        home: TranscriptReaderScreen(item: item),
      ),
      );
      await tester.pump();
      // allow the File read future to complete on the real event loop
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
    });
    await expectLater(
      find.byType(TranscriptReaderScreen),
      matchesGoldenFile('goldens/06_transcript_reader.png'),
    );
  });

  testWidgets('08 watchlist', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await PreferencesService.load();
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          return MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              backgroundColor: const Color(0xFFF4F6F3),
              body: WatchlistScreen(
                preferences: preferences,
                niconicoService: NiconicoService(),
                downloadService: DownloadService(),
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WatchlistScreen),
      matchesGoldenFile('goldens/08_watchlist.png'),
    );
  });

  testWidgets('07 video unavailable', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: VideoUnavailableScreen(
            message: "I couldn't access the video from your link.",
          )),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(VideoUnavailableScreen),
      matchesGoldenFile('goldens/07_video_unavailable.png'),
    );
  });


  testWidgets('09 vip', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await PreferencesService.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: VipScreen(preferences: preferences)),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(VipScreen), matchesGoldenFile('goldens/09_vip.png'));
  });

  testWidgets('10 rewards', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await PreferencesService.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: RewardsScreen(preferences: preferences)),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(RewardsScreen), matchesGoldenFile('goldens/10_rewards.png'));
  });

}
