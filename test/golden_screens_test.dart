import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_options_screen.dart';
import 'package:nicovid/screens/download_progress_screen.dart';
import 'package:nicovid/screens/downloads_screen.dart';
import 'package:nicovid/screens/transcript_reader_screen.dart';
import 'package:nicovid/screens/video_unavailable_screen.dart';
import 'package:nicovid/services/backend_niconico_service.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders the app screens to PNG goldens (390x844 @3x) for the design
/// deliverable. Not a behavioural test — just a deterministic renderer.
void main() {
  const size = Size(1170, 2532);

  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_language': 'en',
      'language_chosen': true,
    });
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

  testWidgets('00 language picker', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // A brand new install: no language has been chosen yet.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/00_language.png'),
    );
  });

  testWidgets('00 splash', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 1550));
    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/00_splash.png'),
    );
  });

  Future<void> pumpPastSplash(WidgetTester tester) async {
    await tester.pumpWidget(
      await pumpApp(tester),
    );
    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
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

  testWidgets('09 download progress shows live numbers', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tempDir = Directory.systemTemp.createTempSync('nicovid_progress');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final dio = Dio()..httpClientAdapter = _SlowVideoAdapter();
    final service = DownloadService(
      dio: dio,
      baseDirectory: tempDir.path,
      backendService: _FakeBackend(),
    );

    const video = _progressVideo;
    late String jobId;
    await tester.runAsync(() async {
      jobId = await service.startDownload(
        DownloadRequest(video: video, quality: video.qualities.first),
      );
      // Wait until a few chunks have arrived so the numbers are real.
      for (var attempt = 0; attempt < 200; attempt++) {
        final received = service.progressFor(jobId)?.receivedBytes ?? 0;
        if (received >= 4 * 64 * 1024) break;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: DownloadProgressScreen(
          jobId: jobId,
          downloadService: service,
          videoTitle: video.title,
          video: video,
        ),
      ),
    );
    await tester.pump();
    // The screen polls every 400 ms — advance the clock so it re-renders.
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    // Downloaded / remaining / speed are always visible while transferring.
    expect(find.text('DOWNLOADED'), findsOneWidget);
    expect(find.text('REMAINING'), findsOneWidget);
    expect(find.text('SPEED'), findsOneWidget);
    expect(find.textContaining('left'), findsWidgets);
    expect(find.textContaining('total'), findsWidgets);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('10 download complete', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tempDir = Directory.systemTemp.createTempSync('nicovid_complete');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final dio = Dio()..httpClientAdapter = _SlowVideoAdapter();
    final service = DownloadService(
      dio: dio,
      baseDirectory: tempDir.path,
      backendService: _FakeBackend(),
    );

    const video = _progressVideo;
    late String jobId;
    await tester.runAsync(() async {
      jobId = await service.startDownload(
        DownloadRequest(video: video, quality: video.qualities.first),
      );
      for (var attempt = 0; attempt < 400; attempt++) {
        if (service.progressFor(jobId)?.status == DownloadStatus.completed) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      // Saving no longer starts Whisper; the golden shows the state after the
      // user taps Transcribe.
      await service.transcribeJob(jobId);
      for (var attempt = 0; attempt < 400; attempt++) {
        final state = service.progressFor(jobId)?.transcriptState;
        if (state == TranscriptState.ready) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: DownloadProgressScreen(
          jobId: jobId,
          downloadService: service,
          videoTitle: video.title,
          video: video,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    await expectLater(
      find.byType(DownloadProgressScreen),
      matchesGoldenFile('goldens/10_download_complete.png'),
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

  testWidgets('11 japanese home', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_language': 'ja',
      'language_chosen': true,
    });
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/11_home_japanese.png'),
    );
  });

  testWidgets('12 japanese settings', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_language': 'ja',
      'language_chosen': true,
    });
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(NicoVidApp),
      matchesGoldenFile('goldens/12_settings_japanese.png'),
    );
  });

  testWidgets('13 downloads list with every active job', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await PreferencesService.load();
    final service = _StaticDownloadService(<DownloadProgress>[
      DownloadProgress(
        id: 'active-video',
        title: 'A walk through Kyoto',
        receivedBytes: 37 * 1024 * 1024,
        totalBytes: 100 * 1024 * 1024,
        status: DownloadStatus.downloading,
        speedBytesPerSecond: 5 * 1024 * 1024,
        videoId: 'sm12345678',
      ),
      DownloadProgress(
        id: 'active-audio',
        title: 'Weekend Journal — Session 04',
        receivedBytes: 0,
        totalBytes: 0,
        status: DownloadStatus.processing,
        serverProcessing: true,
        serverProgress: 42,
        videoId: 'sm87654321',
        isAudio: true,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DownloadsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(DownloadsScreen),
      matchesGoldenFile('goldens/13_active_downloads.png'),
    );
  });
}

const _progressVideo = NicoVideoInfo(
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
    NicoQuality(
      id: '720',
      label: 'HD 720p',
      height: 720,
      width: 1280,
      videoUrl: 'https://example.test/video.mp4',
    ),
  ],
  sourceUrl: 'https://www.nicovideo.jp/watch/sm12345678',
);

class _StaticDownloadService extends DownloadService {
  _StaticDownloadService(this.jobs);

  final List<DownloadProgress> jobs;

  @override
  List<DownloadProgress> get activeDownloads => List.unmodifiable(jobs);

  @override
  List<DownloadItem> get history => const <DownloadItem>[];
}

/// Returns a finished transcript without touching the network.
class _FakeBackend extends BackendNiconicoService {
  _FakeBackend() : super(dio: Dio());

  @override
  Future<String> startTranscription(
    String url, {
    String format = 'txt',
    String language = 'ja',
  }) async {
    return 'job_golden';
  }

  @override
  Future<BackendJobResult> waitForJob(
    String jobId, {
    Duration pollInterval = const Duration(milliseconds: 1500),
    void Function(BackendJob status)? onProgress,
    bool Function()? isCanceled,
  }) async {
    return const BackendJobResult(
      jobId: 'job_golden',
      status: BackendJobStatus.completed,
      filename: 'transcript.txt',
      sizeBytes: 12,
      downloadUrl: '/download/transcript.txt',
      transcript: 'A walk through Kyoto',
      segments: null,
      jsonFilename: null,
      jsonDownloadUrl: null,
      jsonSizeBytes: 0,
      error: null,
      expiresAt: null,
    );
  }
}

/// Streams a video slowly so the progress screen can be rendered mid-transfer.
class _SlowVideoAdapter implements HttpClientAdapter {
  static const int _chunkSize = 64 * 1024;
  static const int _chunks = 16;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody(
      _stream(),
      200,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: <String>[
          '${_chunkSize * _chunks}',
        ],
        Headers.contentTypeHeader: <String>['video/mp4'],
      },
    );
  }

  Stream<Uint8List> _stream() async* {
    for (var index = 0; index < _chunks; index++) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      yield Uint8List(_chunkSize);
    }
  }
}
