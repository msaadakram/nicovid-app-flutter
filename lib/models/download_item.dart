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

  double get progress {
    if (totalBytes <= 0) return 0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int get percent => (progress * 100).round();

  DownloadProgress copyWith({
    int? receivedBytes,
    int? totalBytes,
    DownloadStatus? status,
    double? speedBytesPerSecond,
    String? errorMessage,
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
      );
}

enum DownloadStatus {
  queued,
  downloading,
  processing,
  paused,
  completed,
  failed,
  canceled,
}
