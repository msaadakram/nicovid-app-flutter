import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/niconico_service.dart';

void main() {
  group('NiconicoService.extractVideoId', () {
    test('extracts ids from watch page urls', () {
      expect(
        NiconicoService.extractVideoId('https://www.nicovideo.jp/watch/sm9'),
        'sm9',
      );
      expect(
        NiconicoService.extractVideoId('https://sp.nicovideo.jp/watch/sm9'),
        'sm9',
      );
      expect(NiconicoService.extractVideoId('https://nico.ms/sm9'), 'sm9');
      expect(
        NiconicoService.extractVideoId(
          'https://www.nicovideo.jp/watch/so12345678',
        ),
        'so12345678',
      );
      expect(
        NiconicoService.extractVideoId('https://www.nicovideo.jp/shorts/ss123'),
        'ss123',
      );
      expect(
        NiconicoService.extractVideoId('https://m.nicovideo.jp/watch/nm123'),
        'nm123',
      );
      expect(
        NiconicoService.extractVideoId('https://live.nicovideo.jp/watch/lv123'),
        'lv123',
      );
    });

    test('extracts ids from raw video ids', () {
      expect(NiconicoService.extractVideoId('sm9'), 'sm9');
      expect(NiconicoService.extractVideoId('so123'), 'so123');
      expect(NiconicoService.extractVideoId('nm123'), 'nm123');
      expect(NiconicoService.extractVideoId('1234567890'), '1234567890');
      expect(NiconicoService.extractVideoId('9'), '9');
    });

    test('ignores whitespace and query parameters', () {
      expect(
        NiconicoService.extractVideoId('  https://www.nicovideo.jp/watch/sm9?x=1  '),
        'sm9',
      );
      expect(NiconicoService.extractVideoId('sm9\n'), 'sm9');
    });

    test('returns null for unsupported input', () {
      expect(NiconicoService.extractVideoId(''), isNull);
      expect(NiconicoService.extractVideoId('   '), isNull);
      expect(NiconicoService.extractVideoId('hello world'), isNull);
      expect(NiconicoService.extractVideoId('https://example.com/x'), isNull);
      expect(
        NiconicoService.extractVideoId('https://www.youtube.com/watch?v=sm9'),
        isNull,
      );
    });
  });

  group('NiconicoService.isSupportedUrl', () {
    test('accepts niconico urls and ids', () {
      expect(
        NiconicoService.isSupportedUrl('https://www.nicovideo.jp/watch/sm9'),
        isTrue,
      );
      expect(NiconicoService.isSupportedUrl('https://nico.ms/sm9'), isTrue);
      expect(NiconicoService.isSupportedUrl('sm9'), isTrue);
      expect(NiconicoService.isSupportedUrl('1234567890'), isTrue);
    });

    test('rejects everything else', () {
      expect(NiconicoService.isSupportedUrl(''), isFalse);
      expect(NiconicoService.isSupportedUrl('hello world'), isFalse);
      expect(NiconicoService.isSupportedUrl('https://example.com/x'), isFalse);
    });
  });

  group('NicoQuality', () {
    test('maps the height to a badge', () {
      expect(
        NicoQuality.fromJson(
          const {'id': '1080', 'label': 'FHD 1080p', 'height': 1080},
        ).badge,
        'FHD',
      );
      expect(
        NicoQuality.fromJson(
          const {'id': '720', 'label': 'HD 720p', 'height': 720},
        ).badge,
        'HD',
      );
      expect(
        NicoQuality.fromJson(
          const {'id': '480', 'label': 'SD 480p', 'height': 480},
        ).badge,
        'SD',
      );
      expect(
        NicoQuality.fromJson(
          const {'id': '240', 'label': 'SD', 'height': 240},
        ).badge,
        'SD',
      );
      expect(
        NicoQuality.fromJson(const {'id': 'x', 'label': 'SD'}).badge,
        'SD',
      );
    });

    test('keeps labels, bitrates and urls through json', () {
      final quality = NicoQuality.fromJson(
        const {
          'id': '720',
          'label': 'HD 720p',
          'height': 720,
          'width': 1280,
          'videoBitrate': 2000000,
          'audioBitrate': 128000,
          'isAvailable': true,
          'videoUrl': 'https://example.com/video.m3u8',
          'audioUrl': 'https://example.com/audio.m3u8',
        },
      );

      expect(quality.id, '720');
      expect(quality.label, 'HD 720p');
      expect(quality.height, 720);
      expect(quality.width, 1280);
      expect(quality.videoBitrate, 2000000);
      expect(quality.audioBitrate, 128000);
      expect(quality.isAvailable, isTrue);
      expect(quality.videoUrl, 'https://example.com/video.m3u8');
      expect(quality.audioUrl, 'https://example.com/audio.m3u8');
    });
  });

  group('NicoVideoInfo', () {
    final info = NicoVideoInfo(
      id: 'sm9',
      title: 'タイトル',
      description: '説明',
      thumbnailUrl:
          'https://img.cdn.nimg.jp/s/nicovideo/thumbnails/9/9.original/a640x360l?key=abc',
      durationSeconds: 332,
      channelName: 'channel name',
      channelId: 'ch123',
      registeredAt: DateTime.utc(2007, 3, 6, 12),
      viewCount: 1234,
      commentCount: 56,
      likeCount: 78,
      tags: const ['tag1', 'tag2'],
      qualities: const [
        NicoQuality(
          id: '1080',
          label: 'FHD 1080p',
          height: 1080,
          width: 1920,
        ),
        NicoQuality(
          id: '720',
          label: 'HD 720p',
          height: 720,
          width: 1280,
          isAvailable: false,
        ),
      ],
      sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
    );

    test('round trips through json', () {
      final decoded = NicoVideoInfo.fromJson(info.toJson());

      expect(decoded.id, info.id);
      expect(decoded.title, info.title);
      expect(decoded.description, info.description);
      expect(decoded.thumbnailUrl, info.thumbnailUrl);
      expect(decoded.durationSeconds, info.durationSeconds);
      expect(decoded.channelName, info.channelName);
      expect(decoded.channelId, info.channelId);
      expect(decoded.registeredAt, info.registeredAt);
      expect(decoded.viewCount, info.viewCount);
      expect(decoded.commentCount, info.commentCount);
      expect(decoded.likeCount, info.likeCount);
      expect(decoded.tags, info.tags);
      expect(decoded.sourceUrl, info.sourceUrl);
      expect(decoded.isLive, isFalse);
      expect(decoded.requiresLogin, isFalse);
      expect(decoded.qualities.length, 2);
      expect(decoded.qualities.first.id, '1080');
      expect(decoded.qualities.first.label, 'FHD 1080p');
      expect(decoded.qualities.first.height, 1080);
      expect(decoded.qualities.first.width, 1920);
      expect(decoded.qualities.first.badge, 'FHD');
      expect(decoded.qualities.last.id, '720');
      expect(decoded.qualities.last.isAvailable, isFalse);
    });

    test('round trips through raw json', () {
      final decoded = NicoVideoInfo.fromRawJson(jsonEncode(info.toJson()));

      expect(decoded.id, info.id);
      expect(decoded.title, info.title);
      expect(decoded.qualities.length, info.qualities.length);
      expect(decoded.tags, info.tags);
    });
  });

  group('NicoErrorKind and NicoException', () {
    test('exposes stable error kinds', () {
      expect(NicoErrorKind.invalidUrl, 'invalid_url');
      expect(NicoErrorKind.notFound, 'not_found');
      expect(NicoErrorKind.privateVideo, 'private');
      expect(NicoErrorKind.geoBlocked, 'geo_blocked');
      expect(NicoErrorKind.network, 'network');
      expect(NicoErrorKind.unsupported, 'unsupported');
      expect(NicoErrorKind.unknown, 'unknown');
    });

    test('carries a message and a kind', () {
      final error = NicoException('boom', kind: NicoErrorKind.notFound);

      expect(error.message, 'boom');
      expect(error.kind, NicoErrorKind.notFound);
      expect(error.toString(), 'boom');
      expect(NicoException('boom').kind, NicoErrorKind.unknown);
      expect(error, isA<Exception>());
    });
  });

  group('NiconicoService', () {
    test('exposes the niconico base url', () {
      expect(NiconicoService.baseUrl, 'https://www.nicovideo.jp');
    });

    test('rejects unsupported input before any request', () async {
      final service = NiconicoService();

      await expectLater(
        service.fetchVideo('hello world'),
        throwsA(
          isA<NicoException>().having(
            (error) => error.kind,
            'kind',
            NicoErrorKind.invalidUrl,
          ),
        ),
      );
    });

    test('turns transport failures into exceptions and keeps qualities', () async {
      final dio = Dio()..httpClientAdapter = _OfflineAdapter();
      final service = NiconicoService(dio: dio);

      await expectLater(
        service.fetchVideo('sm9'),
        throwsA(
          isA<NicoException>().having(
            (error) => error.kind,
            'kind',
            NicoErrorKind.network,
          ),
        ),
      );

      const qualities = <NicoQuality>[
        NicoQuality(id: '720', label: 'HD 720p', height: 720, width: 1280),
      ];
      final resolved = await service.resolveStreams('sm9', qualities: qualities);

      expect(resolved.length, 1);
      expect(resolved.first.id, '720');
      expect(resolved.first.videoUrl, isNull);
      expect(resolved.first.audioUrl, isNull);
    });
  });

  group('NiconicoService.resolveStreams', () {
    test('sends frontend headers and parses video+audio urls from HLS master', () async {
      final adapter = _ScriptedAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final service = NiconicoService(dio: dio);

      const original = <NicoQuality>[
        NicoQuality(id: '360p', label: 'SD 360p', height: 360),
      ];
      final resolved = await service.resolveStreams('sm9', qualities: original);

      expect(service.lastResolveError, isNull);
      expect(adapter.hlsRequestHeaders, isNotNull);
      expect(
        adapter.hlsRequestHeaders!['x-frontend-id']?.toString().toLowerCase(),
        '6',
      );
      expect(
        adapter.hlsRequestHeaders!['x-frontend-version']?.toString().toLowerCase(),
        '0',
      );

      final merged = resolved.firstWhere((q) => q.height == 360);
      expect(merged.videoUrl, contains('video360.m3u8'));
      expect(merged.audioUrl, contains('audio128.m3u8'));
    });

    test('records lastResolveError when the HLS access service answers 400', () async {
      final adapter = _ScriptedAdapter(failHls: true);
      final dio = Dio()..httpClientAdapter = adapter;
      final service = NiconicoService(dio: dio);

      const original = <NicoQuality>[
        NicoQuality(id: '360p', label: 'SD 360p', height: 360),
      ];
      final resolved = await service.resolveStreams('sm9', qualities: original);

      expect(resolved.length, 1);
      expect(resolved.first.videoUrl, isNull);
      expect(service.lastResolveError, isNotNull);
      expect(service.lastResolveError, contains('400'));
    });
  });
}

class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter({this.failHls = false});

  final bool failHls;
  Map<String, dynamic>? hlsRequestHeaders;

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

    if (path.contains('/api/watch/v3_guest') && method == 'GET') {
      final body = jsonEncode(<String, dynamic>{
        'meta': <String, dynamic>{'status': 200},
        'data': <String, dynamic>{
          'client': <String, dynamic>{'watchTrackId': 'track-123'},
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
      hlsRequestHeaders = options.headers.map(
        (key, value) => MapEntry(key.toLowerCase(), value),
      );
      if (failHls) {
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{
            'meta': <String, dynamic>{'status': 400, 'errorCode': 'INVALID_PARAMETER'},
          }),
          400,
          headers: <String, List<String>>{
            'content-type': <String>['application/json'],
          },
        );
      }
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

class _OfflineAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );
  }
}
