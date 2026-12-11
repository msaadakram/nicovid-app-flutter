import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/downloads_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('completed video listing', () {
    test('finished download is recorded in history and persisted', () async {
      final directory = await Directory.systemTemp.createTemp('nicovid-list-');
      final service = DownloadService(
        dio: Dio()..httpClientAdapter = _VideoAdapter(),
        baseDirectory: directory.path,
      );

      await service.startDownload(
        DownloadRequest(video: _video, quality: _video.qualities.first),
      );
      await _waitUntil(() => service.history.isNotEmpty);

      expect(service.history, hasLength(1));
      final item = service.history.first;
      expect(item.type, MediaType.video);
      expect(item.title, contains('Listing Video'));
      expect(File(item.filePath).existsSync(), isTrue);

      final saved = File('${directory.path}/history.json');
      await _waitUntil(() => saved.existsSync());
      final decoded = jsonDecode(saved.readAsStringSync()) as List<dynamic>;
      expect(decoded, hasLength(1));
      expect(decoded.first['filePath'], item.filePath);
    });

    test('loading history never discards a freshly completed item', () async {
      final directory = await Directory.systemTemp.createTemp('nicovid-load-');
      final older = DownloadItem(
        id: 'item_old',
        title: 'Older video',
        filePath: '/tmp/older.mp4',
        type: MediaType.video,
        sizeBytes: 42,
        createdAt: DateTime(2020),
      );
      File('${directory.path}/history.json')
          .writeAsStringSync(jsonEncode(<Object>[older.toJson()]));
      final service = DownloadService(
        dio: Dio()..httpClientAdapter = _VideoAdapter(),
        baseDirectory: directory.path,
      );

      await service.startDownload(
        DownloadRequest(video: _video, quality: _video.qualities.first),
      );
      await _waitUntil(
        () =>
            service.history.any((item) => item.title.contains('Listing Video')),
      );
      await service.loadHistory();

      expect(service.history.length, 2);
      expect(service.history.map((e) => e.title), contains('Older video'));
      expect(
        service.history.map((e) => e.title),
        contains(contains('Listing Video')),
      );
    });

    test('falls back to backup when history.json is truncated', () async {
      final directory = await Directory.systemTemp.createTemp('nicovid-bak-');
      final item = DownloadItem(
        id: 'item_1',
        title: 'Backed up video',
        filePath: '/tmp/backed.mp4',
        type: MediaType.video,
        sizeBytes: 42,
        createdAt: DateTime(2026),
      );
      File('${directory.path}/history.json').writeAsStringSync('{"broken"');
      File('${directory.path}/history.json.bak')
          .writeAsStringSync(jsonEncode(<Object>[item.toJson()]));
      final service = DownloadService(baseDirectory: directory.path);

      await service.loadHistory();

      expect(service.history, hasLength(1));
      expect(service.history.single.title, 'Backed up video');
    });

    testWidgets('screen refreshes as soon as the service notifies', (
      tester,
    ) async {
      final service = _MutableService();
      final preferences = await PreferencesService.load();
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
      expect(find.text('Freshly completed video'), findsNothing);

      service.add(
        DownloadItem(
          id: 'item_new',
          title: 'Freshly completed video',
          filePath: '/tmp/fresh.mp4',
          type: MediaType.video,
          sizeBytes: 128,
          createdAt: DateTime.now(),
        ),
      );

      // No timer pump: the listener alone must rebuild the list.
      await tester.pump();
      expect(find.text('Freshly completed video'), findsOneWidget);
    });
  });
}

final NicoVideoInfo _video = NicoVideoInfo(
  id: 'sm123',
  title: 'Listing Video',
  description: '',
  thumbnailUrl: '',
  durationSeconds: 60,
  channelName: '',
  channelId: '',
  registeredAt: null,
  viewCount: 0,
  commentCount: 0,
  likeCount: 0,
  tags: const [],
  qualities: const [
    NicoQuality(
      id: '720',
      label: 'HD 720p',
      videoUrl: 'https://example.test/video.mp4',
    ),
  ],
  sourceUrl: 'https://www.nicovideo.jp/watch/sm123',
);

class _MutableService extends DownloadService {
  final List<DownloadItem> _items = [];

  void add(DownloadItem item) {
    _items.insert(0, item);
    notifyListeners();
  }

  @override
  List<DownloadItem> get history => List.unmodifiable(_items);
}

class _VideoAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody(
      Stream<Uint8List>.fromIterable(<Uint8List>[
        Uint8List.fromList(<int>[1, 2, 3, 4]),
      ]),
      200,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: <String>['4'],
        Headers.contentTypeHeader: <String>['video/mp4'],
      },
    );
  }
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('Timed out waiting for the download');
}
