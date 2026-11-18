import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

NicoVideoInfo _video(String id) => NicoVideoInfo(
      id: id,
      title: 'Test video $id',
      description: 'd',
      thumbnailUrl: 'https://img.example.com/$id.jpg',
      durationSeconds: 60,
      channelName: 'channel',
      channelId: 'c1',
      registeredAt: null,
      viewCount: 10,
      commentCount: 2,
      likeCount: 3,
      tags: const ['a'],
      qualities: [
        const NicoQuality(
          id: '360p',
          label: '360p',
          height: 360,
          isAvailable: true,
          isBackendResolved: true,
        ),
      ],
      sourceUrl: 'https://www.nicovideo.jp/watch/$id',
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('toggleWatchlist adds a video and reads it back', () async {
    final prefs = await PreferencesService.load();
    final video = _video('sm1');

    expect(prefs.isInWatchlist('sm1'), isFalse);

    await prefs.toggleWatchlist(video);
    expect(prefs.isInWatchlist('sm1'), isTrue);
    expect(prefs.watchlist.single.id, 'sm1');
    expect(prefs.watchlist.single.qualities.single.isBackendResolved, isTrue);

    await prefs.toggleWatchlist(video);
    expect(prefs.isInWatchlist('sm1'), isFalse);
    expect(prefs.watchlist, isEmpty);
  });

  test('watchlist persists to disk as json', () async {
    final prefs = await PreferencesService.load();
    await prefs.toggleWatchlist(_video('sm2'));

    final raw = SharedPreferences.getInstance();
    final instance = await raw;
    final list = instance.getStringList('watchlist') ?? const [];
    expect(list, hasLength(1));

    final decoded = NicoVideoInfo.fromJson(
      jsonDecode(list.single) as Map<String, dynamic>,
    );
    expect(decoded.id, 'sm2');
    expect(decoded.qualities.single.isBackendResolved, isTrue);
  });

  test('corrupt entries are skipped silently', () async {
    SharedPreferences.setMockInitialValues({
      'watchlist': ['{"id": broken json'],
    });
    final prefs = await PreferencesService.load();
    expect(prefs.watchlist, isEmpty);
  });
}
