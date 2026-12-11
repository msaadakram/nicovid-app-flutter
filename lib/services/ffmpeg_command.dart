/// Pure FFmpeg argument builders for the download engine.
///
/// Keeping command construction here makes the complete media pipeline
/// unit-testable without loading native FFmpeg libraries.
class AudioOutputFormat {
  const AudioOutputFormat({
    required this.id,
    required this.extension,
    required this.encoderArgs,
    this.usesBitrate = true,
  });

  final String id;
  final String extension;

  /// Encoder arguments appended after `-vn`.
  final List<String> Function(int kbps) encoderArgs;

  /// WAV/FLAC are lossless and ignore the kbps selector.
  final bool usesBitrate;

  static final List<AudioOutputFormat> supported = <AudioOutputFormat>[
    AudioOutputFormat(
      id: 'mp3',
      extension: '.mp3',
      encoderArgs: (kbps) => const <String>['-c:a', 'libmp3lame', '-b:a'],
    ),
    AudioOutputFormat(
      id: 'm4a',
      extension: '.m4a',
      encoderArgs: (kbps) => const <String>['-c:a', 'aac', '-b:a'],
    ),
    AudioOutputFormat(
      id: 'aac',
      extension: '.aac',
      encoderArgs: (kbps) => const <String>['-c:a', 'aac', '-b:a'],
    ),
    AudioOutputFormat(
      id: 'wav',
      extension: '.wav',
      encoderArgs: (kbps) => const <String>['-c:a', 'pcm_s16le'],
      usesBitrate: false,
    ),
    AudioOutputFormat(
      id: 'flac',
      extension: '.flac',
      encoderArgs: (kbps) => const <String>['-c:a', 'flac'],
      usesBitrate: false,
    ),
    AudioOutputFormat(
      id: 'opus',
      extension: '.opus',
      encoderArgs: (kbps) => const <String>['-c:a', 'libopus', '-b:a'],
    ),
  ];

  static AudioOutputFormat byId(String? id) {
    final normalized = (id ?? '').trim().toLowerCase();
    for (final format in supported) {
      if (format.id == normalized) return format;
    }
    return supported.first;
  }

  /// Adds `-b:a <kbps>k` when the codec uses a bitrate selector.
  List<String> audioCodecArgs(int kbps) {
    final args = <String>[...encoderArgs(kbps)];
    if (usesBitrate) args.add('${kbps.clamp(64, 320)}k');
    return args;
  }
}

class FfmpegCommand {
  const FfmpegCommand._();

  static const String nicovideoHeaders =
      'Referer: https://www.nicovideo.jp/\r\n'
      'User-Agent: Mozilla/5.0\r\n';

  /// Converts a local file to the user's selected audio format.
  static List<String> extractAudio({
    required String inputPath,
    required String outputPath,
    required String format,
    int kbps = 192,
  }) {
    final audioFormat = AudioOutputFormat.byId(format);
    return <String>[
      '-i',
      inputPath,
      '-vn',
      ...audioFormat.audioCodecArgs(kbps),
      '-y',
      outputPath,
    ];
  }

  /// Encodes a remote audio stream directly to the selected format.
  static List<String> encodeAudioStream({
    required String url,
    required String outputPath,
    required String format,
    int kbps = 192,
    String headers = nicovideoHeaders,
  }) {
    final audioFormat = AudioOutputFormat.byId(format);
    return <String>[
      '-headers',
      headers,
      '-i',
      url,
      '-vn',
      ...audioFormat.audioCodecArgs(kbps),
      '-y',
      outputPath,
    ];
  }

  /// Muxes a video rendition with its matching audio rendition, if provided.
  /// Writes to a `.part` path so a canceled job cannot corrupt a final file.
  static List<String> muxVideo({
    required String videoUrl,
    required String outputPath,
    String? audioUrl,
    String headers = nicovideoHeaders,
    bool transcode = false,
  }) {
    final args = <String>['-headers', headers, '-i', videoUrl];
    if (audioUrl != null && audioUrl.isNotEmpty && audioUrl != videoUrl) {
      args.addAll(<String>['-headers', headers, '-i', audioUrl]);
      args.addAll(<String>['-map', '0:v:0', '-map', '1:a:0']);
    }
    if (transcode) {
      // Fallback for container/codec pairs `-c copy` cannot mux into MP4
      // (e.g. WebM video + Opus audio): re-encode to H.264/AAC.
      args.addAll(const <String>[
        '-c:v',
        'libx264',
        '-preset',
        'veryfast',
        '-crf',
        '18',
        '-c:a',
        'aac',
        '-b:a',
        '192k',
      ]);
    } else {
      args.addAll(<String>['-c', 'copy']);
    }
    final finalOutputPath = outputPath.toLowerCase().replaceFirst(
      RegExp(r'\.part$'),
      '',
    );
    if (finalOutputPath.endsWith('.mp4')) {
      args.addAll(const <String>['-movflags', '+faststart']);
    }
    args.addAll(<String>['-y', outputPath]);
    return args;
  }

  /// Replaces the extension of [path] with the selected audio extension.
  static String audioPathFor(String path, String format) {
    final dot = path.lastIndexOf('.');
    final slash = path.lastIndexOf('/');
    final base = dot > slash ? path.substring(0, dot) : path;
    return '$base${AudioOutputFormat.byId(format).extension}';
  }
}
