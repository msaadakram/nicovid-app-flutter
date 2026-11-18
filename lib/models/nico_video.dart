import 'dart:convert';

/// Metadata + stream description of a Niconico video.
class NicoVideoInfo {
  const NicoVideoInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.durationSeconds,
    required this.channelName,
    required this.channelId,
    required this.registeredAt,
    required this.viewCount,
    required this.commentCount,
    required this.likeCount,
    required this.tags,
    required this.qualities,
    required this.sourceUrl,
    this.isLive = false,
    this.requiresLogin = false,
  });

  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final int durationSeconds;
  final String channelName;
  final String channelId;
  final DateTime? registeredAt;
  final int viewCount;
  final int commentCount;
  final int likeCount;
  final List<String> tags;
  final List<NicoQuality> qualities;
  final String sourceUrl;
  final bool isLive;
  final bool requiresLogin;

  NicoQuality? get bestQuality {
    for (final quality in qualities) {
      if (quality.isAvailable) return quality;
    }
    return qualities.isEmpty ? null : qualities.first;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'thumbnailUrl': thumbnailUrl,
        'durationSeconds': durationSeconds,
        'channelName': channelName,
        'channelId': channelId,
        'registeredAt': registeredAt?.toIso8601String(),
        'viewCount': viewCount,
        'commentCount': commentCount,
        'likeCount': likeCount,
        'tags': tags,
        'sourceUrl': sourceUrl,
        'isLive': isLive,
        'requiresLogin': requiresLogin,
        'qualities': qualities.map((q) => q.toJson()).toList(),
      };

  factory NicoVideoInfo.fromJson(Map<String, dynamic> json) => NicoVideoInfo(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
        channelName: json['channelName'] as String? ?? '',
        channelId: json['channelId'] as String? ?? '',
        registeredAt: json['registeredAt'] == null
            ? null
            : DateTime.tryParse(json['registeredAt'] as String),
        viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
        commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
        likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
        tags: (json['tags'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        qualities: (json['qualities'] as List<dynamic>? ?? const [])
            .map((e) => NicoQuality.fromJson(e as Map<String, dynamic>))
            .toList(),
        sourceUrl: json['sourceUrl'] as String? ?? '',
        isLive: json['isLive'] as bool? ?? false,
        requiresLogin: json['requiresLogin'] as bool? ?? false,
      );

  factory NicoVideoInfo.fromRawJson(String raw) =>
      NicoVideoInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

/// One selectable rendition (quality) of a Niconico video.
class NicoQuality {
  const NicoQuality({
    required this.id,
    required this.label,
    this.height,
    this.width,
    this.videoBitrate,
    this.audioBitrate,
    this.isAvailable = true,
    this.videoUrl,
    this.audioUrl,
    this.isBackendResolved = false,
  });

  final String id;
  final String label;
  final int? height;
  final int? width;
  final int? videoBitrate;
  final int? audioBitrate;
  final bool isAvailable;
  final String? videoUrl;
  final String? audioUrl;

  /// True when the rendition is served by the backend job queue instead of
  /// the device streaming Niconico directly (no direct stream URLs exist).
  final bool isBackendResolved;

  /// Badge shown on the preview card, e.g. `FHD`, `HD`, `SD`.
  String get badge {
    final h = height ?? 0;
    if (h >= 1080) return 'FHD';
    if (h >= 720) return 'HD';
    if (h >= 480) return 'SD';
    return label;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'height': height,
        'width': width,
        'videoBitrate': videoBitrate,
        'audioBitrate': audioBitrate,
        'isAvailable': isAvailable,
        'videoUrl': videoUrl,
        'audioUrl': audioUrl,
        'isBackendResolved': isBackendResolved,
      };

  factory NicoQuality.fromJson(Map<String, dynamic> json) => NicoQuality(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
        height: (json['height'] as num?)?.toInt(),
        width: (json['width'] as num?)?.toInt(),
        videoBitrate: (json['videoBitrate'] as num?)?.toInt(),
        audioBitrate: (json['audioBitrate'] as num?)?.toInt(),
        isAvailable: json['isAvailable'] as bool? ?? true,
        videoUrl: json['videoUrl'] as String?,
        audioUrl: json['audioUrl'] as String?,
        isBackendResolved: json['isBackendResolved'] as bool? ?? false,
      );
}
