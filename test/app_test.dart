import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';

void main() {
  group('isNiconicoLink', () {
    test('accepts watch links', () {
      expect(
        isNiconicoLink('https://www.nicovideo.jp/watch/sm9'),
        isTrue,
      );
      expect(
        isNiconicoLink('https://nicovideo.jp/watch/sm9?ref=sm9'),
        isTrue,
      );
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
}
