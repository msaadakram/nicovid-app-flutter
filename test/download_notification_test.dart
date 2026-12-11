import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/notification_service.dart';

void main() {
  test('download drives progress and completion notifications', () async {
    final directory = await Directory.systemTemp.createTemp('nicovid-notif-');
    final notifier = _RecordingNotifier();
    final service = DownloadService(
      dio: Dio()..httpClientAdapter = _VideoAdapter(),
      baseDirectory: directory.path,
      notifications: notifier,
    );

    await service.startDownload(
      DownloadRequest(video: _video, quality: _video.qualities.first),
    );
    await _waitUntil(() => notifier.events.contains('completed'));
    await _waitUntil(() => service.history.isNotEmpty);

    expect(notifier.events, contains('completed'));
    expect(notifier.events.any((e) => e.startsWith('progress:')), isTrue);
    expect(notifier.events.last, 'completed');
  });

  test('a failed download notifies failure', () async {
    final directory = await Directory.systemTemp.createTemp('nicovid-notif-f-');
    final notifier = _RecordingNotifier();
    final service = DownloadService(
      dio: Dio()..httpClientAdapter = _FailingAdapter(),
      baseDirectory: directory.path,
      notifications: notifier,
    );

    final jobId = await service.startDownload(
      DownloadRequest(video: _video, quality: _video.qualities.first),
    );
    await _waitUntil(
      () => service.progressFor(jobId)?.status == DownloadStatus.failed,
    );

    expect(notifier.events, contains('failed'));
  });
}

class _RecordingNotifier extends NotificationService {
  final List<String> events = <String>[];

  @override
  void progress(
    String jobId,
    String title,
    int percent, {
    bool indeterminate = false,
  }) {
    events.add('progress:$percent:${indeterminate ? 'ind' : 'det'}');
  }

  @override
  void completed(String jobId, String title) => events.add('completed');

  @override
  void failed(String jobId, String title, String message) =>
      events.add('failed');

  @override
  void canceled(String jobId) => events.add('canceled');
}

final NicoVideoInfo _video = NicoVideoInfo(
  id: 'sm9',
  title: 'Notify Video',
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
  sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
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

class _FailingAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      'not found',
      404,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['text/plain'],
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
