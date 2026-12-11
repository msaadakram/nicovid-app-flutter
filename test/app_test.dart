import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';

void main() {
  group('isNiconicoLink', () {
    test('accepts watch links', () {
      expect(isNiconicoLink('https://www.nicovideo.jp/watch/sm9'), isTrue);
      expect(isNiconicoLink('https://nicovideo.jp/watch/sm9?ref=sm9'), isTrue);
    });

    test('accepts the nicovideo scheme', () {
      expect(isNiconicoLink('nicovideo://watch/sm9'), isTrue);
    });

    test('rejects unrelated links', () {
      expect(isNiconicoLink('https://example.com/watch/sm9'), isFalse);
      expect(isNiconicoLink('https://www.nicovideo.jp/my/mypage'), isFalse);
      expect(isNiconicoLink('/'), isFalse);
      expect(isNiconicoLink(''), isFalse);
    });
  });

  group('isSupportedMediaLink', () {
    test('accepts named website platforms', () {
      expect(
        isSupportedMediaLink('https://www.tiktok.com/@user/video/1'),
        isTrue,
      );
      expect(isSupportedMediaLink('https://x.com/user/status/1'), isTrue);
      expect(
        isSupportedMediaLink('https://artist.bandcamp.com/track/song'),
        isTrue,
      );
      expect(isSupportedMediaLink('https://medal.tv/clips/abc'), isTrue);
    });

    test('does not claim universal or YouTube links as deep links', () {
      expect(isSupportedMediaLink('https://example.com/video'), isFalse);
      expect(isSupportedMediaLink('https://youtube.com/watch?v=abc'), isFalse);
    });
  });
}
