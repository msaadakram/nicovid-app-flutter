import 'dart:async';

import 'package:dio/dio.dart';

import '../models/nico_video.dart';
import '../models/media_platform.dart';
import '../core/app_strings.dart';

/// Client for the multi-platform NicoVid backend (https://api.downforge.me).
///
/// The backend wraps yt-dlp + ffmpeg behind a job queue. It uses the same
/// dedicated and universal platform routes as the website:
/// - metadata + renditions via `POST /api/<platform>/info` or `/api/info`
/// - server-side download via `POST /api/<platform>/download` (and `/audio`)
/// - transcript (Whisper) via `POST /api/transcribe`
/// - job polling via `GET /api/job/:id`, result via `GET /job/:id/result`
/// - final file via `GET /download/:filename` (Range supported, short TTL)
class BackendNiconicoService {
  BackendNiconicoService({Dio? dio, this.baseUrl = defaultBaseUrl})
    : _dio = dio ?? Dio();

  static const String defaultBaseUrl = 'https://api.downforge.me';

  final String baseUrl;
  final Dio _dio;

  static const Map<String, String> _headers = <String, String>{
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Fetch title/duration/thumbnail/formats for any website-supported URL.
  Future<BackendVideoInfo> fetchInfo(String url) async {
    final normalizedUrl = _normalizeMediaUrl(url);
    final platform = MediaPlatforms.detect(normalizedUrl);
    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl${MediaPlatforms.endpointFor(platform.id, 'info')}',
        data: <String, dynamic>{'url': normalizedUrl},
        options: Options(headers: _headers),
      );
      final json = _unwrap(response.data);
      final data = _map(_asMap(json?['data']));
      if (data == null) {
        throw BackendException(
          AppStrings.serverVideoDetailsUnreadable(response.statusCode ?? 0),
        );
      }
      return BackendVideoInfo.fromJson(data, sourceUrl: normalizedUrl);
    } on DioException catch (error) {
      throw BackendException(_dioErrorMessage(error));
    }
  }

  Future<String> startVideoDownload(
    String url, {
    String? quality,
    String? formatId,
    String container = 'mp4',
  }) async {
    final normalizedUrl = _normalizeMediaUrl(url);
    final platform = MediaPlatforms.detect(normalizedUrl);
    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl${MediaPlatforms.endpointFor(platform.id, 'download')}',
        data: <String, dynamic>{
          'url': normalizedUrl,
          // the API insists on one of them (their rule, enforced server-side)
          if (formatId != null && formatId.trim().isNotEmpty)
            'format_id': formatId.trim()
          else
            'quality': quality ?? 'best',
          'container': container,
        },
        options: Options(headers: _headers),
      );
      final jobId = _jobId(response.data);
      if (jobId == null) {
        _throwJobError(response.data, AppStrings.videoDownloadRequest);
      }
      return jobId;
    } on DioException catch (error) {
      throw BackendException(_dioErrorMessage(error));
    }
  }

  Future<String> startAudioDownload(
    String url, {
    String format = 'mp3',
    int quality = 320,
  }) async {
    final normalizedUrl = _normalizeMediaUrl(url);
    final platform = MediaPlatforms.detect(normalizedUrl);
    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl${MediaPlatforms.endpointFor(platform.id, 'audio')}',
        data: <String, dynamic>{
          'url': normalizedUrl,
          'format': format,
          'quality': quality,
        },
        options: Options(headers: _headers),
      );
      final jobId = _jobId(response.data);
      if (jobId == null) {
        _throwJobError(response.data, AppStrings.audioDownloadRequest);
      }
      return jobId;
    } on DioException catch (error) {
      throw BackendException(_dioErrorMessage(error));
    }
  }

  Future<String> startTranscription(
    String url, {
    String format = 'txt',
    String language = 'ja',
  }) async {
    final normalizedUrl = _normalizeMediaUrl(url);
    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl/api/transcribe',
        data: <String, dynamic>{
          'url': normalizedUrl,
          'format': format,
          'language': language,
        },
        options: Options(headers: _headers),
      );
      final jobId = _jobId(response.data);
      if (jobId == null) {
        _throwJobError(response.data, AppStrings.transcriptionRequest);
      }
      return jobId;
    } on DioException catch (error) {
      throw BackendException(_dioErrorMessage(error));
    }
  }

  Future<BackendJob> getJob(String jobId) async {
    final response = await _dio.get<dynamic>(
      '$baseUrl/api/job/$jobId',
      options: Options(
        headers: const <String, String>{'Accept': 'application/json'},
      ),
    );
    final data = _map(_asMap(_unwrap(response.data)?['data']));
    if (data == null) {
      throw BackendException(
        '${AppStrings.couldNotPollJob} HTTP ${response.statusCode}.',
      );
    }
    return BackendJob.fromJson(data);
  }

  Future<BackendJobResult> getJobResult(String jobId) async {
    final response = await _dio.get<dynamic>(
      '$baseUrl/api/job/$jobId/result',
      options: Options(
        headers: const <String, String>{'Accept': 'application/json'},
      ),
    );
    final data = _map(_asMap(_unwrap(response.data)?['data']));
    if (data == null) {
      throw BackendException(
        '${AppStrings.couldNotReadJobResult} HTTP ${response.statusCode}.',
      );
    }
    return BackendJobResult.fromJson(data);
  }

  /// Poll until the job leaves the active states. Throws on failure/cancel.
  Future<BackendJobResult> waitForJob(
    String jobId, {
    Duration pollInterval = const Duration(milliseconds: 1500),
    void Function(BackendJob status)? onProgress,
    bool Function()? isCanceled,
  }) async {
    final deadline = DateTime.now().add(const Duration(minutes: 30));
    while (true) {
      if (isCanceled != null && isCanceled()) {
        throw const BackendCanceledException();
      }
      if (DateTime.now().isAfter(deadline)) {
        throw BackendException(AppStrings.serverJobTimedOut);
      }
      final job = await getJob(jobId);
      onProgress?.call(job);
      switch (job.status) {
        case BackendJobStatus.completed:
          final result = await getJobResult(jobId);
          if (result.hasFailed) {
            throw BackendException(AppStrings.serverReportedFailure);
          }
          return result;
        case BackendJobStatus.failed:
          throw BackendException(
            AppStrings.serverFailedToProcessVideo(job.error),
          );
        case BackendJobStatus.canceled:
          throw const BackendCanceledException();
        case BackendJobStatus.queued:
        case BackendJobStatus.downloading:
        case BackendJobStatus.processing:
        case BackendJobStatus.transcribing:
        case BackendJobStatus.unknown:
          break;
      }
      await Future<void>.delayed(pollInterval);
    }
  }

  /// Absolute URL for a job result's relative `downloadUrl`/`jsonDownloadUrl`.
  String absoluteUrl(String path) {
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '$baseUrl${trimmed.startsWith('/') ? '' : '/'}$trimmed';
  }

  // ── internals ──────────────────────────────────────────────
  static String _normalizeMediaUrl(String url) {
    final normalized = MediaPlatforms.normalizeUrl(url);
    if (normalized == null) {
      throw BackendException(AppStrings.unsupportedMediaLink);
    }
    return normalized;
  }

  static String _dioErrorMessage(DioException error) {
    final body = _map(error.response?.data);
    final apiError = _map(body?['error']);
    final message =
        apiError?['message']?.toString() ??
        (body?['error'] is String ? body!['error'].toString() : null);
    if (message != null && message.trim().isNotEmpty) return message.trim();
    if (error.message != null && error.message!.trim().isNotEmpty) {
      return error.message!.trim();
    }
    return AppStrings.loadVideoError;
  }

  static dynamic _unwrap(dynamic data) =>
      data is Map<String, dynamic> ? data : (data is Map ? data : null);

  static Map<String, dynamic>? _map(dynamic value) =>
      value is Map<String, dynamic>
      ? value
      : (value is Map ? Map<String, dynamic>.from(value) : null);

  static Map<String, dynamic>? _asMap(dynamic value) => _map(value);

  static String? _jobId(dynamic responseData) {
    final map = _map(_unwrap(responseData)?['data']);
    final id = map?['jobId'] ?? map?['job_id'];
    return id?.toString();
  }

  Never _throwJobError(dynamic responseData, String what) {
    final map = _map(_unwrap(responseData)?['error']);
    final message = map?['message']?.toString();
    throw BackendException(AppStrings.serverRejectedRequest(what, message));
  }
}

/// Some universal extractors serialize counters as strings. Accept both
/// numbers and numeric strings so a job never fails to parse because of it.
num? _asNum(dynamic value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim());
  return null;
}

enum BackendJobStatus {
  queued,
  downloading,
  processing,
  transcribing,
  completed,
  failed,
  canceled,
  unknown,
}

class BackendJob {
  const BackendJob({
    required this.id,
    required this.status,
    required this.type,
    required this.progress,
    required this.downloadedBytes,
    required this.totalBytes,
    required this.speedBytesPerSecond,
    required this.error,
    required this.transcript,
  });

  final String id;
  final BackendJobStatus status;
  final String type;
  final double progress; // 0–100
  final int downloadedBytes;
  final int totalBytes;
  final double speedBytesPerSecond;
  final String? error;
  final String? transcript;

  factory BackendJob.fromJson(Map<String, dynamic> json) {
    final progress = _asNum(json['progress'])?.toDouble() ?? 0;
    final downloaded = _asNum(json['downloaded'])?.toInt() ?? 0;
    final total = _asNum(json['total'])?.toInt() ?? 0;
    final speed = _asNum(json['speed'])?.toDouble() ?? 0;
    return BackendJob(
      id: (json['jobId'] ?? json['job_id'] ?? '').toString(),
      status: _statusFrom(json['status']),
      type: (json['type'] ?? '').toString(),
      progress: progress,
      downloadedBytes: downloaded,
      totalBytes: total,
      speedBytesPerSecond: speed,
      error: json['error']?.toString(),
      transcript: json['transcript']?.toString(),
    );
  }

  static BackendJobStatus _statusFrom(dynamic value) {
    switch (value?.toString().toLowerCase()) {
      case 'queued':
      case 'pending':
        return BackendJobStatus.queued;
      case 'downloading':
        return BackendJobStatus.downloading;
      case 'processing':
      case 'muxing':
        return BackendJobStatus.processing;
      case 'transcribing':
        return BackendJobStatus.transcribing;
      case 'completed':
      case 'done':
        return BackendJobStatus.completed;
      case 'failed':
      case 'error':
        return BackendJobStatus.failed;
      case 'canceled':
      case 'cancelled':
        return BackendJobStatus.canceled;
      default:
        return BackendJobStatus.unknown;
    }
  }
}

class BackendJobResult {
  const BackendJobResult({
    required this.jobId,
    required this.status,
    required this.filename,
    required this.sizeBytes,
    required this.downloadUrl,
    required this.transcript,
    required this.segments,
    required this.jsonFilename,
    required this.jsonDownloadUrl,
    required this.jsonSizeBytes,
    required this.error,
    required this.expiresAt,
  });

  final String jobId;
  final BackendJobStatus status;
  final String? filename;
  final int sizeBytes;
  final String? downloadUrl;
  final String? transcript;
  final dynamic segments;
  final String? jsonFilename;
  final String? jsonDownloadUrl;
  final int jsonSizeBytes;
  final String? error;
  final DateTime? expiresAt;

  bool get hasFailed =>
      status == BackendJobStatus.failed || (error != null && error!.isNotEmpty);

  factory BackendJobResult.fromJson(Map<String, dynamic> json) =>
      BackendJobResult(
        jobId: (json['jobId'] ?? json['job_id'] ?? '').toString(),
        status: BackendJob._statusFrom(json['status']),
        filename: json['filename']?.toString(),
        sizeBytes: _asNum(json['size'])?.toInt() ?? 0,
        downloadUrl: json['downloadUrl']?.toString(),
        transcript: json['transcript']?.toString(),
        segments: json['segments'],
        jsonFilename: json['jsonFilename']?.toString(),
        jsonDownloadUrl: json['jsonDownloadUrl']?.toString(),
        jsonSizeBytes: _asNum(json['jsonSize'])?.toInt() ?? 0,
        error: json['error']?.toString(),
        expiresAt: json['expiresAt'] == null
            ? null
            : DateTime.tryParse(json['expiresAt'].toString()),
      );
}

/// A resolved video from the backend (the same shape the app already uses).
class BackendVideoInfo {
  const BackendVideoInfo({
    required this.id,
    required this.title,
    required this.sourceUrl,
    required this.platform,
    required this.durationSeconds,
    required this.thumbnailUrl,
    required this.uploader,
    required this.channelName,
    required this.viewCount,
    required this.description,
    required this.formats,
  });

  final String id;
  final String title;
  final String sourceUrl;
  final String platform;
  final int durationSeconds;
  final String thumbnailUrl;
  final String uploader;
  final String channelName;
  final int viewCount;
  final String description;
  final List<BackendVideoFormat> formats;

  NicoVideoInfo toNicoVideoInfo() {
    final mappedQualities = formats.map((f) => f.toNicoQuality()).toList();
    // Audio-first platforms (and sources with no published video ladder) still
    // need one selectable backend profile so Audio and Transcript can run.
    if (mappedQualities.isEmpty) {
      mappedQualities.add(
        NicoQuality(
          id: 'best',
          label: AppStrings.bestQuality,
          isAvailable: true,
          isBackendResolved: true,
        ),
      );
    }
    return NicoVideoInfo(
      id: id,
      title: title,
      description: description,
      thumbnailUrl: thumbnailUrl,
      durationSeconds: durationSeconds,
      channelName: channelName.isNotEmpty ? channelName : uploader,
      channelId: '',
      registeredAt: null,
      viewCount: viewCount,
      commentCount: 0,
      likeCount: 0,
      tags: const [],
      qualities: mappedQualities,
      sourceUrl: sourceUrl,
      platform: platform,
      isLive: false,
    );
  }

  factory BackendVideoInfo.fromJson(
    Map<String, dynamic> json, {
    required String sourceUrl,
  }) {
    final rawFormats = json['videoFormats'] ?? json['video_formats'];
    final formats = <BackendVideoFormat>[];
    if (rawFormats is List) {
      for (final item in rawFormats) {
        final map = item is Map ? Map<String, dynamic>.from(item) : null;
        if (map == null) continue;
        final format = BackendVideoFormat.fromJson(map);
        if (format.height != null) formats.add(format);
      }
      formats.sort((a, b) => (b.height ?? 0).compareTo(a.height ?? 0));
    }

    final thumbnail = (json['thumbnail'] ?? '').toString();
    final viewCount =
        _asNum(json['viewCount'] ?? json['view_count'])?.toInt() ?? 0;
    final detected = MediaPlatforms.tryDetect(sourceUrl);
    final responsePlatform = (json['platform'] ?? '').toString().trim();
    final mappedResponse = MediaPlatforms.byId(responsePlatform);
    // Universal extractors may report `generic`/`universal`. Keep the more
    // useful source-host detection in that case, especially for audio-first
    // Bandcamp and Mixcloud links.
    final platform =
        detected != null &&
            (responsePlatform.isEmpty ||
                mappedResponse.id == MediaPlatforms.universalId)
        ? detected.id
        : responsePlatform.isEmpty
        ? MediaPlatforms.universalId
        : mappedResponse.id;
    final duration = json['duration'];
    return BackendVideoInfo(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? AppStrings.typeVideo).toString(),
      sourceUrl: sourceUrl,
      platform: platform,
      durationSeconds: duration is num
          ? duration.toInt()
          : int.tryParse((duration ?? '0').toString()) ?? 0,
      thumbnailUrl: thumbnail,
      uploader: (json['uploader'] ?? '').toString(),
      channelName: (json['channel'] ?? '').toString(),
      viewCount: viewCount,
      description: (json['description'] ?? '').toString(),
      formats: formats,
    );
  }
}

class BackendVideoFormat {
  const BackendVideoFormat({
    required this.formatId,
    required this.height,
    required this.width,
    required this.tbrKbps,
    required this.qualityLabel,
    required this.extension,
  });

  final String formatId;
  final int? height;
  final int? width;
  final int tbrKbps;
  final String qualityLabel;
  final String extension;

  NicoQuality toNicoQuality() {
    final h = height ?? 0;
    final label = h > 0 ? '${h}p' : qualityLabel;
    return NicoQuality(
      id: label,
      label: label,
      height: height,
      width: width,
      videoBitrate: (tbrKbps * 1000).round(),
      isAvailable: true,
      isBackendResolved: true,
    );
  }

  factory BackendVideoFormat.fromJson(Map<String, dynamic> json) {
    final resolution = (json['resolution'] ?? '').toString();
    final width = _asNum(json['width'])?.toInt();
    var height = _asNum(json['height'])?.toInt();
    if (height == null && resolution.contains('x')) {
      height = int.tryParse(resolution.split('x').last);
    }
    return BackendVideoFormat(
      formatId: (json['format_id'] ?? '').toString(),
      height: height,
      width: width,
      tbrKbps: (_asNum(json['tbr']) ?? 0).round(),
      qualityLabel: (json['qualityLabel'] ?? '').toString(),
      extension: (json['ext'] ?? 'mp4').toString(),
    );
  }
}

class BackendException implements Exception {
  const BackendException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackendCanceledException implements Exception {
  const BackendCanceledException();
  @override
  String toString() => AppStrings.downloadCanceled;
}
