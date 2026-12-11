import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/backend_niconico_service.dart';

void main() {
  group('BackendNiconicoService', () {
    test('fetchInfo maps server response into an app video', () async {
      final adapter = _ScriptedAdapter((options) {
        final body = jsonEncode(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'id': 'sm46841796',
            'platform': 'niconico',
            'title': '少女A covered by 冬萌ここな',
            'duration': 242,
            'thumbnail': 'https://img.cdn.nimg.jp/thumb.jpg',
            'uploader': '冬萌ここな',
            'channel': '冬萌ここな',
            'viewCount': 161185,
            'description': 'desc',
            'videoFormats': <Map<String, dynamic>>[
              <String, dynamic>{
                'format_id': 'video-h264-360p',
                'ext': 'mp4',
                'resolution': '640x360',
                'width': 640,
                'height': 360,
                'tbr': 500.0,
              },
              <String, dynamic>{
                'format_id': 'video-h264-1080p',
                'ext': 'mp4',
                'resolution': '1920x1080',
                'width': 1920,
                'height': 1080,
                'tbr': 8000.0,
              },
            ],
          },
        });
        return _Response(body: body, status: 200);
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      final info = await service.fetchInfo(
        'https://www.nicovideo.jp/watch/sm46841796',
      );

      expect(info.id, 'sm46841796');
      expect(info.title, '少女A covered by 冬萌ここな');
      expect(info.durationSeconds, 242);
      expect(info.thumbnailUrl, 'https://img.cdn.nimg.jp/thumb.jpg');
      expect(info.viewCount, 161185);

      // best (1080) first, both usable for backend jobs
      expect(info.formats.length, 2);
      expect(info.formats.first.height, 1080);
      final qualities = info.toNicoVideoInfo().qualities;
      expect(qualities.first.id, '1080p');
      expect(qualities.first.isAvailable, isTrue);
      expect(qualities.first.isBackendResolved, isTrue);
      expect(qualities.last.id, '360p');
    });

    test(
      'startVideoDownload posts the schema and returns the job id',
      () async {
        Map<String, dynamic>? capturedBody;
        final adapter = _ScriptedAdapter((options) {
          capturedBody = options.data as Map<String, dynamic>;
          return _Response(
            body: jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'jobId': 'job-123',
                'platform': 'niconico',
                'status': 'started',
              },
            }),
            status: 202,
          );
        });
        final service = BackendNiconicoService(
          dio: Dio()..httpClientAdapter = adapter,
        );

        final jobId = await service.startVideoDownload(
          'https://www.nicovideo.jp/watch/sm46841796',
          quality: '360p',
        );

        expect(jobId, 'job-123');
        expect(capturedBody, isNotNull);
        expect(
          capturedBody!['url'],
          'https://www.nicovideo.jp/watch/sm46841796',
        );
        expect(capturedBody!['quality'], '360p');
        expect(capturedBody!['container'], 'mp4');
        expect(capturedBody!['format_id'], isNull);
      },
    );

    test('waitForJob throws BackendException on failed job', () async {
      final adapter = _ScriptedAdapter((options) {
        final body = jsonEncode(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'jobId': 'job-9',
            'status':
                options.method.toUpperCase() == 'GET' &&
                    options.path.endsWith('/result')
                ? 'failed'
                : 'failed',
            'error': 'yt-dlp exited with code 1',
          },
        });
        return _Response(body: body, status: 200);
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      await expectLater(
        () => service.waitForJob(
          'job-9',
          pollInterval: const Duration(milliseconds: 5),
        ),
        throwsA(isA<BackendException>()),
      );
    });

    test(
      'absoluteUrl keeps absolute urls and prefixes relative paths',
      () async {
        final service = BackendNiconicoService();
        expect(
          service.absoluteUrl('/download/a.mp4'),
          'https://api.downforge.me/download/a.mp4',
        );
        expect(
          service.absoluteUrl('download/a.mp4'),
          'https://api.downforge.me/download/a.mp4',
        );
        expect(
          service.absoluteUrl('https://cdn.example.com/a.mp4'),
          'https://cdn.example.com/a.mp4',
        );
      },
    );

    test('fetchInfo throws when the server response is unreadable', () async {
      final adapter = _ScriptedAdapter(
        (options) => _Response(
          body: jsonEncode(<String, dynamic>{'success': false}),
          status: 200,
        ),
      );
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      await expectLater(
        () => service.fetchInfo('https://www.nicovideo.jp/watch/sm1'),
        throwsA(isA<BackendException>()),
      );
    });

    test('startAudioDownload surfaces backend job errors', () async {
      final adapter = _ScriptedAdapter(
        (options) => _Response(
          body: jsonEncode(<String, dynamic>{
            'success': false,
            'error': <String, dynamic>{'message': 'quota exceeded'},
          }),
          status: 200,
        ),
      );
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      await expectLater(
        () => service.startAudioDownload('https://www.nicovideo.jp/watch/sm1'),
        throwsA(isA<BackendException>()),
      );
    });

    test('waitForJob returns the completed transcript result', () async {
      final adapter = _ScriptedAdapter((options) {
        if (options.path.endsWith('/result')) {
          return _Response(
            body: jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'jobId': 'job-77',
                'status': 'completed',
                'filename': 'transcript.txt',
                'size': 15,
                'downloadUrl': 'https://api.downforge.me/dl/t.txt',
                'transcript': 'hello world',
              },
            }),
            status: 200,
          );
        }
        return _Response(
          body: jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'jobId': 'job-77', 'status': 'completed'},
          }),
          status: 200,
        );
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      final result = await service.waitForJob(
        'job-77',
        pollInterval: const Duration(milliseconds: 5),
      );

      expect(result.jobId, 'job-77');
      expect(result.status, BackendJobStatus.completed);
      expect(result.transcript, 'hello world');
    });

    test('waitForJob cancels through the callback', () async {
      final adapter = _ScriptedAdapter(
        (options) => _Response(
          body: jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'jobId': 'job-88', 'status': 'queued'},
          }),
          status: 200,
        ),
      );
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      await expectLater(
        () => service.waitForJob(
          'job-88',
          pollInterval: const Duration(milliseconds: 5),
          isCanceled: () => true,
        ),
        throwsA(isA<BackendCanceledException>()),
      );
    });

    test(
      'universal platforms use website routes and keep audio-only fallback',
      () async {
        String? requestedPath;
        Map<String, dynamic>? capturedBody;
        final adapter = _ScriptedAdapter((options) {
          requestedPath = options.uri.path;
          capturedBody = options.data as Map<String, dynamic>;
          return _Response(
            body: jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'id': 'track-1',
                'platform': 'generic',
                'title': 'Public track',
                'duration': 180.0,
                'videoFormats': <dynamic>[],
              },
            }),
            status: 200,
          );
        });
        final service = BackendNiconicoService(
          dio: Dio()..httpClientAdapter = adapter,
        );

        final info = await service.fetchInfo(
          'https://artist.bandcamp.com/track/public-track',
        );
        final video = info.toNicoVideoInfo();

        expect(requestedPath, '/api/info');
        expect(
          capturedBody!['url'],
          'https://artist.bandcamp.com/track/public-track',
        );
        expect(video.platform, 'bandcamp');
        expect(video.durationSeconds, 180);
        expect(video.qualities, hasLength(1));
        expect(video.qualities.single.id, 'best');
        expect(video.qualities.single.isBackendResolved, isTrue);
      },
    );

    test('dedicated platform downloads use their own API route', () async {
      String? requestedPath;
      Map<String, dynamic>? capturedBody;
      final adapter = _ScriptedAdapter((options) {
        requestedPath = options.uri.path;
        capturedBody = options.data as Map<String, dynamic>;
        return _Response(
          body: jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'jobId': 'tiktok-job'},
          }),
          status: 202,
        );
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      final jobId = await service.startAudioDownload(
        'vm.tiktok.com/clip',
        format: 'flac',
      );

      expect(jobId, 'tiktok-job');
      expect(requestedPath, '/api/tiktok/audio');
      expect(capturedBody!['url'], 'https://vm.tiktok.com/clip');
      expect(capturedBody!['format'], 'flac');
    });

    test('YouTube is rejected before any backend request', () async {
      var requestCount = 0;
      final adapter = _ScriptedAdapter((options) {
        requestCount++;
        return _Response(body: '{}', status: 500);
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      await expectLater(
        () => service.fetchInfo('https://www.youtube.com/watch?v=abc'),
        throwsA(isA<BackendException>()),
      );
      expect(requestCount, 0);
    });

    test('accepts numeric strings from universal APIs', () async {
      final adapter = _ScriptedAdapter((options) {
        return _Response(
          body: jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'id': 'clip-1',
              'platform': 'generic',
              'title': 'String counters',
              'duration': '90',
              'viewCount': '1234',
              'videoFormats': <Map<String, dynamic>>[
                <String, dynamic>{
                  'format_id': '720',
                  'width': '1280',
                  'height': '720',
                  'tbr': '5000',
                },
              ],
            },
          }),
          status: 200,
        );
      });
      final service = BackendNiconicoService(
        dio: Dio()..httpClientAdapter = adapter,
      );

      final info = await service.fetchInfo('https://example.com/watch/clip-1');
      final video = info.toNicoVideoInfo();

      expect(video.durationSeconds, 90);
      expect(video.viewCount, 1234);
      expect(video.qualities.single.width, 1280);
      expect(video.qualities.single.videoBitrate, 5000000);
    });

    test('job progress accepts numeric strings', () {
      final job = BackendJob.fromJson(<String, dynamic>{
        'jobId': 'job-1',
        'status': 'downloading',
        'progress': '42.5',
        'downloaded': '1024',
        'total': '4096',
        'speed': '512.5',
      });

      expect(job.progress, 42.5);
      expect(job.downloadedBytes, 1024);
      expect(job.totalBytes, 4096);
      expect(job.speedBytesPerSecond, 512.5);
    });

    test('isBackendResolved survives a json round trip', () {
      const original = NicoQuality(
        id: '360p',
        label: '360p',
        height: 360,
        isAvailable: true,
        isBackendResolved: true,
      );
      final decoded = NicoQuality.fromJson(original.toJson());
      expect(decoded.isBackendResolved, isTrue);
      expect(decoded.id, '360p');
    });
  });
}

class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._handler);

  final _Response Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = _handler(options);
    return ResponseBody.fromString(
      response.body,
      response.status,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }
}

class _Response {
  const _Response({required this.body, required this.status});
  final String body;
  final int status;
}
