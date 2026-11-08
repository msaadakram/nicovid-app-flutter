import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/models/transcript.dart';
import 'package:nicovid/services/download_service.dart';

void main() {
  group('file name helpers', () {
    test('buildFileName combines title, id and quality', () {
      expect(
        buildFileName('Funny Cat Video', 'sm9', '1080'),
        'Funny Cat Video_sm9_1080.mp4',
      );
    });

    test('sanitizeFileName removes path separators and control characters', () {
      expect(sanitizeFileName('a/b\\c:d*e?f"g<h>i|j'), 'a b c d e f g h i j');
      expect(sanitizeFileName('   '), 'nicovideo');
    });

    test('sanitizeFileName truncates long titles', () {
      final result = sanitizeFileName('x' * 200);
      expect(result.length, 80);
    });
  });

  group('formatting helpers', () {
    test('formatFileSize formats byte counts', () {
      expect(formatFileSize(0), '0 B');
      expect(formatFileSize(1024), '1.0 KB');
      expect(formatFileSize(1024 * 1024 * 3), '3.0 MB');
    });

    test('formatDuration formats seconds', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(75), '01:15');
      expect(formatDuration(3725), '1:02:05');
    });
  });

  group('models', () {
    test('quality badge maps height to label', () {
      const fhd = NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080);
      const hd = NicoQuality(id: '720', label: 'HD 720p', height: 720);
      const sd = NicoQuality(id: '480', label: 'SD 480p', height: 480);

      expect(fhd.badge, 'FHD');
      expect(hd.badge, 'HD');
      expect(sd.badge, 'SD');
    });

    test('video info survives a json round trip', () {
      const video = NicoVideoInfo(
        id: 'sm9',
        title: 'Test',
        description: 'Description',
        thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
        durationSeconds: 120,
        channelName: 'Channel',
        channelId: '42',
        registeredAt: null,
        viewCount: 10,
        commentCount: 2,
        likeCount: 3,
        tags: ['tag'],
        qualities: [NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080)],
        sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
      );

      final restored = NicoVideoInfo.fromJson(video.toJson());
      expect(restored.id, video.id);
      expect(restored.title, video.title);
      expect(restored.qualities.length, 1);
      expect(restored.bestQuality?.id, '1080');
    });
  });

  group('media downloads', () {
    late Directory tempDir;
    late NicoVideoInfo video;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('nicovid_media_test');
      video = NicoVideoInfo(
        id: 'sm9',
        title: 'Test video',
        description: 'Description',
        thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
        durationSeconds: 120,
        channelName: 'Channel',
        channelId: '42',
        registeredAt: null,
        viewCount: 10,
        commentCount: 2,
        likeCount: 3,
        tags: const ['tag'],
        qualities: const [
          NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080),
        ],
        sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('downloads a thumbnail and stores it in the history', () async {
      final dio = Dio()..httpClientAdapter = _ImageAdapter();
      final service = DownloadService(dio: dio, baseDirectory: tempDir.path);

      await service.startThumbnailDownload(video);
      await _waitUntil(() => service.history.isNotEmpty);

      final item = service.history.first;
      expect(item.type, MediaType.image);
      expect(item.filePath.endsWith('.jpg'), isTrue);
      expect(File(item.filePath).existsSync(), isTrue);
      expect(item.sizeBytes, 3);
    });

    test('writes a transcript file and stores it in the history', () async {
      final service = DownloadService(baseDirectory: tempDir.path);

      final item = await service.saveTranscript(
        video,
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [
            TranscriptCue(
              start: Duration(seconds: 1),
              end: Duration(seconds: 2),
              text: 'Hello',
            ),
          ],
          extension: 'srt',
          title: 'Japanese',
        ),
      );

      expect(item.type, MediaType.subtitle);
      expect(item.qualityLabel, 'Japanese');
      expect(item.filePath.contains('transcripts'), isTrue);
      expect(File(item.filePath).readAsStringSync(), contains('Hello'));
      expect(service.history.length, 1);
      expect(service.history.first.id, item.id);
    });
  });
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  throw StateError('Timed out while waiting for the download');
}

class _ImageAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromBytes(
      <int>[1, 2, 3],
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['image/jpeg'],
      },
    );
  }
}
