import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const channel = MethodChannel('nicovid/storage');
  late List<MethodCall> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return <String, dynamic>{
            'success': true,
            'path': 'Download/NicoVid/v.mp4',
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<DownloadService> startCompletedDownload({bool autoSave = true}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto_save_to_device': autoSave,
    });
    final directory = await Directory.systemTemp.createTemp('nicovid-export-');
    final preferences = await PreferencesService.load();
    final service = DownloadService(
      dio: Dio()..httpClientAdapter = _VideoAdapter(),
      baseDirectory: directory.path,
      preferences: preferences,
    );
    await service.startDownload(
      DownloadRequest(video: _video, quality: _video.qualities.first),
    );
    await _waitUntil(() => service.history.isNotEmpty);
    // The device export is fire-and-forget; give it a moment to run.
    await _waitUntil(() => calls.isNotEmpty || !autoSave);
    return service;
  }

  test('completed video is exported to the device Downloads folder', () async {
    final service = await startCompletedDownload();

    expect(service.history, hasLength(1));
    expect(calls, hasLength(1));
    expect(calls.single.method, 'saveToDownloads');
    final args = calls.single.arguments as Map;
    expect(args['path'], service.history.single.filePath);
    expect(args['subDir'], 'NicoVid');
    expect(args['mimeType'], 'video/mp4');
    expect(args['fileName'], endsWith('.mp4'));
  });

  test('export is skipped when the preference is off', () async {
    final service = await startCompletedDownload(autoSave: false);

    expect(service.history, hasLength(1));
    expect(calls, isEmpty);
  });

  test('a failing export never breaks the download', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return <String, dynamic>{
            'success': false,
            'error': 'permission denied',
          };
        });
    final service = await startCompletedDownload();

    expect(service.history, hasLength(1));
    expect(File(service.history.single.filePath).existsSync(), isTrue);
    expect(calls, hasLength(1));
  });
}

final NicoVideoInfo _video = NicoVideoInfo(
  id: 'sm123',
  title: 'Export Video',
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
