import 'dart:async';

import 'package:dio/dio.dart';

import '../models/nico_video.dart';

/// Client for the NicoVid backend (https://api.downforge.me).
///
/// The backend wraps yt-dlp + ffmpeg behind a job queue:
/// - metadata + renditions via `POST /api/niconico/info`
/// - server-side download via `POST /api/niconico/download` (and `/audio`)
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

  /// Fetch title/duration/thumbnail/formats for a niconico watch URL.
  Future<BackendVideoInfo> fetchInfo(String url) async {
    final response = await _dio.post<dynamic>(
      '$baseUrl/api/niconico/info',
      data: <String, dynamic>{'url': url},
      options: Options(headers: _headers),
    );
    final json = _unwrap(response.data);
    final data = _map(_asMap(json?['data']));
    if (data == null) {
      throw BackendException(
        'The server returned video details we could not read. '
        "HTTP ${response.statusCode}.",
      );
    }
    return BackendVideoInfo.fromJson(data, sourceUrl: url);
  }

  Future<String> startVideoDownload(
    String url, {
    String? quality,
    String? formatId,
    String container = 'mp4',
  }) async {
    final response = await _dio.post<dynamic>(
      '$baseUrl/api/niconico/download',
      data: <String, dynamic>{
        'url': url,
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
      _throwJobError(response.data, 'video download');
    }
    return jobId;
  }

  Future<String> startAudioDownload(
    String url, {
    String format = 'mp3',
    int quality = 320,
  }) async {
    final response = await _dio.post<dynamic>(
      '$baseUrl/api/niconico/audio',
      data: <String, dynamic>{
        'url': url,
        'format': format,
        'quality': quality,
      },
      options: Options(headers: _headers),
    );
    final jobId = _jobId(response.data);
    if (jobId == null) _throwJobError(response.data, 'audio download');
    return jobId;
  }

  Future<String> startTranscription(
    String url, {
    String format = 'txt',
    String language = 'ja',
  }) async {
    final response = await _dio.post<dynamic>(
      '$baseUrl/api/transcribe',
      data: <String, dynamic>{
        'url': url,
        'format': format,
        'language': language,
      },
      options: Options(headers: _headers),
    );
    final jobId = _jobId(response.data);
    if (jobId == null) _throwJobError(response.data, 'transcription');
    return jobId;
  }

  Future<BackendJob> getJob(String jobId) async {
    final response = await _dio.get<dynamic>(
      '$baseUrl/api/job/$jobId',
      options: Options(headers: const <String, String>{
        'Accept': 'application/json',
      }),
    );
    final data = _map(_asMap(_unwrap(response.data)?['data']));
    if (data == null) {
      throw BackendException('Could not poll the job. HTTP ${response.statusCode}.');
    }
    return BackendJob.fromJson(data);
  }

  Future<BackendJobResult> getJobResult(String jobId) async {
    final response = await _dio.get<dynamic>(
      '$baseUrl/api/job/$jobId/result',
      options: Options(headers: const <String, String>{
        'Accept': 'application/json',
      }),
    );
    final data = _map(_asMap(_unwrap(response.data)?['data']));
    if (data == null) {
      throw BackendException('Could not read the job result. HTTP ${response.statusCode}.');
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
        throw const BackendException('The server job timed out after 30 minutes.');
      }
      final job = await getJob(jobId);
      onProgress?.call(job);
      switch (job.status) {
        case BackendJobStatus.completed:
          final result = await getJobResult(jobId);
          if (result.hasFailed) {
            throw BackendException(result.error ?? 'The server reported a failure.');
          }
          return result;
        case BackendJobStatus.failed:
          throw BackendException(
            job.error?.isNotEmpty == true
                ? 'The server failed to process the video: ${job.error}'
                : 'The server failed to process the video.',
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
  static dynamic _unwrap(dynamic data) =>
      data is Map<String, dynamic> ? data : (data is Map ? data : null);

  static Map<String, dynamic>? _map(dynamic value) =>
      value is Map<String, dynamic> ? value : (value is Map ? Map<String, dynamic>.from(value) : null);

  static Map<String, dynamic>? _asMap(dynamic value) => _map(value);

  static String? _jobId(dynamic responseData) {
    final map = _map(_unwrap(responseData)?['data']);
    final id = map?['jobId'] ?? map?['job_id'];
    return id?.toString();
  }

  Never _throwJobError(dynamic responseData, String what) {
    final map = _map(_unwrap(responseData)?['error']);
    final message = map?['message']?.toString();
    throw BackendException(
      message ?? 'The server rejected the $what request.',
    );
  }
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
    final progress = (json['progress'] as num?)?.toDouble() ?? 0;
    final downloaded = (json['downloaded'] as num?)?.toInt() ?? 0;
    final total = (json['total'] as num?)?.toInt() ?? 0;
    final speed = (json['speed'] as num?)?.toDouble() ?? 0;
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
        sizeBytes: (json['size'] as num?)?.toInt() ?? 0,
        downloadUrl: json['downloadUrl']?.toString(),
        transcript: json['transcript']?.toString(),
        segments: json['segments'],
        jsonFilename: json['jsonFilename']?.toString(),
        jsonDownloadUrl: json['jsonDownloadUrl']?.toString(),
        jsonSizeBytes: (json['jsonSize'] as num?)?.toInt() ?? 0,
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
  final int durationSeconds;
  final String thumbnailUrl;
  final String uploader;
  final String channelName;
  final int viewCount;
  final String description;
  final List<BackendVideoFormat> formats;

  NicoVideoInfo toNicoVideoInfo() => NicoVideoInfo(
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
        qualities: formats.map((f) => f.toNicoQuality()).toList(),
        sourceUrl: sourceUrl,
        isLive: false,
      );

  factory BackendVideoInfo.fromJson(
    Map<String, dynamic> json, {
    required String sourceUrl,
  }) {
    final rawFormats = json['videoFormats'];
    final formats = <BackendVideoFormat>[];
    if (rawFormats is List) {
      for (final item in rawFormats) {
        final map = item is Map
            ? Map<String, dynamic>.from(item)
            : null;
        if (map == null) continue;
        final format = BackendVideoFormat.fromJson(map);
        if (format.height != null) formats.add(format);
      }
      formats.sort((a, b) => (b.height ?? 0).compareTo(a.height ?? 0));
    }

    final thumbnail = (json['thumbnail'] ?? '').toString();
    final viewCount = (json['viewCount'] as num?)?.toInt() ?? 0;
    return BackendVideoInfo(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Video').toString(),
      sourceUrl: sourceUrl,
      durationSeconds: (json['duration'] is int)
          ? json['duration'] as int
          : int.tryParse((json['duration'] ?? '0').toString()) ?? 0,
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
    final width = (json['width'] as num?)?.toInt();
    var height = (json['height'] as num?)?.toInt();
    if (height == null && resolution.contains('x')) {
      height = int.tryParse(resolution.split('x').last);
    }
    return BackendVideoFormat(
      formatId: (json['format_id'] ?? '').toString(),
      height: height,
      width: width,
      tbrKbps: ((json['tbr'] as num?) ?? 0).round(),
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
  String toString() => 'The download was canceled.';
}
