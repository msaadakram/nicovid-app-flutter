enum MediaType { video, audio, image, subtitle }

/// A file produced by a download, shown in the Downloads tab.
class DownloadItem {
  const DownloadItem({
    required this.id,
    required this.title,
    required this.filePath,
    required this.type,
    required this.sizeBytes,
    required this.createdAt,
    this.durationSeconds,
    this.thumbnailPath,
    this.sourceUrl,
    this.videoId,
    this.qualityLabel,
  });

  final String id;
  final String title;
  final String filePath;
  final MediaType type;
  final int sizeBytes;
  final DateTime createdAt;
  final int? durationSeconds;
  final String? thumbnailPath;
  final String? sourceUrl;
  final String? videoId;
  final String? qualityLabel;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'type': type.name,
        'sizeBytes': sizeBytes,
        'createdAt': createdAt.toIso8601String(),
        'durationSeconds': durationSeconds,
        'thumbnailPath': thumbnailPath,
        'sourceUrl': sourceUrl,
        'videoId': videoId,
        'qualityLabel': qualityLabel,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> json) => DownloadItem(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        filePath: json['filePath'] as String? ?? '',
        type: MediaType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => MediaType.video,
        ),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
        thumbnailPath: json['thumbnailPath'] as String?,
        sourceUrl: json['sourceUrl'] as String?,
        videoId: json['videoId'] as String?,
        qualityLabel: json['qualityLabel'] as String?,
      );
}

/// Progress of a running download.
class DownloadProgress {
  const DownloadProgress({
    required this.id,
    required this.title,
    required this.receivedBytes,
    required this.totalBytes,
    this.status = DownloadStatus.queued,
    this.speedBytesPerSecond = 0,
    this.errorMessage,
    this.videoId,
    this.thumbnailUrl,
    this.serverProgress = 0,
    this.serverReceivedBytes = 0,
    this.serverTotalBytes = 0,
    this.isAudio = false,
    this.fileName,
    this.transcriptState = TranscriptState.none,
    this.transcriptProgress = 0,
    this.transcriptError,
    this.transcriptItemId,
  });

  final String id;
  final String title;
  final int receivedBytes;
  final int totalBytes;
  final DownloadStatus status;
  final double speedBytesPerSecond;
  final String? errorMessage;
  final String? videoId;
  final String? thumbnailUrl;

  /// 0–100 progress reported by the backend while it downloads/muxes the file.
  /// This is a percentage, not a byte count.
  final double serverProgress;

  /// Bytes the backend has pulled so far (0 when the server doesn't report it).
  final int serverReceivedBytes;

  /// Total bytes the backend expects (0 when the server doesn't report it).
  final int serverTotalBytes;

  /// True when the job saves audio only.
  final bool isAudio;

  /// File name of the saved media once the output path is known.
  final String? fileName;

  /// Background transcript generation for this download.
  final TranscriptState transcriptState;
  final double transcriptProgress;
  final String? transcriptError;
  final String? transcriptItemId;

  bool get isServerProcessing => status == DownloadStatus.processing;

  /// Fraction of the whole job, taking the server-side percentage into account.
  double get progress {
    if (isServerProcessing && serverProgress > 0) {
      // Keep 100% for the moment the file actually lands on the device.
      return (serverProgress.clamp(0, 99) / 100).clamp(0.0, 1.0);
    }
    if (totalBytes <= 0) return 0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int get percent => (progress * 100).round();

  /// Bytes still to transfer. Uses the backend's byte counters while the
  /// server is processing, otherwise the local transfer counters.
  int get remainingBytes {
    if (isServerProcessing && serverTotalBytes > 0) {
      return (serverTotalBytes - serverReceivedBytes).clamp(0, serverTotalBytes);
    }
    if (totalBytes <= 0) return 0;
    return (totalBytes - receivedBytes).clamp(0, totalBytes);
  }

  /// Bytes downloaded so far, from whichever phase is active.
  int get downloadedBytes {
    if (isServerProcessing) return serverReceivedBytes;
    return receivedBytes;
  }

  /// Total bytes for the current phase, or 0 when unknown.
  int get knownTotalBytes {
    if (isServerProcessing) return serverTotalBytes;
    return totalBytes;
  }

  DownloadProgress copyWith({
    int? receivedBytes,
    int? totalBytes,
    DownloadStatus? status,
    double? speedBytesPerSecond,
    String? errorMessage,
    double? serverProgress,
    int? serverReceivedBytes,
    int? serverTotalBytes,
    bool? isAudio,
    String? fileName,
    TranscriptState? transcriptState,
    double? transcriptProgress,
    String? transcriptError,
    String? transcriptItemId,
  }) =>
      DownloadProgress(
        id: id,
        title: title,
        receivedBytes: receivedBytes ?? this.receivedBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        status: status ?? this.status,
        speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
        errorMessage: errorMessage ?? this.errorMessage,
        videoId: videoId,
        thumbnailUrl: thumbnailUrl,
        serverProgress: serverProgress ?? this.serverProgress,
        serverReceivedBytes: serverReceivedBytes ?? this.serverReceivedBytes,
        serverTotalBytes: serverTotalBytes ?? this.serverTotalBytes,
        isAudio: isAudio ?? this.isAudio,
        fileName: fileName ?? this.fileName,
        transcriptState: transcriptState ?? this.transcriptState,
        transcriptProgress: transcriptProgress ?? this.transcriptProgress,
        transcriptError: transcriptError ?? this.transcriptError,
        transcriptItemId: transcriptItemId ?? this.transcriptItemId,
      );
}

/// State of the background transcript job attached to a download.
enum TranscriptState { none, queued, generating, ready, failed }

enum DownloadStatus {
  queued,
  downloading,
  processing,
  paused,
  completed,
  failed,
  canceled,
}
