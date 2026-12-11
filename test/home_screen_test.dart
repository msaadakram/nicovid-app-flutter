import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/models/media_platform.dart';
import 'package:nicovid/screens/download_options_screen.dart';
import 'package:nicovid/screens/download_progress_screen.dart';
import 'package:nicovid/screens/home_screen.dart';
import 'package:nicovid/screens/platform_help_screen.dart';
import 'package:nicovid/screens/video_unavailable_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/ytdlp_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:nicovid/widgets/media_preview_card.dart';
import 'package:nicovid/widgets/platform_logo.dart';
import 'package:nicovid/widgets/supported_platforms_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDownloadService extends DownloadService {
  _FakeDownloadService({this.historyItems = const <DownloadItem>[]});

  final List<DownloadItem> historyItems;
  DownloadRequest? lastRequest;
  int startCalls = 0;

  @override
  List<DownloadItem> get history => historyItems;

  @override
  Future<String> startDownload(
    DownloadRequest request, {
    DownloadProgressCallback? onProgress,
  }) async {
    lastRequest = request;
    startCalls++;
    return 'job_$startCalls';
  }

  @override
  DownloadProgress? progressFor(String jobId) => DownloadProgress(
    id: jobId,
    title: 'Preview title',
    receivedBytes: 5,
    totalBytes: 100,
    status: DownloadStatus.downloading,
  );

  @override
  NicoVideoInfo? videoForJob(String jobId) => null;
}

/// Serves the watch page, watch API and HLS endpoints the home screen uses to
/// resolve a video without touching the network.
class _HomeAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    final method = options.method.toUpperCase();

    if (path == '/watch/sm9' && method == 'GET') {
      const html = '''
<!doctype html><html><head>
<title>Preview title - ニコニコ動画</title>
<script type="application/ld+json">
{"@type":"VideoObject","name":"Preview title","description":"A preview",
 "duration":"PT2M","uploadDate":"2020-01-01T00:00:00+09:00"}
</script>
</head><body></body></html>
''';
      return ResponseBody.fromString(
        html,
        200,
        headers: <String, List<String>>{
          'content-type': <String>['text/html'],
        },
      );
    }

    if (path.contains('/api/watch/v3_guest') && method == 'GET') {
      final body = jsonEncode(<String, dynamic>{
        'meta': <String, dynamic>{'status': 200},
        'data': <String, dynamic>{
          'client': <String, dynamic>{'watchTrackId': 'track-123'},
          'video': <String, dynamic>{
            'id': 'sm9',
            'title': 'Preview title',
            'description': 'A preview',
            'duration': 120,
            'count': <String, dynamic>{'view': 10, 'comment': 2, 'like': 3},
          },
          'media': <String, dynamic>{
            'domand': <String, dynamic>{
              'accessRightKey': 'right-key-abc',
              'videos': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'video-h264-360p',
                  'isAvailable': true,
                  'label': '360p',
                  'height': 360,
                  'width': 640,
                  'bitRate': 600000,
                },
              ],
              'audios': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'audio-aac-128kbps',
                  'isAvailable': true,
                  'bitRate': 128000,
                  'samplingRate': 44100,
                },
              ],
            },
          },
        },
      });
      return ResponseBody.fromString(
        body,
        200,
        headers: <String, List<String>>{
          'content-type': <String>['application/json'],
        },
      );
    }

    if (path.endsWith('/access-rights/hls') && method == 'POST') {
      final body = jsonEncode(<String, dynamic>{
        'meta': <String, dynamic>{'status': 201},
        'data': <String, dynamic>{
          'contentUrl': 'https://delivery.example.com/master.m3u8?session=abc',
        },
      });
      return ResponseBody.fromString(
        body,
        201,
        headers: <String, List<String>>{
          'content-type': <String>['application/json'],
        },
      );
    }

    if (path.endsWith('/master.m3u8') && method == 'GET') {
      const playlist = '''
#EXTM3U
#EXT-X-STREAM-INF:BANDWIDTH=600000,RESOLUTION=640x360,CODECS="avc1.64001e,mp4a.40.2"
video360.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=128000,CODECS="mp4a.40.2"
audio128.m3u8
''';
      return ResponseBody.fromString(
        playlist,
        200,
        headers: <String, List<String>>{
          'content-type': <String>['application/vnd.apple.mpegurl'],
        },
      );
    }

    return ResponseBody.fromString(
      jsonEncode(<String, dynamic>{
        'meta': <String, dynamic>{'status': 404},
      }),
      404,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }
}

/// A canned yt-dlp `--dump-json` payload served by the on-device extractor.
Map<String, dynamic> _ytDlpClipJson() => <String, dynamic>{
  'id': 'post-1',
  'title': 'Universal clip',
  'duration': 12,
  'thumbnail': '',
  'formats': <Map<String, dynamic>>[
    <String, dynamic>{
      'format_id': 'video-720',
      'url': 'https://cdn.example.test/clip-720.mp4',
      'height': 720,
      'width': 1280,
      'ext': 'mp4',
      'vcodec': 'avc1',
      'acodec': 'none',
      'tbr': 2000,
    },
    <String, dynamic>{
      'format_id': 'audio-128',
      'url': 'https://cdn.example.test/clip-audio.m4a',
      'ext': 'm4a',
      'vcodec': 'none',
      'acodec': 'mp4a',
      'abr': 128,
    },
  ],
};

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    required DownloadService service,
    required List<int> openedTabs,
    String? initialUrl,
    YtdlpService? ytdlpService,
  }) async {
    final preferences = await PreferencesService.load();
    final dio = Dio()..httpClientAdapter = _HomeAdapter();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HomeScreen(
            preferences: preferences,
            niconicoService: NiconicoService(dio: dio),
            downloadService: service,
            onOpenTab: openedTabs.add,
            initialUrl: initialUrl,
            ytdlpService: ytdlpService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home renders and shortcuts open the downloads tab', (
    tester,
  ) async {
    final openedTabs = <int>[];
    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: openedTabs,
    );

    expect(find.text(AppStrings.homeHeadline), findsOneWidget);
    expect(find.text(AppStrings.findVideo), findsOneWidget);
    expect(find.text(AppStrings.nothingSavedYet), findsOneWidget);
    expect(find.byType(SupportedPlatformsGrid), findsOneWidget);
    expect(find.byType(PlatformLogo), findsNWidgets(32));
    for (final platform in MediaPlatforms.supported) {
      expect(
        find.byKey(ValueKey<String>('platform-${platform.id}')),
        findsOneWidget,
      );
      expect(find.text(platform.name), findsOneWidget);
    }

    await tester.ensureVisible(find.text(AppStrings.viewAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.viewAll));
    await tester.pumpAndSettle();
    expect(openedTabs, <int>[1]);

    await tester.tap(find.text(AppStrings.nothingSavedYet));
    await tester.pumpAndSettle();
    expect(openedTabs, <int>[1, 1]);
  });

  testWidgets('empty link shows a paste-first toast', (tester) async {
    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: <int>[],
    );

    await tester.tap(find.text(AppStrings.findVideo));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.pasteLinkFirst), findsOneWidget);
  });

  testWidgets('paste fills the field and the clear button empties it', (
    tester,
  ) async {
    const url = 'https://www.nicovideo.jp/watch/sm9';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return <String, dynamic>{'text': url};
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

    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: <int>[],
    );

    await tester.tap(find.text(AppStrings.paste));
    await tester.pumpAndSettle();
    expect(find.text(url), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text(url), findsNothing);
  });

  testWidgets('overflow menu opens settings and privacy', (tester) async {
    final openedTabs = <int>[];
    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: openedTabs,
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.settings), findsOneWidget);
    expect(find.text(AppStrings.privacyPolicy), findsOneWidget);

    await tester.tap(find.text(AppStrings.settings));
    await tester.pumpAndSettle();
    expect(openedTabs, <int>[3]);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.privacyPolicy));
    await tester.pumpAndSettle();
    expect(openedTabs, <int>[3, 3]);
  });

  testWidgets('recent downloads are listed and open the downloads tab', (
    tester,
  ) async {
    final openedTabs = <int>[];
    final service = _FakeDownloadService(
      historyItems: [
        DownloadItem(
          id: 'saved',
          title: 'Saved clip',
          filePath: '/tmp/saved.mp4',
          type: MediaType.video,
          sizeBytes: 1024 * 1024,
          createdAt: DateTime(2026),
          qualityLabel: 'HD 720p',
        ),
      ],
    );
    await pumpHome(tester, service: service, openedTabs: openedTabs);

    expect(find.text('Saved clip'), findsOneWidget);
    expect(find.textContaining('HD 720p'), findsOneWidget);

    await tester.ensureVisible(find.text('Saved clip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved clip'));
    await tester.pumpAndSettle();
    expect(openedTabs, <int>[1]);
  });

  testWidgets('parsing a link previews it and starts a download', (
    tester,
  ) async {
    final service = _FakeDownloadService();
    await pumpHome(tester, service: service, openedTabs: <int>[]);

    await tester.enterText(
      find.byType(TextField),
      'https://www.nicovideo.jp/watch/sm9',
    );
    await tester.tap(find.text(AppStrings.findVideo));
    await tester.pumpAndSettle();

    expect(find.byType(MediaPreviewCard), findsOneWidget);
    expect(find.text('Preview title'), findsOneWidget);

    // A video without a thumbnail cannot be saved.
    await tester.ensureVisible(find.text(AppStrings.thumbnailLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.thumbnailLabel));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noThumbnail), findsOneWidget);

    await tester.ensureVisible(find.text(AppStrings.download));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.download));
    await tester.pumpAndSettle();
    expect(find.byType(DownloadOptionsScreen), findsOneWidget);
    expect(find.text(AppStrings.whatWouldYouLikeToSave), findsOneWidget);

    final cta = find.textContaining('Download ·');
    expect(cta, findsWidgets);
    await tester.ensureVisible(cta.first);
    await tester.pumpAndSettle();
    await tester.tap(cta.first);
    await tester.pumpAndSettle();

    expect(service.startCalls, 1);
    expect(service.lastRequest?.type, DownloadType.video);
    expect(service.lastRequest?.quality.videoUrl, isNotNull);
    expect(find.byType(DownloadProgressScreen), findsOneWidget);
  });

  testWidgets('tapping a platform logo opens its help page', (tester) async {
    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: <int>[],
    );

    final tile = find.byKey(const ValueKey<String>('platform-soundcloud'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byType(PlatformHelpScreen), findsOneWidget);
    expect(find.text(AppStrings.platformHelpAudioFirst), findsOneWidget);
  });

  testWidgets('non-NicoNico links resolve on-device via yt-dlp', (
    tester,
  ) async {
    var ytDlpCalls = 0;
    final ytdlp = YtdlpService(
      infoOverride: (_) async {
        ytDlpCalls++;
        return _ytDlpClipJson();
      },
    );
    await pumpHome(
      tester,
      service: _FakeDownloadService(),
      openedTabs: <int>[],
      ytdlpService: ytdlp,
    );

    await tester.enterText(
      find.byType(TextField),
      'https://x.com/example/status/123',
    );
    await tester.tap(find.text(AppStrings.findVideo));
    await tester.pumpAndSettle();

    expect(ytDlpCalls, 1);
    expect(find.byType(MediaPreviewCard), findsOneWidget);
    expect(find.text('Universal clip'), findsOneWidget);
    expect(find.byType(VideoUnavailableScreen), findsNothing);
  });

  testWidgets('auto-download starts as soon as the link resolves', (
    tester,
  ) async {
    final preferences = await PreferencesService.load();
    await preferences.setAutoDownload(true);
    final service = _FakeDownloadService();

    await pumpHome(
      tester,
      service: service,
      openedTabs: <int>[],
      initialUrl: 'https://www.nicovideo.jp/watch/sm9',
    );

    expect(service.startCalls, 1);
    expect(service.lastRequest?.video.title, 'Preview title');
    expect(find.byType(DownloadProgressScreen), findsOneWidget);
  });
}
