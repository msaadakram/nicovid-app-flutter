import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/nico_video.dart';
import '../models/transcript.dart';

/// Machine readable error categories reported through [NicoException.kind].
final class NicoErrorKind {
  /// The input is not a valid niconico URL or video id.
  static const String invalidUrl = 'invalid_url';

  /// The requested video does not exist.
  static const String notFound = 'not_found';

  /// The requested video is private, members only or needs a login.
  static const String privateVideo = 'private';

  /// The requested video is blocked in the current region.
  static const String geoBlocked = 'geo_blocked';

  /// A network connection failed or timed out.
  static const String network = 'network';

  /// The requested operation is not supported.
  static const String unsupported = 'unsupported';

  /// An unexpected failure happened.
  static const String unknown = 'unknown';
}

/// Error thrown when a niconico operation cannot be completed.
final class NicoException implements Exception {
  /// Creates an exception with a human readable [message] and an error [kind].
  NicoException(this.message, {this.kind = NicoErrorKind.unknown});

  /// Human readable description of the failure.
  final String message;

  /// Machine readable category of the failure, see [NicoErrorKind].
  final String kind;

  @override
  String toString() => message;
}

/// Downloads metadata and stream information of niconico videos.
final class NiconicoService {
  /// Creates a service. A custom [dio] client can be injected for testing.
  NiconicoService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 20),
                headers: const <String, String>{'User-Agent': _userAgent},
              ),
            );

  /// Base URL of the niconico web service.
  static const String baseUrl = 'https://www.nicovideo.jp';

  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 13; SM-G991B) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const String _nvapiBaseUrl = 'https://nvapi.nicovideo.jp';

  static final RegExp _bareIdPattern = RegExp(
    r'^(sm|so|nm|na|nn|ss|lv)?(\d+)$',
    caseSensitive: false,
  );

  static final RegExp _urlIdPattern = RegExp(
    r'(?:watch|shorts|embedded|/)(sm|so|nm|na|nn|ss|lv)?(\d+)',
    caseSensitive: false,
  );

  static final RegExp _ldJsonPattern = RegExp(
    r'''<script[^>]*type\s*=\s*["']application/ld\+json["'][^>]*>([\s\S]*?)</script>''',
    caseSensitive: false,
  );

  static final RegExp _titlePattern = RegExp(
    r'''<title[^>]*>([\s\S]*?)</title>''',
    caseSensitive: false,
  );

  static final RegExp _isoDurationPattern = RegExp(
    r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
    caseSensitive: false,
  );

  static const List<String> _privateMarkers = <String>[
    'Just for the members',
    'この動画_deleted',
    'この動画は非公開',
    'この動画が削除されました',
    '"isPrivate":true',
    '"isPrivate": true',
  ];

  static const List<String> _geoBlockedMarkers = <String>[
    '地域限定公開',
    '海外から閲覧できません',
    '日本国外からの閲覧はできません',
  ];

  final Dio _dio;

  /// Returns the raw video id (e.g. "sm9", "so12345678", "1234567890") or
  /// null when the input is not a niconico id/url.
  static String? extractVideoId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final bare = _bareIdPattern.firstMatch(trimmed);
    if (bare != null) {
      final prefix = bare.group(1)?.toLowerCase() ?? '';
      final digits = bare.group(2)!;
      return prefix.isEmpty ? digits : '$prefix$digits';
    }

    final host = _hostOf(trimmed);
    if (host == null || !_isNiconicoHost(host)) return null;

    final match = _urlIdPattern.firstMatch(trimmed);
    if (match == null) return null;

    final prefix = match.group(1)?.toLowerCase() ?? '';
    final digits = match.group(2)!;
    return prefix.isEmpty ? digits : '$prefix$digits';
  }

  /// Human readable check for supported niconico inputs.
  static bool isSupportedUrl(String input) => extractVideoId(input) != null;

  /// Fetches metadata + available qualities for a watch page url or raw video id.
  Future<NicoVideoInfo> fetchVideo(String urlOrId) async {
    final id = extractVideoId(urlOrId);
    if (id == null) {
      throw NicoException(
        'Not a valid niconico URL or video id: $urlOrId',
        kind: NicoErrorKind.invalidUrl,
      );
    }

    _PageMetadata page;
    try {
      page = _parseWatchPage(await _fetchWatchPage(id));
    } on NicoException catch (error) {
      // 404/private are terminal. A transport failure (offline device, TLS
      // failure, no route) means nothing to show either. Only HTTP errors on
      // the watch page (Niconico region blocks / CDN hiccups) fall back to
      // API-only metadata, which is served from a different host.
      if (error.kind == NicoErrorKind.notFound) rethrow;
      if (error.kind == NicoErrorKind.privateVideo) rethrow;
      if (error.kind == NicoErrorKind.network) rethrow;
      page = const _PageMetadata();
    }
    if (page.isPrivate) {
      throw NicoException(
        'This video is private or members only: $id',
        kind: NicoErrorKind.privateVideo,
      );
    }
    if (page.isGeoBlocked) {
      throw NicoException(
        'This video is blocked in this region: $id',
        kind: NicoErrorKind.geoBlocked,
      );
    }

    final apiData = await _fetchWatchApiData(id);
    return _buildVideoInfo(id: id, page: page, apiData: apiData);
  }

  /// Human-readable reason the last [resolveStreams] call produced no stream
  /// URLs, or null when it succeeded. Lets the UI surface failures instead of
  /// silently downloading nothing.
  String? lastResolveError;

  /// Resolves playable stream urls for each quality. Returns qualities with
  /// videoUrl/audioUrl filled in when possible. Never throws for "no streams":
  /// it returns the qualities with null urls so the UI can still show metadata.
  /// Inspect [lastResolveError] for the reason when that happens.
  Future<List<NicoQuality>> resolveStreams(
    String videoId, {
    List<NicoQuality> qualities = const <NicoQuality>[],
  }) async {
    lastResolveError = null;
    try {
      final id = extractVideoId(videoId) ?? videoId.trim();
      if (id.isEmpty) {
        lastResolveError = 'That link does not look like a Niconico video.';
        return qualities;
      }

      final apiData = await _fetchWatchApiData(id);
      if (apiData == null) {
        lastResolveError =
            'Niconico did not answer with video details. The network may be blocking the request — check the connection and try again.';
        return qualities;
      }

      final domand = _asMap(_asMap(apiData['media'])?['domand']);
      if (domand == null) {
        lastResolveError =
            'Niconico changed how streams are delivered (no domand media block). The video details are still shown.';
        return qualities;
      }

      final accessRightKey = domand['accessRightKey']?.toString();
      final watchTrackId = _asMap(apiData['client'])?['watchTrackId']?.toString();
      if (accessRightKey == null ||
          accessRightKey.isEmpty ||
          watchTrackId == null ||
          watchTrackId.isEmpty) {
        lastResolveError =
            'Niconico did not issue a streaming ticket for this video (it may be unpublished or region-restricted).';
        return qualities;
      }

      final videos = _availableVideos(domand);
      final audios = _availableAudios(domand);
      if (videos.isEmpty || audios.isEmpty) {
        lastResolveError = 'No playable renditions were published for this video.';
        return qualities;
      }

      final outputs = <List<String>>[
        for (final video in videos) <String>[video.$1, audios.first.$1],
      ];

      final response = await _dio.post<dynamic>(
        '$_nvapiBaseUrl/v1/watch/$id/access-rights/hls',
        data: <String, dynamic>{'outputs': outputs},
        queryParameters: <String, dynamic>{'actionTrackId': watchTrackId},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: <String, String>{
            'Accept': 'application/json;charset=utf-8',
            'Content-Type': 'application/json',
            'X-Access-Right-Key': accessRightKey,
            'X-Request-With': 'https://www.nicovideo.jp',
            'X-Frontend-ID': '6',
            'X-Frontend-Version': '0',
            'User-Agent': _userAgent,
            'Referer': 'https://www.nicovideo.jp/watch/$id',
          },
        ),
      );

      final responseMap = _decodeMap(response.data);
      final contentUrl = _asMap(responseMap?['data'])?['contentUrl']?.toString();
      if (contentUrl == null || contentUrl.isEmpty) {
        lastResolveError =
            'The stream service sent no playlist address (HTTP ${response.statusCode}).';
        return qualities;
      }

      final playlistResponse = await _dio.get<dynamic>(
        contentUrl,
        options: Options(
          responseType: ResponseType.plain,
          headers: <String, String>{
            'User-Agent': _userAgent,
            'Referer': 'https://www.nicovideo.jp/watch/$id',
          },
        ),
      );
      final playlist = playlistResponse.data is String
          ? playlistResponse.data as String
          : '';

      final resolved = _parseHlsPlaylist(playlist, contentUrl);
      if (resolved.isEmpty) {
        lastResolveError =
            'The playlist was received but no playable renditions could be read from it.';
        return qualities;
      }
      return _mergeQualities(resolved, qualities);
    } on DioException catch (error) {
      final badHost = error.requestOptions.uri.host;
      final badCode = error.response?.statusCode;
      final regionHint = (badCode == 403 &&
              (badHost.contains('domand') ||
               badHost.contains('delivery') ||
               badHost.contains('nvapi') ||
               badHost.contains('cdn')))
          ? ' The video CDN refused the request (HTTP 403) — the video is very likely region-locked for streaming outside Japan.'
          : '';
      lastResolveError = switch (error.type) {
        DioExceptionType.badResponse =>
          'HTTP ${badCode ?? 'unknown'} from $badHost.$regionHint',
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Connection to Niconico timed out. Check the network and try again.',
        _ => 'Network error while contacting Niconico: ${error.message ?? error.type.name}.',
      };
      return qualities;
    } catch (error) {
      lastResolveError = 'Could not fetch the stream: $error';
      return qualities;
    }
  }

  /// Returns the subtitle (CC) tracks published for a video. The list is empty
  /// when the video has no captions or when the API is unavailable.
  Future<List<NicoSubtitleTrack>> fetchSubtitleTracks(String videoId) async {
    final id = extractVideoId(videoId) ?? videoId.trim();
    if (id.isEmpty) return const <NicoSubtitleTrack>[];

    final tracks = <NicoSubtitleTrack>[];

    try {
      final apiData = await _fetchWatchApiData(id);
      if (apiData != null) _collectSubtitleTracks(apiData, tracks);
    } catch (_) {
      // fall through to the legacy endpoint
    }

    if (tracks.isEmpty) {
      try {
        final response = await _dio.get<String>(
          'https://api.nicovideo.jp/api/watch/timedtext/$id',
          queryParameters: <String, dynamic>{'format': 'vtt'},
          options: Options(
            responseType: ResponseType.plain,
            headers: <String, String>{
              'User-Agent': _userAgent,
              'Referer': '$baseUrl/watch/$id',
            },
          ),
        );
        final body = response.data ?? '';
        if (body.contains('-->')) {
          tracks.add(
            NicoSubtitleTrack(
              url: '',
              language: 'ja',
              label: 'Timed text',
              format: 'vtt',
              inlineContent: body,
            ),
          );
        }
      } catch (_) {
        return tracks;
      }
    }

    return tracks;
  }

  /// Returns the timed comments (danmaku) of a video as transcript cues.
  /// Returns an empty list when comments are unavailable or disabled.
  Future<List<TranscriptCue>> fetchCommentCues(String videoId) async {
    final id = extractVideoId(videoId) ?? videoId.trim();
    if (id.isEmpty) return const <TranscriptCue>[];

    try {
      final apiData = await _fetchWatchApiData(id);
      final nvComment = _asMap(_asMap(apiData?['comment'])?['nvComment']);
      final server = _textOf(nvComment?['server']);
      final threadKey = _textOf(nvComment?['threadKey']);
      if (server == null || threadKey == null || server.isEmpty) {
        return const <TranscriptCue>[];
      }

      final response = await _dio.post<dynamic>(
        '$server/v1/threads',
        data: jsonEncode(<String, dynamic>{
          'additionals': <String, dynamic>{},
          'params': nvComment?['params'],
          'threadKey': threadKey,
        }),
        options: Options(
          contentType: 'text/plain;charset=UTF-8',
          headers: <String, String>{
            'Content-Type': 'text/plain;charset=UTF-8',
            'Origin': baseUrl,
            'Referer': '$baseUrl/',
            'X-Client-Os-Type': 'others',
            'User-Agent': _userAgent,
          },
        ),
      );

      final body = _decodeMap(response.data);
      final threads = _asList(_asMap(body?['data'])?['threads']);
      final cues = <TranscriptCue>[];
      for (final rawThread in threads) {
        final thread = _asMap(rawThread);
        for (final rawComment in _asList(thread?['comments'])) {
          final comment = _asMap(rawComment);
          if (comment == null) continue;
          final content = _textOf(comment['content']);
          if (content == null || content.isEmpty) continue;
          final time = _asInt(comment['time']) ?? 0;
          cues.add(
            TranscriptCue(
              start: Duration(milliseconds: time),
              text: content,
            ),
          );
        }
      }
      cues.sort((a, b) => a.start.compareTo(b.start));
      return cues;
    } catch (_) {
      return const <TranscriptCue>[];
    }
  }

  void _collectSubtitleTracks(dynamic value, List<NicoSubtitleTrack> tracks) {
    if (value is Map) {
      final map = _asMap(value);
      if (map != null) {
        final language =
            _textOf(map['language']) ?? _textOf(map['lang']) ?? '';
        final label = _textOf(map['label']) ??
            _textOf(map['name']) ??
            _textOf(map['title']) ??
            '';

        for (final entry in map.entries) {
          final url = entry.value is String ? entry.value as String : null;
          if (url == null) continue;
          if (!_looksLikeSubtitleUrl(url)) continue;
          final format = _subtitleFormatOf(url);
          tracks.add(
            NicoSubtitleTrack(
              url: url,
              language: language,
              label: label.isEmpty ? 'Subtitles' : label,
              format: format,
            ),
          );
        }
      }
      for (final child in value.values) {
        _collectSubtitleTracks(child, tracks);
      }
      return;
    }

    if (value is List) {
      for (final child in value) {
        _collectSubtitleTracks(child, tracks);
      }
    }
  }

  static bool _looksLikeSubtitleUrl(String url) {
    final lower = url.toLowerCase();
    if (!lower.startsWith('http')) return false;
    return lower.contains('.vtt') ||
        lower.contains('.webvtt') ||
        lower.contains('.ttml') ||
        lower.contains('.srt') ||
        lower.contains('timedtext') ||
        lower.contains('subtitle');
  }

  static String _subtitleFormatOf(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.ttml')) return 'ttml';
    if (lower.contains('.srt')) return 'srt';
    if (lower.contains('.xml')) return 'xml';
    return 'vtt';
  }

  Future<String> _fetchWatchPage(String id) async {
    try {
      final response = await _dio.get<dynamic>(
        '$baseUrl/watch/$id',
        options: Options(
          responseType: ResponseType.plain,
          headers: <String, String>{
            'User-Agent': _userAgent,
            'Accept-Language': 'ja,en;q=0.8',
            'Referer': 'https://www.nicovideo.jp/',
          },
        ),
      );

      final status = response.statusCode ?? 0;
      if (status == 404) {
        throw NicoException('Video not found: $id', kind: NicoErrorKind.notFound);
      }
      if (status == 403) {
        throw NicoException(
          'Niconico blocked the request for this video (HTTP 403). '
          'The video may be region-restricted or the network is blocked.',
          kind: NicoErrorKind.geoBlocked,
        );
      }
      if (status < 200 || status >= 300) {
        throw NicoException(
          'Unexpected response ($status) for video: $id',
          kind: NicoErrorKind.network,
        );
      }

      final data = response.data;
      if (data is String) return data;
      if (data == null) return '';
      return jsonEncode(data);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404) {
        throw NicoException('Video not found: $id', kind: NicoErrorKind.notFound);
      }
      if (status == 403) {
        throw NicoException(
          'Niconico blocked the request for this video (HTTP 403). '
          'The video may be region-restricted or the network is blocked.',
          kind: NicoErrorKind.geoBlocked,
        );
      }
      throw NicoException(
        'Network error while loading video info: ${error.message ?? error.type.name}',
        kind: NicoErrorKind.network,
      );
    }
  }

  Future<Map<String, dynamic>?> _fetchWatchApiData(String id) async {
    final actionTrackId = 'AAAAAAAAAA_${DateTime.now().millisecondsSinceEpoch}';
    final headers = <String, String>{
      'User-Agent': _userAgent,
      'Referer': 'https://www.nicovideo.jp/',
      'X-Frontend-ID': '6',
      'X-Frontend-Version': '0',
    };

    final modern = await _getWatchApi(
      '$baseUrl/api/watch/v3_guest/$id',
      actionTrackId: actionTrackId,
      headers: headers,
    );
    if (modern != null) return modern;

    return _getWatchApi(
      '$baseUrl/api/watch/v3_guest',
      actionTrackId: actionTrackId,
      headers: headers,
      videoId: id,
    );
  }

  Future<Map<String, dynamic>?> _getWatchApi(
    String url, {
    required String actionTrackId,
    required Map<String, String> headers,
    String? videoId,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        url,
        queryParameters: <String, dynamic>{
          'actionTrackId': actionTrackId,
          'videoId': ?videoId,
        },
        options: Options(headers: headers),
      );

      final body = _decodeMap(response.data);
      final data = body?['data'];
      return _asMap(data);
    } on DioException {
      return null;
    } catch (_) {
      return null;
    }
  }

  _PageMetadata _parseWatchPage(String html) {
    final ldMap = _extractLdJson(html);

    String? title;
    String? description;
    String? thumbnail;
    int? duration;
    String? uploadDate;
    String? author;
    var isPrivate = false;

    if (ldMap != null) {
      title = _textOf(ldMap['name']) ?? _textOf(ldMap['headline']);
      description = _textOf(ldMap['description']);
      thumbnail = _thumbnailFromLdJson(ldMap);
      duration = _parseDuration(ldMap['duration']);
      uploadDate = _textOf(ldMap['uploadDate']);
      author = _authorFromLdJson(ldMap);
      isPrivate = ldMap['isPrivate'] == true || ldMap['isAccessibleForPremium'] == false;
    }

    title ??= _metaContent(html, 'og:title');
    description ??= _metaContent(html, 'og:description');
    description ??= _metaContent(html, 'description');
    thumbnail ??= _metaContent(html, 'og:image');
    duration ??= _parseDuration(_metaContent(html, 'og:video:duration'));

    final documentTitle = _documentTitle(html);
    title ??= documentTitle;
    if (documentTitle != null &&
        (documentTitle.contains('Just for the members') ||
            documentTitle.contains('この動画_deleted'))) {
      isPrivate = true;
    }

    for (final marker in _privateMarkers) {
      if (html.contains(marker)) {
        isPrivate = true;
        break;
      }
    }

    var isGeoBlocked = false;
    for (final marker in _geoBlockedMarkers) {
      if (html.contains(marker)) {
        isGeoBlocked = true;
        break;
      }
    }

    return _PageMetadata(
      title: title,
      description: description,
      thumbnailUrl: thumbnail,
      durationSeconds: duration,
      uploadDate: uploadDate,
      author: author,
      isPrivate: isPrivate,
      isGeoBlocked: isGeoBlocked,
    );
  }

  NicoVideoInfo _buildVideoInfo({
    required String id,
    required _PageMetadata page,
    required Map<String, dynamic>? apiData,
  }) {
    final video = _asMap(apiData?['video']);
    final media = _asMap(apiData?['media']);
    final domand = _asMap(media?['domand']);
    final channel = _asMap(apiData?['channel']);
    final owner = _asMap(channel?['owner']);
    final count = _asMap(video?['count']);
    final apiThumbnail = _asMap(video?['thumbnail']);

    var qualities = _qualitiesFromDomand(domand);
    if (qualities.isEmpty) {
      qualities = _fallbackQualities();
    } else {
      qualities = _applyDirectStreams(
        qualities,
        _asMap(media?['smileInfo']),
      );
    }

    final thumbnail = _normalizeThumbnail(
      apiThumbnail?['url']?.toString() ??
          apiThumbnail?['middleUrl']?.toString() ??
          apiThumbnail?['largeUrl']?.toString() ??
          apiThumbnail?['player']?.toString() ??
          apiThumbnail?['ogp']?.toString() ??
          page.thumbnailUrl ??
          '',
    );

    final registeredAt = DateTime.tryParse(
      video?['registeredAt']?.toString() ?? page.uploadDate ?? '',
    );

    return NicoVideoInfo(
      id: _textOf(video?['id']) ?? id,
      title: _textOf(video?['title']) ?? page.title ?? id,
      description: _textOf(video?['description']) ?? page.description ?? '',
      thumbnailUrl: thumbnail,
      durationSeconds:
          _asInt(video?['duration']) ?? page.durationSeconds ?? 0,
      channelName:
          _textOf(owner?['nickname']) ??
          _textOf(owner?['name']) ??
          page.author ??
          '',
      channelId: _textOf(owner?['id']) ?? '',
      registeredAt: registeredAt,
      viewCount: _asInt(count?['view']) ?? 0,
      commentCount: _asInt(count?['comment']) ?? 0,
      likeCount: _asInt(count?['like']) ?? 0,
      tags: _tagsFromApi(apiData),
      qualities: qualities,
      sourceUrl: '$baseUrl/watch/$id',
      isLive: id.toLowerCase().startsWith('lv'),
    );
  }

  List<NicoQuality> _qualitiesFromDomand(Map<String, dynamic>? domand) {
    if (domand == null) return const <NicoQuality>[];

    final audios = _asList(domand['audios']);
    int? audioBitrate;
    for (final raw in audios) {
      final audio = _asMap(raw);
      if (audio == null) continue;
      if (audio['isAvailable'] == false) continue;
      final bitrate = _asInt(audio['bitRate']);
      if (bitrate != null && (audioBitrate == null || bitrate > audioBitrate)) {
        audioBitrate = bitrate;
      }
    }

    final qualities = <NicoQuality>[];
    for (final raw in _asList(domand['videos'])) {
      final video = _asMap(raw);
      if (video == null) continue;

      final id = video['id']?.toString() ?? '';
      final height = _asInt(video['height']) ?? int.tryParse(id);
      qualities.add(
        NicoQuality(
          id: id.isEmpty ? (height?.toString() ?? '') : id,
          label: _labelForHeight(height ?? 0),
          height: height,
          width: _asInt(video['width']),
          videoBitrate: _asInt(video['bitRate']),
          audioBitrate: audioBitrate,
          isAvailable: video['isAvailable'] != false,
        ),
      );
    }

    qualities.sort((a, b) => (b.height ?? 0).compareTo(a.height ?? 0));
    return qualities;
  }

  List<NicoQuality> _applyDirectStreams(
    List<NicoQuality> qualities,
    Map<String, dynamic>? smileInfo,
  ) {
    if (smileInfo == null || qualities.isEmpty) return qualities;

    final dmcVideos = _asList(smileInfo['DmcVideos']);
    final result = List<NicoQuality>.from(qualities);

    for (final raw in dmcVideos) {
      final dmc = _asMap(raw);
      if (dmc == null) continue;
      final url = _textOf(dmc['url']);
      if (url == null || url.isEmpty) continue;

      final height = _asInt(dmc['height']);
      var index = -1;
      if (height != null) {
        for (var i = 0; i < result.length; i++) {
          if (result[i].height == height) {
            index = i;
            break;
          }
        }
      }
      if (index < 0) index = result.length - 1;

      final current = result[index];
      result[index] = NicoQuality(
        id: current.id,
        label: current.label,
        height: current.height,
        width: current.width ?? _asInt(dmc['width']),
        videoBitrate: current.videoBitrate,
        audioBitrate: current.audioBitrate,
        isAvailable: current.isAvailable,
        videoUrl: current.videoUrl ?? url,
        audioUrl: current.audioUrl,
      );
    }

    if (dmcVideos.isEmpty) {
      final legacyUrl = _textOf(smileInfo['url']);
      if (legacyUrl != null && legacyUrl.isNotEmpty) {
        final last = result.length - 1;
        final current = result[last];
        result[last] = NicoQuality(
          id: current.id,
          label: current.label,
          height: current.height,
          width: current.width,
          videoBitrate: current.videoBitrate,
          audioBitrate: current.audioBitrate,
          isAvailable: current.isAvailable,
          videoUrl: current.videoUrl ?? legacyUrl,
          audioUrl: current.audioUrl,
        );
      }
    }

    return result;
  }

  List<NicoQuality> _fallbackQualities() => const <NicoQuality>[
        NicoQuality(
          id: '1080',
          label: 'FHD 1080p',
          height: 1080,
          width: 1920,
          isAvailable: false,
        ),
        NicoQuality(
          id: '720',
          label: 'HD 720p',
          height: 720,
          width: 1280,
          isAvailable: false,
        ),
        NicoQuality(
          id: '480',
          label: 'SD 480p',
          height: 480,
          width: 854,
          isAvailable: false,
        ),
      ];

  List<(String, int)> _availableVideos(Map<String, dynamic> domand) {
    final videos = <(String, int)>[];
    for (final raw in _asList(domand['videos'])) {
      final video = _asMap(raw);
      if (video == null) continue;
      if (video['isAvailable'] == false) continue;
      final id = video['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final height = _asInt(video['height']) ?? int.tryParse(id) ?? 0;
      videos.add((id, height));
    }
    videos.sort((a, b) => b.$2.compareTo(a.$2));
    return videos;
  }

  List<(String, int)> _availableAudios(Map<String, dynamic> domand) {
    final audios = <(String, int)>[];
    for (final raw in _asList(domand['audios'])) {
      final audio = _asMap(raw);
      if (audio == null) continue;
      if (audio['isAvailable'] == false) continue;
      final id = audio['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      audios.add((id, _asInt(audio['bitRate']) ?? 0));
    }
    audios.sort((a, b) => b.$2.compareTo(a.$2));
    return audios;
  }

  List<NicoQuality> _parseHlsPlaylist(String text, String playlistUrl) {
    if (text.trim().isEmpty) return const <NicoQuality>[];

    final qualities = <NicoQuality>[];
    String? audioUrl;
    var audioBandwidth = -1;
    var pending = <String, String>{};

    for (final rawLine in text.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXT-X-STREAM-INF:')) {
        pending = _parseStreamAttributes(
          line.substring('#EXT-X-STREAM-INF:'.length),
        );
        continue;
      }
      if (line.startsWith('#')) continue;
      if (pending.isEmpty) continue;

      final attributes = pending;
      pending = <String, String>{};

      final codecs = attributes['CODECS'] ?? '';
      final resolution = attributes['RESOLUTION'];
      final bandwidth = _asInt(attributes['BANDWIDTH']);
      final url = _absoluteUrl(playlistUrl, line);

      final hasVideoCodec = RegExp(
        r'avc\d|hvc\d|hev\d|vp0\d|av01',
        caseSensitive: false,
      ).hasMatch(codecs);
      final hasAudioCodec = RegExp(
        r'mp4a|ac-3|opus',
        caseSensitive: false,
      ).hasMatch(codecs);

      if (resolution == null || resolution.isEmpty) {
        if (hasAudioCodec && !hasVideoCodec) {
          final currentBandwidth = bandwidth ?? 0;
          if (currentBandwidth > audioBandwidth) {
            audioBandwidth = currentBandwidth;
            audioUrl = url;
          }
        }
        continue;
      }

      final parts = resolution.toLowerCase().split('x');
      final width = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
      final height = parts.length > 1 ? int.tryParse(parts[1]) : null;
      if (height == null) continue;

      qualities.add(
        NicoQuality(
          id: height.toString(),
          label: _labelForHeight(height),
          height: height,
          width: width,
          videoBitrate: bandwidth,
          videoUrl: hasVideoCodec ? url : null,
        ),
      );
    }

    qualities.sort((a, b) => (b.height ?? 0).compareTo(a.height ?? 0));

    if (audioUrl != null) {
      return qualities
          .map(
            (quality) => NicoQuality(
              id: quality.id,
              label: quality.label,
              height: quality.height,
              width: quality.width,
              videoBitrate: quality.videoBitrate,
              audioBitrate: quality.audioBitrate,
              isAvailable: quality.isAvailable,
              videoUrl: quality.videoUrl,
              audioUrl: audioUrl,
            ),
          )
          .toList();
    }

    return qualities;
  }

  static List<NicoQuality> _mergeQualities(
    List<NicoQuality> resolved,
    List<NicoQuality> original,
  ) {
    if (original.isEmpty) return resolved;

    final merged = <NicoQuality>[];
    for (final quality in resolved) {
      NicoQuality? match;
      for (final candidate in original) {
        if (quality.height != null && candidate.height == quality.height) {
          match = candidate;
          break;
        }
      }
      match ??= _findById(original, quality.id);

      merged.add(
        NicoQuality(
          id: quality.id,
          label: quality.label,
          height: quality.height,
          width: quality.width,
          videoBitrate: quality.videoBitrate ?? match?.videoBitrate,
          audioBitrate: quality.audioBitrate ?? match?.audioBitrate,
          isAvailable: quality.isAvailable,
          videoUrl: quality.videoUrl ?? match?.videoUrl,
          audioUrl: quality.audioUrl ?? match?.audioUrl,
        ),
      );
    }
    return merged;
  }

  static NicoQuality? _findById(List<NicoQuality> qualities, String id) {
    for (final quality in qualities) {
      if (quality.id == id) return quality;
    }
    return null;
  }

  static Map<String, String> _parseStreamAttributes(String input) {
    final attributes = <String, String>{};
    final pattern = RegExp(r'([A-Z0-9-]+)=("[^"]*"|[^,]*)');
    for (final match in pattern.allMatches(input)) {
      var value = match.group(2) ?? '';
      if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
        value = value.substring(1, value.length - 1);
      }
      attributes[match.group(1)!] = value;
    }
    return attributes;
  }

  static String _absoluteUrl(String base, String reference) {
    try {
      return Uri.parse(base).resolve(reference).toString();
    } catch (_) {
      return reference;
    }
  }

  static Map<String, dynamic>? _extractLdJson(String html) {
    for (final match in _ldJsonPattern.allMatches(html)) {
      final decoded = _decodeJson(match.group(1));
      final map = _asMap(decoded);
      if (map != null) return map;
      if (decoded is List) {
        for (final item in decoded) {
          final itemMap = _asMap(item);
          if (itemMap != null) return itemMap;
        }
      }
    }
    return null;
  }

  static String? _thumbnailFromLdJson(Map<String, dynamic> ldJson) {
    final candidates = <String>[];

    final thumbnailUrl = ldJson['thumbnailUrl'];
    if (thumbnailUrl is String) {
      candidates.add(thumbnailUrl);
    } else if (thumbnailUrl is List) {
      for (final item in thumbnailUrl) {
        if (item is String) candidates.add(item);
      }
    }

    final contentUrl = ldJson['contentUrl'];
    if (contentUrl is String) candidates.add(contentUrl);

    for (final candidate in candidates) {
      if (_looksLikeImageUrl(candidate)) return candidate;
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  static bool _looksLikeImageUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('nimg.jp') ||
        lower.contains('.jpg') ||
        lower.contains('.jpeg') ||
        lower.contains('.png') ||
        lower.contains('.webp');
  }

  static String? _authorFromLdJson(Map<String, dynamic> ldJson) {
    final author = ldJson['author'];
    final map = _asMap(author);
    if (map != null) return _textOf(map['name']);
    if (author is List) {
      for (final item in author) {
        final itemMap = _asMap(item);
        final name = _textOf(itemMap?['name']);
        if (name != null) return name;
      }
    }
    return null;
  }

  static String? _metaContent(String html, String key) {
    final tagPattern = RegExp(
      r'''<meta[^>]*?(?:property|name|itemprop)\s*=\s*["']''' +
          RegExp.escape(key) +
          r'''["'][^>]*>''',
      caseSensitive: false,
    );
    final tag = tagPattern.firstMatch(html)?.group(0);
    if (tag == null) return null;
    final content = RegExp(
      r'''content\s*=\s*["']([^"']*)["']''',
      caseSensitive: false,
    ).firstMatch(tag);
    return content?.group(1);
  }

  static String? _documentTitle(String html) {
    final raw = _titlePattern.firstMatch(html)?.group(1);
    if (raw == null) return null;
    final decoded = _decodeEntities(raw).trim();
    if (decoded.isEmpty) return null;
    return decoded.replaceFirst(
      RegExp(r'\s*[-–—|]\s*(ニコニコ動画|niconico)\s*$', caseSensitive: false),
      '',
    );
  }

  static String _normalizeThumbnail(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed.replaceAll('/a960x540l', '/a640x360l');
  }

  static String _labelForHeight(int height) {
    if (height >= 1080) return 'FHD 1080p';
    if (height >= 720) return 'HD 720p';
    if (height >= 480) return 'SD 480p';
    return 'SD';
  }

  static int? _parseDuration(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();

    final text = value.toString().trim();
    if (text.isEmpty) return null;

    final seconds = int.tryParse(text);
    if (seconds != null) return seconds;

    final match = _isoDurationPattern.firstMatch(text.toUpperCase());
    if (match == null) return null;

    final days = int.tryParse(match.group(1) ?? '') ?? 0;
    final hours = int.tryParse(match.group(2) ?? '') ?? 0;
    final minutes = int.tryParse(match.group(3) ?? '') ?? 0;
    final remainder = double.tryParse(match.group(4) ?? '') ?? 0;

    return days * 86400 + hours * 3600 + minutes * 60 + remainder.round();
  }

  static List<String> _tagsFromApi(Map<String, dynamic>? apiData) {
    if (apiData == null) return const <String>[];
    final items = _asList(_asMap(apiData['tag'])?['items']);
    final tags = <String>[];
    for (final raw in items) {
      final name = _textOf(_asMap(raw)?['name']);
      if (name != null && name.isNotEmpty) tags.add(name);
    }
    return tags;
  }

  static String? _textOf(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.trim().isEmpty ? null : value;
    return value.toString();
  }

  static int? _asInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return null;
  }

  static List<dynamic> _asList(dynamic value) {
    if (value is List) return value;
    return const <dynamic>[];
  }

  static Map<String, dynamic>? _decodeMap(dynamic value) {
    if (value is Map) return _asMap(value);
    if (value is String) return _asMap(_decodeJson(value));
    return null;
  }

  static dynamic _decodeJson(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      return jsonDecode(value);
    } catch (_) {
      return null;
    }
  }

  static String? _hostOf(String input) {
    var value = input;
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://').hasMatch(value);
    if (!hasScheme) {
      if (value.contains('://')) return null;
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    final host = uri?.host.toLowerCase() ?? '';
    return host.isEmpty ? null : host;
  }

  static bool _isNiconicoHost(String host) {
    final lower = host.toLowerCase();
    return lower == 'nico.ms' ||
        lower.endsWith('.nico.ms') ||
        lower == 'nicovideo.jp' ||
        lower.endsWith('.nicovideo.jp');
  }

  static String _decodeEntities(String value) {
    const amp = '&';
    return value
        .replaceAll('$amp' 'lt;', '<')
        .replaceAll('$amp' 'gt;', '>')
        .replaceAll('$amp' 'quot;', '"')
        .replaceAll('$amp' '#39;', "'")
        .replaceAll('$amp' 'apos;', "'")
        .replaceAll('$amp' 'nbsp;', ' ')
        .replaceAll('$amp' 'amp;', '&');
  }
}

final class _PageMetadata {
  const _PageMetadata({
    this.title,
    this.description,
    this.thumbnailUrl,
    this.durationSeconds,
    this.uploadDate,
    this.author,
    this.isPrivate = false,
    this.isGeoBlocked = false,
  });

  final String? title;
  final String? description;
  final String? thumbnailUrl;
  final int? durationSeconds;
  final String? uploadDate;
  final String? author;
  final bool isPrivate;
  final bool isGeoBlocked;
}
