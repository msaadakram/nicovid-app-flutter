/// A media source supported by the NicoVid website and extraction backend.
///
/// Keep this catalog in sync with `nico-frontend/src/data/platformTools.ts`.
/// YouTube is intentionally absent: the website explicitly excludes it.
class MediaPlatform {
  const MediaPlatform({
    required this.id,
    required this.name,
    required this.domains,
    required this.brandColor,
    this.assetName,
    this.usesDedicatedApi = false,
    this.audioOnly = false,
  });

  final String id;
  final String name;
  final List<String> domains;

  /// ARGB color value used to tint monochrome brand SVGs.
  final int brandColor;

  /// Defaults to `$id.svg`; a few official brand marks are bundled as PNGs.
  final String? assetName;

  /// Dedicated endpoints exist for these sources. All other sources use the
  /// website's universal `/api/info`, `/api/download`, and `/api/audio` routes.
  final bool usesDedicatedApi;

  /// Audio-first sources should open the audio download options by default.
  final bool audioOnly;

  String get logoAsset => 'assets/platforms/${assetName ?? '$id.svg'}';

  bool matchesHost(String host) {
    final normalized = host.toLowerCase().trim();
    for (final domain in domains) {
      if (normalized == domain || normalized.endsWith('.$domain')) return true;
    }
    return false;
  }
}

class MediaPlatforms {
  const MediaPlatforms._();

  static const String universalId = 'universal';
  static const String niconicoId = 'niconico';

  static const MediaPlatform universal = MediaPlatform(
    id: universalId,
    name: 'Universal',
    domains: <String>[],
    brandColor: 0xFF182B27,
  );

  /// The 32 named services exposed by the website, in display priority order.
  static const List<MediaPlatform> supported = <MediaPlatform>[
    MediaPlatform(
      id: niconicoId,
      name: 'NicoNico',
      domains: <String>['nicovideo.jp', 'nico.ms'],
      brandColor: 0xFF252525,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'tiktok',
      name: 'TikTok',
      domains: <String>['tiktok.com'],
      brandColor: 0xFF111111,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'instagram',
      name: 'Instagram',
      domains: <String>['instagram.com'],
      brandColor: 0xFFE4405F,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'facebook',
      name: 'Facebook',
      domains: <String>['facebook.com', 'fb.watch'],
      brandColor: 0xFF1877F2,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'twitter',
      name: 'X / Twitter',
      domains: <String>['x.com', 'twitter.com'],
      brandColor: 0xFF111111,
      assetName: 'x.svg',
    ),
    MediaPlatform(
      id: 'bilibili',
      name: 'Bilibili',
      domains: <String>['bilibili.com', 'b23.tv'],
      brandColor: 0xFF00A1D6,
    ),
    MediaPlatform(
      id: 'twitch',
      name: 'Twitch',
      domains: <String>['twitch.tv'],
      brandColor: 0xFF9146FF,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'kick',
      name: 'Kick',
      domains: <String>['kick.com'],
      brandColor: 0xFF53FC18,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'soundcloud',
      name: 'SoundCloud',
      domains: <String>['soundcloud.com'],
      brandColor: 0xFFFF5500,
      usesDedicatedApi: true,
      audioOnly: true,
    ),
    MediaPlatform(
      id: 'vimeo',
      name: 'Vimeo',
      domains: <String>['vimeo.com'],
      brandColor: 0xFF1AB7EA,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'reddit',
      name: 'Reddit',
      domains: <String>['reddit.com', 'redd.it'],
      brandColor: 0xFFFF4500,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'dailymotion',
      name: 'Dailymotion',
      domains: <String>['dailymotion.com', 'dai.ly'],
      brandColor: 0xFF0064DC,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'snapchat',
      name: 'Snapchat',
      domains: <String>['snapchat.com'],
      brandColor: 0xFFB8A900,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'linkedin',
      name: 'LinkedIn',
      domains: <String>['linkedin.com'],
      brandColor: 0xFF0A66C2,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'pinterest',
      name: 'Pinterest',
      domains: <String>['pinterest.com', 'pin.it'],
      brandColor: 0xFFE60023,
      usesDedicatedApi: true,
    ),
    MediaPlatform(
      id: 'twitcasting',
      name: 'TwitCasting',
      domains: <String>['twitcasting.tv'],
      brandColor: 0xFF3381FF,
      assetName: 'twitcasting.png',
    ),
    MediaPlatform(
      id: 'threads',
      name: 'Threads',
      domains: <String>['threads.net', 'threads.com'],
      brandColor: 0xFF111111,
    ),
    MediaPlatform(
      id: 'bluesky',
      name: 'Bluesky',
      domains: <String>['bsky.app'],
      brandColor: 0xFF1185FE,
    ),
    MediaPlatform(
      id: 'rumble',
      name: 'Rumble',
      domains: <String>['rumble.com'],
      brandColor: 0xFF85C742,
    ),
    MediaPlatform(
      id: 'vk',
      name: 'VK Video',
      domains: <String>['vk.com', 'vkvideo.ru'],
      brandColor: 0xFF0077FF,
    ),
    MediaPlatform(
      id: 'okru',
      name: 'OK.ru',
      domains: <String>['ok.ru'],
      brandColor: 0xFFF27A00,
      assetName: 'odnoklassniki.svg',
    ),
    MediaPlatform(
      id: 'tumblr',
      name: 'Tumblr',
      domains: <String>['tumblr.com'],
      brandColor: 0xFF36465D,
    ),
    MediaPlatform(
      id: 'streamable',
      name: 'Streamable',
      domains: <String>['streamable.com'],
      brandColor: 0xFF1487F3,
      assetName: 'streamable.png',
    ),
    MediaPlatform(
      id: 'loom',
      name: 'Loom',
      domains: <String>['loom.com'],
      brandColor: 0xFF625DF5,
    ),
    MediaPlatform(
      id: 'bandcamp',
      name: 'Bandcamp',
      domains: <String>['bandcamp.com'],
      brandColor: 0xFF1DA0C3,
      audioOnly: true,
    ),
    MediaPlatform(
      id: 'mixcloud',
      name: 'Mixcloud',
      domains: <String>['mixcloud.com'],
      brandColor: 0xFF5000FF,
      audioOnly: true,
    ),
    MediaPlatform(
      id: 'ted',
      name: 'TED Talks',
      domains: <String>['ted.com'],
      brandColor: 0xFFE62B1E,
    ),
    MediaPlatform(
      id: 'imgur',
      name: 'Imgur',
      domains: <String>['imgur.com'],
      brandColor: 0xFF1BB76E,
    ),
    MediaPlatform(
      id: '9gag',
      name: '9GAG',
      domains: <String>['9gag.com'],
      brandColor: 0xFF111111,
    ),
    MediaPlatform(
      id: 'odysee',
      name: 'Odysee',
      domains: <String>['odysee.com'],
      brandColor: 0xFFEF1970,
    ),
    MediaPlatform(
      id: 'coub',
      name: 'Coub',
      domains: <String>['coub.com'],
      brandColor: 0xFF0332FF,
      assetName: 'coub.png',
    ),
    MediaPlatform(
      id: 'medal',
      name: 'Medal.tv',
      domains: <String>['medal.tv'],
      brandColor: 0xFF111111,
    ),
  ];

  static MediaPlatform byId(String? id) {
    final normalized = _normalizeId(id);
    for (final platform in supported) {
      if (platform.id == normalized) return platform;
    }
    return universal;
  }

  /// Returns a named platform only when its host is in the public catalog.
  static MediaPlatform? tryDetect(String input) {
    final trimmed = input.trim();
    if (_bareNicoId.hasMatch(trimmed)) return byId(niconicoId);
    final uri = _httpUri(trimmed);
    if (uri == null) return null;
    for (final platform in supported) {
      if (platform.matchesHost(uri.host)) return platform;
    }
    return null;
  }

  /// Detects a named platform, or Universal for another valid public URL.
  static MediaPlatform detect(String input) => tryDetect(input) ?? universal;

  /// Canonicalizes mobile/pasted input for the same backend used by the site.
  /// Returns null for malformed input and YouTube URLs.
  static String? normalizeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final bareId = _bareNicoId.firstMatch(trimmed);
    if (bareId != null) {
      final id = trimmed.toLowerCase();
      return 'https://www.nicovideo.jp/watch/$id';
    }

    final customNico = Uri.tryParse(trimmed);
    if (customNico?.scheme.toLowerCase() == 'nicovideo') {
      final segments = <String>[
        ...customNico!.pathSegments,
        ...customNico.host.split('.').where((part) => part.isNotEmpty),
      ];
      final id = segments.lastWhere(
        (part) => _bareNicoId.hasMatch(part),
        orElse: () => '',
      );
      if (id.isEmpty) return null;
      return 'https://www.nicovideo.jp/watch/${id.toLowerCase()}';
    }

    final uri = _httpUri(trimmed);
    if (uri == null || isYouTubeHost(uri.host)) return null;
    return uri.toString();
  }

  static bool isSupportedInput(String input) => normalizeUrl(input) != null;

  /// Limits Android deep-link registration to known services rather than
  /// claiming every HTTP link on the device. Universal links still work when
  /// pasted directly into the app.
  static bool isKnownDeepLink(String input) {
    final trimmed = input.trim();
    if (trimmed.toLowerCase().startsWith('nicovideo:')) {
      return normalizeUrl(trimmed) != null;
    }
    final platform = tryDetect(trimmed);
    if (platform == null) return false;
    if (platform.id != niconicoId) return true;
    final uri = _httpUri(trimmed);
    if (uri == null) return false;
    if (uri.host.toLowerCase() == 'nico.ms') return uri.pathSegments.isNotEmpty;
    return uri.path.contains('/watch/') || uri.path.contains('/shorts/');
  }

  static bool isYouTubeHost(String host) {
    final normalized = host.toLowerCase();
    return normalized == 'youtube.com' ||
        normalized.endsWith('.youtube.com') ||
        normalized == 'youtu.be' ||
        normalized.endsWith('.youtu.be') ||
        normalized == 'youtube-nocookie.com' ||
        normalized.endsWith('.youtube-nocookie.com');
  }

  static String endpointFor(String platformId, String action) {
    final platform = byId(platformId);
    if (platform.id == universalId || !platform.usesDedicatedApi) {
      return '/api/$action';
    }
    return '/api/${platform.id}/$action';
  }

  static bool isAudioOnly(String? platformId) => byId(platformId).audioOnly;

  static String displayName(String? platformId) {
    final platform = byId(platformId);
    return platform.id == universalId ? 'Universal' : platform.name;
  }

  static String _normalizeId(String? id) {
    final value = (id ?? '').trim().toLowerCase();
    return switch (value) {
      'nico' || 'nicovideo' || 'niconico' => niconicoId,
      'x' || 'twitter' => 'twitter',
      'ok' || 'ok.ru' || 'odnoklassniki' => 'okru',
      'medal.tv' => 'medal',
      'twitcast' => 'twitcasting',
      _ => value,
    };
  }

  static Uri? _httpUri(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final withScheme =
        RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)
        ? trimmed
        : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        !uri.host.contains('.') ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  static final RegExp _bareNicoId = RegExp(
    r'^(?:(?:sm|so|nm|na|nn|ss|lv))?\d+$',
    caseSensitive: false,
  );
}
