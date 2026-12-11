import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/services/backend_niconico_service.dart';
import 'package:nicovid/services/ytdlp_service.dart';

Map<String, dynamic> _videoJson() => <String, dynamic>{
  'id': 'abc123',
  'title': 'Sample clip',
  'description': 'A sample',
  'duration': 95,
  'thumbnail': 'https://img.example.test/thumb.jpg',
  'uploader': 'Creator',
  'view_count': 4200,
  'like_count': 300,
  'tags': <String>['demo'],
  'is_live': false,
  'formats': <Map<String, dynamic>>[
    <String, dynamic>{
      'format_id': '137',
      'url': 'https://cdn.example.test/v720.mp4',
      'ext': 'mp4',
      'width': 1280,
      'height': 720,
      'fps': 30,
      'vcodec': 'avc1.640028',
      'acodec': 'none',
      'tbr': 2500,
    },
    <String, dynamic>{
      'format_id': '136',
      'url': 'https://cdn.example.test/v720-low.mp4',
      'ext': 'mp4',
      'width': 1280,
      'height': 720,
      'vcodec': 'avc1.640028',
      'acodec': 'none',
      'tbr': 1800,
    },
    <String, dynamic>{
      'format_id': '18',
      'url': 'https://cdn.example.test/v360.mp4',
      'ext': 'mp4',
      'width': 640,
      'height': 360,
      'vcodec': 'avc1.42001f',
      'acodec': 'mp4a.40.2',
      'tbr': 700,
      'abr': 96,
    },
    <String, dynamic>{
      'format_id': '140',
      'url': 'https://cdn.example.test/audio.m4a',
      'ext': 'm4a',
      'vcodec': 'none',
      'acodec': 'mp4a.40.2',
      'abr': 128,
      'tbr': 128,
    },
    <String, dynamic>{
      'format_id': 'sb0',
      'url': 'https://cdn.example.test/storyboard.mhtml',
      'ext': 'mhtml',
      'vcodec': 'none',
      'acodec': 'none',
    },
  ],
  'subtitles': <String, dynamic>{
    'en': <Map<String, dynamic>>[
      <String, dynamic>{'ext': 'srv3', 'url': 'https://example.test/en.srv3'},
      <String, dynamic>{'ext': 'vtt', 'url': 'https://example.test/en.vtt'},
    ],
  },
  'automatic_captions': <String, dynamic>{
    'ja': <Map<String, dynamic>>[
      <String, dynamic>{'ext': 'vtt', 'url': 'https://example.test/ja.vtt'},
    ],
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('YtdlpService.parseInfoJson', () {
    test('maps metadata and dedupes heights keeping the best rendition', () {
      final video = YtdlpService.parseInfoJson(
        _videoJson(),
        sourceUrl: 'https://example.test/watch/abc123',
      );

      expect(video.id, 'abc123');
      expect(video.title, 'Sample clip');
      expect(video.durationSeconds, 95);
      expect(video.viewCount, 4200);
      expect(video.channelName, 'Creator');
      expect(video.qualities.map((q) => q.height), <int?>[720, 360]);

      final best = video.qualities.first;
      expect(best.id, '137');
      expect(best.videoUrl, 'https://cdn.example.test/v720.mp4');
      // Split DASH stream gets the best audio rendition attached for muxing.
      expect(best.audioUrl, 'https://cdn.example.test/audio.m4a');

      final combined = video.qualities[1];
      expect(combined.audioUrl, isNull); // already contains audio
    });

    test('audio-only sources produce one downloadable audio quality', () {
      final video = YtdlpService.parseInfoJson(<String, dynamic>{
        'id': 'track1',
        'title': 'Song',
        'duration': 180,
        'formats': <Map<String, dynamic>>[
          <String, dynamic>{
            'format_id': '251',
            'url': 'https://cdn.example.test/track.opus',
            'ext': 'opus',
            'vcodec': 'none',
            'acodec': 'opus',
            'abr': 160,
          },
        ],
      }, sourceUrl: 'https://soundcloud.com/artist/track1');

      expect(video.platform, 'soundcloud');
      expect(video.qualities, hasLength(1));
      expect(video.qualities.single.videoUrl, isNull);
      expect(video.qualities.single.audioUrl, contains('track.opus'));
    });
  });

  group('YtdlpService.pickCaptionUrl', () {
    test('prefers manual subtitles and vtt tracks', () {
      expect(
        YtdlpService.pickCaptionUrl(_videoJson(), 'en'),
        'https://example.test/en.vtt',
      );
    });

    test('falls back to automatic captions for the requested language', () {
      expect(
        YtdlpService.pickCaptionUrl(_videoJson(), 'ja'),
        'https://example.test/ja.vtt',
      );
    });
  });

  group('YtdlpService.fetchVideo', () {
    test(
      'goes through the platform channel and parses the JSON dump',
      () async {
        const channel = MethodChannel('nicovid/ytdlp');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'init') return true;
              if (call.method == 'getInfoJson') {
                return jsonEncode(_videoJson());
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final service = YtdlpService(channel: channel);
        final video = await service.fetchVideo(
          'https://example.test/watch/abc',
        );

        expect(video.title, 'Sample clip');
        expect(video.qualities.first.videoUrl, isNotNull);
      },
    );

    test('invalid JSON dump becomes a BackendException, not a crash', () async {
      const channel = MethodChannel('nicovid/ytdlp');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'init') return true;
            if (call.method == 'getInfoJson') return 'not json at all';
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = YtdlpService(channel: channel);
      await expectLater(
        () => service.fetchVideo('https://example.test/watch/abc'),
        throwsA(isA<BackendException>()),
      );
    });

    test('native init failure becomes a BackendException', () async {
      const channel = MethodChannel('nicovid/ytdlp');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(
              code: 'ytdlp_init_failed',
              message: 'extract failed',
            );
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = YtdlpService(channel: channel);
      await expectLater(
        () => service.fetchVideo('https://example.test/watch/abc'),
        throwsA(isA<BackendException>()),
      );
    });
  });
}
