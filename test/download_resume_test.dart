import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/download_service.dart';

void main() {
  test('a server that ignores Range restarts instead of corrupting', () async {
    final directory = await Directory.systemTemp.createTemp('nicovid-resume-');
    final service = DownloadService(
      dio: Dio()..httpClientAdapter = _FullBodyAdapter(),
      baseDirectory: directory.path,
    );

    // Simulate a leftover partial file from an interrupted download.
    final fileName = buildFileName(_video.title, _video.id, '720');
    final partFile = File('${directory.path}/$fileName.part');
    partFile.writeAsBytesSync(<int>[9, 9, 9]);

    await service.startDownload(
      DownloadRequest(video: _video, quality: _video.qualities.first),
    );
    for (var i = 0; i < 200 && service.history.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    expect(service.history, hasLength(1));
    final bytes = File(service.history.single.filePath).readAsBytesSync();
    // The adapter returns the full body with HTTP 200 (not 206). The leading
    // [9,9,9] must NOT be prepended — the file is exactly the served body.
    expect(bytes, <int>[1, 2, 3, 4]);
  });
}

final NicoVideoInfo _video = NicoVideoInfo(
  id: 'sm9',
  title: 'Resume Video',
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

class _FullBodyAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Always answers 200 with the whole body, even when a Range was requested.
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
