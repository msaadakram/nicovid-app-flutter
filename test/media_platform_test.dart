import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/media_platform.dart';

void main() {
  group('MediaPlatforms catalog', () {
    test('contains all 32 named website platforms with bundled logos', () {
      const expectedIds = <String>{
        'niconico',
        'tiktok',
        'instagram',
        'facebook',
        'twitter',
        'bilibili',
        'twitch',
        'kick',
        'soundcloud',
        'vimeo',
        'reddit',
        'dailymotion',
        'snapchat',
        'linkedin',
        'pinterest',
        'twitcasting',
        'threads',
        'bluesky',
        'rumble',
        'vk',
        'okru',
        'tumblr',
        'streamable',
        'loom',
        'bandcamp',
        'mixcloud',
        'ted',
        'imgur',
        '9gag',
        'odysee',
        'coub',
        'medal',
      };

      expect(MediaPlatforms.supported.length, 32);
      expect(MediaPlatforms.supported.map((p) => p.id).toSet(), expectedIds);
      for (final platform in MediaPlatforms.supported) {
        expect(
          File(platform.logoAsset).existsSync(),
          isTrue,
          reason: '${platform.name} is missing ${platform.logoAsset}',
        );
      }
    });

    test('detects full domains and mobile shortlinks safely', () {
      expect(
        MediaPlatforms.tryDetect('https://vm.tiktok.com/abc')?.id,
        'tiktok',
      );
      expect(MediaPlatforms.tryDetect('https://b23.tv/abc')?.id, 'bilibili');
      expect(MediaPlatforms.tryDetect('https://v.redd.it/abc')?.id, 'reddit');
      expect(
        MediaPlatforms.tryDetect('https://artist.bandcamp.com/track/song')?.id,
        'bandcamp',
      );
      expect(
        MediaPlatforms.tryDetect('https://tiktok.com.evil.example/video'),
        isNull,
      );
      expect(
        MediaPlatforms.detect('https://example.com/media').id,
        'universal',
      );
    });

    test('uses dedicated routes only where the website defines them', () {
      expect(
        MediaPlatforms.endpointFor('niconico', 'info'),
        '/api/niconico/info',
      );
      expect(
        MediaPlatforms.endpointFor('tiktok', 'download'),
        '/api/tiktok/download',
      );
      expect(
        MediaPlatforms.endpointFor('soundcloud', 'audio'),
        '/api/soundcloud/audio',
      );
      expect(MediaPlatforms.endpointFor('twitter', 'info'), '/api/info');
      expect(
        MediaPlatforms.endpointFor('bilibili', 'download'),
        '/api/download',
      );
      expect(MediaPlatforms.endpointFor('medal', 'audio'), '/api/audio');
      expect(MediaPlatforms.endpointFor('unknown', 'info'), '/api/info');
    });

    test('normalizes NicoNico and public URLs but excludes YouTube', () {
      expect(
        MediaPlatforms.normalizeUrl('sm9'),
        'https://www.nicovideo.jp/watch/sm9',
      );
      expect(
        MediaPlatforms.normalizeUrl('nicovideo://watch/sm9'),
        'https://www.nicovideo.jp/watch/sm9',
      );
      expect(
        MediaPlatforms.normalizeUrl('vm.tiktok.com/abc'),
        'https://vm.tiktok.com/abc',
      );
      expect(
        MediaPlatforms.normalizeUrl('https://www.youtube.com/watch?v=1'),
        isNull,
      );
      expect(MediaPlatforms.normalizeUrl('https://youtu.be/abc'), isNull);
      expect(MediaPlatforms.normalizeUrl('not a url'), isNull);
    });

    test('marks audio-first platforms and known deep links', () {
      expect(MediaPlatforms.isAudioOnly('soundcloud'), isTrue);
      expect(MediaPlatforms.isAudioOnly('bandcamp'), isTrue);
      expect(MediaPlatforms.isAudioOnly('mixcloud'), isTrue);
      expect(MediaPlatforms.isAudioOnly('tiktok'), isFalse);
      expect(
        MediaPlatforms.isKnownDeepLink('https://x.com/a/status/1'),
        isTrue,
      );
      expect(
        MediaPlatforms.isKnownDeepLink('https://example.com/video'),
        isFalse,
      );
      expect(
        MediaPlatforms.isKnownDeepLink('https://www.nicovideo.jp/my'),
        isFalse,
      );
    });
  });
}
