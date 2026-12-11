import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../core/app_strings.dart';
import '../models/media_platform.dart';
import '../models/nico_video.dart';
import '../models/transcript.dart';
import 'backend_niconico_service.dart';
import 'transcript_service.dart';

/// On-device yt-dlp extraction (via the `nicovid/ytdlp` Android bridge).
///
/// This replaces the backend `/info` calls: titles, thumbnails and direct
/// stream URLs are resolved inside the app with the bundled yt-dlp/Python
/// runtime, and downloads/FFmpeg muxing then happen locally too. The only
/// remaining server use in the app is Whisper transcription.
class YtdlpService {
  YtdlpService({
    MethodChannel? channel,
    Dio? dio,
    Future<Map<String, dynamic>> Function(String url)? infoOverride,
  }) : _channel = channel ?? const MethodChannel('nicovid/ytdlp'),
       _dio = dio ?? Dio(),
       _infoOverride = infoOverride;

  final MethodChannel _channel;
  final Dio _dio;
  final Future<Map<String, dynamic>> Function(String url)? _infoOverride;

  bool _initialized = false;

  /// Extracts the bundled yt-dlp/Python runtime on first use.
  Future<void> init() async {
    if (_initialized) return;
    try {
      await _channel.invokeMethod<bool>('init');
      _initialized = true;
    } on PlatformException catch (error) {
      throw BackendException(error.message ?? AppStrings.loadVideoError);
    } on MissingPluginException {
      throw BackendException(AppStrings.loadVideoError);
    } catch (_) {
      // Never let a native-bridge failure escape as an unhandled error.
      throw BackendException(AppStrings.loadVideoError);
    }
  }

  /// Runs yt-dlp `-j` on the device and returns the parsed JSON object.
  Future<Map<String, dynamic>> fetchInfoJson(String url) async {
    final override = _infoOverride;
    if (override != null) return override(url);
    await init();
    final String? raw;
    try {
      raw = await _channel.invokeMethod<String>(
        'getInfoJson',
        <String, dynamic>{'url': url},
      );
    } on PlatformException catch (error) {
      throw BackendException(
        _cleanYtdlpError(error.message) ?? AppStrings.loadVideoError,
      );
    } on MissingPluginException {
      throw BackendException(AppStrings.loadVideoError);
    } catch (_) {
      throw BackendException(AppStrings.loadVideoError);
    }
    if (raw == null || raw.trim().isEmpty) {
      throw BackendException(AppStrings.loadVideoError);
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw BackendException(AppStrings.loadVideoError);
    }
    final map = _asMap(decoded);
    if (map == null) throw BackendException(AppStrings.loadVideoError);
    // Playlists: --no-playlist normally prevents this, but handle entries
    // defensively by taking the first real entry.
    final entries = _asList(map['entries']);
    for (final entry in entries) {
      final entryMap = _asMap(entry);
      if (entryMap != null && entryMap.isNotEmpty) return entryMap;
    }
    return map;
  }

  /// Resolves [url] into the app's media model entirely on-device.
  Future<NicoVideoInfo> fetchVideo(String url) async {
    final json = await fetchInfoJson(url);
    return parseInfoJson(json, sourceUrl: url);
  }

  /// Downloads the best available caption track for [url] on-device.
  /// Returns empty when the source publishes no subtitles.
  Future<List<TranscriptCue>> fetchCaptionCues(
    String url, {
    String language = 'ja',
  }) async {
    final json = await fetchInfoJson(url);
    final captionUrl = pickCaptionUrl(json, language);
    if (captionUrl == null || captionUrl.isEmpty) {
      return const <TranscriptCue>[];
    }
    final response = await _dio.get<String>(
      captionUrl,
      options: Options(
        responseType: ResponseType.plain,
        headers: const <String, String>{
          'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
        },
      ),
    );
    return TranscriptService.parseSubtitleCues(response.data ?? '');
  }

  /// Converts a yt-dlp `--dump-json` object into [NicoVideoInfo] with direct
  /// stream URLs. Pure function — unit-tested without the native runtime.
  static NicoVideoInfo parseInfoJson(
    Map<String, dynamic> json, {
    required String sourceUrl,
  }) {
    final formats = <_ParsedFormat>[];
    for (final raw in _asList(json['formats'])) {
      final parsed = _parseFormat(raw);
      if (parsed != null) formats.add(parsed);
    }

    _ParsedFormat? bestAudio;
    for (final format in formats) {
      if (!format.hasVideo && format.hasAudio) {
        if (bestAudio == null ||
            format.audioBitrateKbps > bestAudio.audioBitrateKbps) {
          bestAudio = format;
        }
      }
    }

    final qualities = <NicoQuality>[];
    final seenHeights = <int>{};
    final videoFormats = formats.where((f) => f.hasVideo).toList()
      ..sort((a, b) {
        final byHeight = (b.height ?? 0).compareTo(a.height ?? 0);
        if (byHeight != 0) return byHeight;
        final byAudio = (b.hasAudio ? 1 : 0).compareTo(a.hasAudio ? 1 : 0);
        if (byAudio != 0) return byAudio;
        return b.tbrKbps.compareTo(a.tbrKbps);
      });
    for (final format in videoFormats) {
      final height = format.height;
      if (height != null) {
        if (seenHeights.contains(height)) continue;
        seenHeights.add(height);
      }
      final fpsTag = format.fps >= 50 ? '60' : '';
      final label = height != null
          ? '${height}p$fpsTag'
          : (format.label.isNotEmpty ? format.label : format.ext.toUpperCase());
      qualities.add(
        NicoQuality(
          id: format.id.isNotEmpty ? format.id : label,
          label: label,
          height: height,
          width: format.width,
          videoBitrate: format.tbrKbps > 0 ? format.tbrKbps * 1000 : null,
          audioBitrate: _audioBitrateBps(format, bestAudio),
          isAvailable: true,
          videoUrl: format.url,
          audioUrl: format.hasAudio ? null : bestAudio?.url,
        ),
      );
    }

    if (qualities.isEmpty && bestAudio != null) {
      qualities.add(
        NicoQuality(
          id: 'best',
          label: AppStrings.bestQuality,
          audioBitrate: bestAudio.audioBitrateKbps * 1000,
          isAvailable: true,
          audioUrl: bestAudio.url,
        ),
      );
    } else if (qualities.isEmpty) {
      final directUrl = _stringOf(json['url']);
      if (directUrl.isNotEmpty) {
        qualities.add(
          NicoQuality(
            id: 'best',
            label: AppStrings.bestQuality,
            isAvailable: true,
            videoUrl: directUrl,
          ),
        );
      }
    }

    var thumbnail = _stringOf(json['thumbnail']);
    if (thumbnail.isEmpty) {
      final thumbs = _asList(json['thumbnails']);
      for (final rawThumb in thumbs.reversed) {
        final url = _stringOf(_asMap(rawThumb)?['url']);
        if (url.isNotEmpty) {
          thumbnail = url;
          break;
        }
      }
    }

    final detected = MediaPlatforms.detect(sourceUrl);
    final extractorPlatform = MediaPlatforms.byId(
      _stringOf(json['extractor_key']).toLowerCase(),
    );
    final platformId = detected.id != MediaPlatforms.universalId
        ? detected.id
        : extractorPlatform.id;

    return NicoVideoInfo(
      id: _stringOf(json['id']),
      title: _stringOf(json['title']),
      description: _stringOf(json['description']),
      thumbnailUrl: thumbnail,
      durationSeconds: _intOf(json['duration']) ?? 0,
      channelName: _firstString(<dynamic>[
        json['channel'],
        json['uploader'],
        json['creator'],
      ]),
      channelId: _stringOf(json['channel_id']),
      registeredAt: _parseUploadDate(json),
      viewCount: _intOf(json['view_count'] ?? json['viewCount']) ?? 0,
      commentCount: _intOf(json['comment_count']) ?? 0,
      likeCount: _intOf(json['like_count']) ?? 0,
      tags: _asList(json['tags']).map((t) => t.toString()).toList(),
      qualities: qualities,
      sourceUrl: sourceUrl,
      platform: platformId,
      isLive: json['is_live'] == true,
    );
  }

  /// Picks the best caption URL from a yt-dlp info object for [language].
  /// Ranking: exact language (manual, then automatic) > language-prefix
  /// variants > English/Japanese > anything available.
  static String? pickCaptionUrl(Map<String, dynamic> json, String language) {
    final sources = <Map<String, dynamic>>[];
    for (final sourceKey in const <String>['subtitles', 'automatic_captions']) {
      final tracks = _asMap(json[sourceKey]);
      if (tracks != null && tracks.isNotEmpty) sources.add(tracks);
    }
    if (sources.isEmpty) return null;

    final base = language.split('-').first.toLowerCase();
    final candidates = <({Map<String, dynamic> tracks, String key})>[];
    void consider(bool Function(String key) test) {
      for (final tracks in sources) {
        for (final key in tracks.keys) {
          final already = candidates.any(
            (c) => identical(c.tracks, tracks) && c.key == key,
          );
          if (!already && test(key)) {
            candidates.add((tracks: tracks, key: key));
          }
        }
      }
    }

    consider((key) => key == language);
    consider((key) => key.toLowerCase().startsWith(base));
    consider((key) => key == 'en');
    consider((key) => key == 'ja');
    consider((_) => true);

    for (final candidate in candidates) {
      final url = _bestCaptionVariantUrl(candidate.tracks, candidate.key);
      if (url != null) return url;
    }
    return null;
  }

  static String? _bestCaptionVariantUrl(
    Map<String, dynamic> tracks,
    String key,
  ) {
    String? bestUrl;
    var bestScore = -1;
    for (final rawVariant in _asList(tracks[key])) {
      final variant = _asMap(rawVariant);
      final url = _stringOf(variant?['url']);
      if (url.isEmpty) continue;
      final ext = _stringOf(variant?['ext']).toLowerCase();
      final score = switch (ext) {
        'vtt' => 3,
        'srt' => 2,
        'ttml' => 1,
        _ => 0,
      };
      if (score > bestScore) {
        bestScore = score;
        bestUrl = url;
      }
    }
    return bestUrl;
  }

  static _ParsedFormat? _parseFormat(dynamic raw) {
    final format = _asMap(raw);
    if (format == null) return null;
    final url = _stringOf(format['url']);
    if (url.isEmpty) return null;
    final vcodec = _stringOf(format['vcodec']).toLowerCase();
    final acodec = _stringOf(format['acodec']).toLowerCase();
    final hasVideo = vcodec.isNotEmpty && vcodec != 'none';
    final hasAudio = acodec.isNotEmpty && acodec != 'none';
    if (!hasVideo && !hasAudio) return null; // storyboard / thumbnail track

    var height = _intOf(format['height']);
    final width = _intOf(format['width']);
    if (height == null) {
      final resMatch = RegExp(r'\d+\s*[x×]\s*(\d+)')
          .firstMatch(_stringOf(format['resolution']));
      height = resMatch == null ? null : int.tryParse(resMatch.group(1)!);
    }
    final tbr = _numOf(format['tbr'])?.round() ?? 0;
    final abr = _numOf(format['abr'])?.round() ?? (hasVideo ? 0 : tbr);
    return _ParsedFormat(
      id: _stringOf(format['format_id']),
      url: url,
      ext: _stringOf(format['ext']),
      label: _stringOf(format['format_note']),
      width: width,
      height: height,
      fps: _intOf(format['fps']) ?? 30,
      tbrKbps: tbr,
      audioBitrateKbps: abr,
      hasVideo: hasVideo,
      hasAudio: hasAudio,
    );
  }

  static DateTime? _parseUploadDate(Map<String, dynamic> json) {
    final timestamp = _numOf(json['timestamp']);
    if (timestamp != null && timestamp > 0) {
      return DateTime.fromMillisecondsSinceEpoch(
        (timestamp * 1000).round(),
        isUtc: true,
      ).toLocal();
    }
    final raw = _stringOf(json['upload_date']);
    if (RegExp(r'^\d{8}$').hasMatch(raw)) {
      return DateTime.tryParse(
        '${raw.substring(0, 4)}-${raw.substring(4, 6)}-${raw.substring(6, 8)}',
      );
    }
    return DateTime.tryParse(raw);
  }

  static String? _cleanYtdlpError(String? message) {
    if (message == null || message.trim().isEmpty) return null;
    final lines = message
        .split('\n')
        .map((line) => line.trim())
        .where(
          (line) => line.contains(':') || line.toLowerCase().contains('error'),
        )
        .toList();
    final line = lines.isEmpty ? message.trim() : lines.last;
    // Strip yt-dlp's "ERROR: " prefix for a cleaner toast.
    return line.replaceFirst(RegExp(r'^ERROR:\s*'), '');
  }

  static int? _audioBitrateBps(_ParsedFormat format, _ParsedFormat? bestAudio) {
    final kbps = format.audioBitrateKbps > 0
        ? format.audioBitrateKbps
        : (format.hasAudio ? 0 : (bestAudio?.audioBitrateKbps ?? 0));
    return kbps > 0 ? kbps * 1000 : null;
  }

  static String _firstString(List<dynamic> values) {
    for (final value in values) {
      final text = _stringOf(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _stringOf(dynamic value) =>
      value == null ? '' : value.toString();

  static int? _intOf(dynamic value) => _numOf(value)?.toInt();

  static num? _numOf(dynamic value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static List<dynamic> _asList(dynamic value) =>
      value is List ? value : const <dynamic>[];
}

class _ParsedFormat {
  const _ParsedFormat({
    required this.id,
    required this.url,
    required this.ext,
    required this.label,
    required this.width,
    required this.height,
    required this.fps,
    required this.tbrKbps,
    required this.audioBitrateKbps,
    required this.hasVideo,
    required this.hasAudio,
  });

  final String id;
  final String url;
  final String ext;
  final String label;
  final int? width;
  final int? height;
  final int fps;
  final int tbrKbps;
  final int audioBitrateKbps;
  final bool hasVideo;
  final bool hasAudio;
}
