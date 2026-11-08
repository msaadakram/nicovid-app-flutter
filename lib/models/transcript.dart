/// Where the content of a transcript file came from.
enum TranscriptSource {
  /// Official community subtitles (CC) published on niconico.
  subtitles,

  /// Timestamped comments (danmaku) exported as a readable transcript.
  comments,

  /// Video metadata written to a text file because no timed text exists.
  metadata,
}

/// A single timed line of a transcript.
class TranscriptCue {
  const TranscriptCue({
    required this.start,
    required this.text,
    this.end,
  });

  final Duration start;
  final Duration? end;
  final String text;

  /// True when the cue carries a usable text payload.
  bool get isNotEmpty => text.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'start': start.inMilliseconds,
        'end': end?.inMilliseconds,
        'text': text,
      };

  factory TranscriptCue.fromJson(Map<String, dynamic> json) => TranscriptCue(
        start: Duration(milliseconds: (json['start'] as num?)?.toInt() ?? 0),
        end: json['end'] == null
            ? null
            : Duration(milliseconds: (json['end'] as num?)?.toInt() ?? 0),
        text: json['text']?.toString() ?? '',
      );
}

/// A subtitle (CC) track published for a niconico video.
class NicoSubtitleTrack {
  const NicoSubtitleTrack({
    required this.url,
    this.language = '',
    this.label = '',
    this.format = 'vtt',
    this.inlineContent,
  });

  /// Remote url of the subtitle file. Empty when [inlineContent] is used.
  final String url;

  /// Language tag such as `ja` or `en`.
  final String language;

  /// Human readable label shown in the UI.
  final String label;

  /// Subtitle format, one of `vtt`, `ttml`, `srt` or `xml`.
  final String format;

  /// Subtitle payload that was already downloaded.
  final String? inlineContent;

  bool get isUsable => inlineContent != null || url.isNotEmpty;
}

/// The finished transcript that can be written to disk.
class TranscriptResult {
  const TranscriptResult({
    required this.source,
    required this.cues,
    required this.extension,
    required this.title,
    this.rawContent = '',
    this.language = '',
  });

  final TranscriptSource source;
  final List<TranscriptCue> cues;

  /// File extension without the dot, e.g. `vtt`, `srt`, `txt`.
  final String extension;

  /// Short description of the track, shown to the user.
  final String title;

  /// Original payload, used when writing subtitle files verbatim.
  final String rawContent;

  final String language;

  bool get hasContent =>
      rawContent.trim().isNotEmpty || cues.any((cue) => cue.isNotEmpty);
}
