import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/app_strings.dart';
import '../models/nico_video.dart';
import '../models/transcript.dart';
import 'niconico_service.dart';

/// Builds transcript files for niconico videos.
///
/// The service prefers the official community subtitles (CC). When a video has
/// no captions it falls back to the timed comment thread and finally to a
/// metadata transcript, so the download always produces a readable file.
class TranscriptService {
  TranscriptService({NiconicoService? service, Dio? dio})
    : _service = service ?? NiconicoService(),
      _dio = dio ?? Dio();

  final NiconicoService _service;
  final Dio _dio;

  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36';

  /// Builds a transcript for [video].
  Future<TranscriptResult> buildTranscript(NicoVideoInfo video) async {
    final tracks = await _service.fetchSubtitleTracks(video.id);
    for (final track in tracks) {
      final content = await _loadTrack(track);
      if (content == null || content.trim().isEmpty) continue;

      final cues = parseSubtitleCues(content);
      if (cues.isNotEmpty) {
        return TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: cues,
          extension: 'srt',
          title: track.label.isEmpty ? AppStrings.subtitlesLabel : track.label,
          rawContent: content,
          language: track.language,
        );
      }

      return TranscriptResult(
        source: TranscriptSource.subtitles,
        cues: const <TranscriptCue>[],
        extension: track.format == 'srt' ? 'srt' : track.format,
        title: track.label.isEmpty ? AppStrings.subtitlesLabel : track.label,
        rawContent: content,
        language: track.language,
      );
    }

    final comments = await _service.fetchCommentCues(video.id);
    if (comments.isNotEmpty) {
      return TranscriptResult(
        source: TranscriptSource.comments,
        cues: comments,
        extension: 'txt',
        title: AppStrings.commentTranscriptLabel,
      );
    }

    return TranscriptResult(
      source: TranscriptSource.metadata,
      cues: const <TranscriptCue>[],
      extension: 'txt',
      title: AppStrings.videoInformationLabel,
      rawContent: buildMetadataTranscript(video),
    );
  }

  Future<String?> _loadTrack(NicoSubtitleTrack track) async {
    final inline = track.inlineContent;
    if (inline != null) return inline;
    if (track.url.isEmpty) return null;

    try {
      final response = await _dio.get<String>(
        track.url,
        options: Options(
          responseType: ResponseType.plain,
          headers: <String, String>{
            'User-Agent': _userAgent,
            'Referer': 'https://www.nicovideo.jp/',
          },
        ),
      );
      return response.data;
    } catch (_) {
      return null;
    }
  }

  /// Parses WebVTT or SRT payloads into transcript cues.
  static List<TranscriptCue> parseSubtitleCues(String content) {
    if (content.trim().isEmpty) return const <TranscriptCue>[];
    if (content.contains('-->')) return parseWebVtt(content);
    return parseSrt(content);
  }

  /// Parses a WebVTT payload into cues.
  static List<TranscriptCue> parseWebVtt(String content) {
    final cues = <TranscriptCue>[];
    final blocks = content.replaceAll('\r\n', '\n').split('\n\n');

    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      var timingIndex = -1;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('-->')) {
          timingIndex = i;
          break;
        }
      }
      if (timingIndex == -1) continue;

      final timing = lines[timingIndex].split('-->');
      if (timing.length < 2) continue;

      final start = _parseTimestamp(timing[0].trim());
      final end = _parseTimestamp(timing[1].trim().split(' ').first);
      if (start == null) continue;

      final text = lines.skip(timingIndex + 1).join('\n').trim();
      cues.add(TranscriptCue(start: start, end: end, text: text));
    }

    return cues;
  }

  /// Parses an SRT payload into cues.
  static List<TranscriptCue> parseSrt(String content) {
    final cues = <TranscriptCue>[];
    final blocks = content.replaceAll('\r\n', '\n').split('\n\n');

    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      var timingIndex = -1;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('-->')) {
          timingIndex = i;
          break;
        }
      }
      if (timingIndex == -1) continue;

      final timing = lines[timingIndex].split('-->');
      if (timing.length < 2) continue;

      final start = _parseTimestamp(timing[0].trim());
      final end = _parseTimestamp(timing[1].trim().split(' ').first);
      if (start == null) continue;

      final text = lines.skip(timingIndex + 1).join('\n').trim();
      cues.add(TranscriptCue(start: start, end: end, text: text));
    }

    return cues;
  }

  /// Converts cues into an SRT document.
  static String toSrt(List<TranscriptCue> cues) {
    final buffer = StringBuffer();
    for (var i = 0; i < cues.length; i++) {
      final cue = cues[i];
      final end = cue.end ?? cue.start + const Duration(seconds: 3);
      buffer
        ..writeln('${i + 1}')
        ..writeln('${_formatSrtTime(cue.start)} --> ${_formatSrtTime(end)}')
        ..writeln(cue.text)
        ..writeln();
    }
    return buffer.toString();
  }

  /// Converts cues into a WebVTT document.
  static String toWebVtt(List<TranscriptCue> cues) {
    final buffer = StringBuffer('WEBVTT\n\n');
    for (final cue in cues) {
      final end = cue.end ?? cue.start + const Duration(seconds: 3);
      buffer
        ..writeln('${_formatVttTime(cue.start)} --> ${_formatVttTime(end)}')
        ..writeln(cue.text)
        ..writeln();
    }
    return buffer.toString();
  }

  /// Converts cues into a readable plain text transcript.
  static String toPlainText(List<TranscriptCue> cues) {
    final buffer = StringBuffer();
    for (final cue in cues) {
      buffer
        ..writeln('[${_formatClock(cue.start)}] ${cue.text}')
        ..writeln();
    }
    return buffer.toString();
  }

  /// Builds a metadata transcript for videos without any timed text.
  static String buildMetadataTranscript(NicoVideoInfo video) {
    final buffer = StringBuffer()
      ..writeln(video.title)
      ..writeln('=' * video.title.length)
      ..writeln()
      ..writeln(AppStrings.transcriptChannel(video.channelName))
      ..writeln(AppStrings.transcriptVideoId(video.id))
      ..writeln(AppStrings.transcriptDuration('${video.durationSeconds}'))
      ..writeln(AppStrings.transcriptViews(video.viewCount))
      ..writeln(AppStrings.transcriptLikes(video.likeCount))
      ..writeln(AppStrings.transcriptComments(video.commentCount));
    if (video.registeredAt != null) {
      buffer.writeln(
        AppStrings.transcriptPublished(video.registeredAt!.toIso8601String()),
      );
    }
    buffer
      ..writeln(AppStrings.transcriptSource(video.sourceUrl))
      ..writeln()
      ..writeln(AppStrings.transcriptDescriptionLabel)
      ..writeln('-----------')
      ..writeln(video.description);
    if (video.tags.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(
          AppStrings.transcriptTags(video.tags.map((tag) => '#$tag').join(' ')),
        );
    }
    return buffer.toString();
  }

  /// Renders a transcript into the text that is written to disk.
  static String renderTranscript(TranscriptResult transcript) {
    switch (transcript.source) {
      case TranscriptSource.subtitles:
        if (transcript.cues.isNotEmpty) return toSrt(transcript.cues);
        return transcript.rawContent;
      case TranscriptSource.comments:
        if (transcript.cues.isNotEmpty) return toPlainText(transcript.cues);
        return transcript.rawContent;
      case TranscriptSource.metadata:
        return transcript.rawContent;
    }
  }

  /// Encodes text to UTF-8 bytes, used when writing transcript files.
  static List<int> encodeText(String content) => utf8.encode(content);

  static Duration? _parseTimestamp(String value) {
    final normalized = value.trim().replaceFirst(',', '.');
    final parts = normalized.split(':');
    if (parts.isEmpty) return null;

    double? secondsPart;
    int? minutesPart;
    int? hoursPart;

    if (parts.length == 3) {
      hoursPart = int.tryParse(parts[0]);
      minutesPart = int.tryParse(parts[1]);
      secondsPart = double.tryParse(parts[2]);
    } else if (parts.length == 2) {
      minutesPart = int.tryParse(parts[0]);
      secondsPart = double.tryParse(parts[1]);
    } else {
      secondsPart = double.tryParse(parts[0]);
    }

    if (secondsPart == null) return null;
    final hours = hoursPart ?? 0;
    final minutes = minutesPart ?? 0;
    return Duration(
      hours: hours,
      minutes: minutes,
      milliseconds: (secondsPart * 1000).round(),
    );
  }

  static String _formatSrtTime(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final millis = duration.inMilliseconds
        .remainder(1000)
        .toString()
        .padLeft(3, '0');
    return '$hours:$minutes:$seconds,$millis';
  }

  static String _formatVttTime(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final millis = duration.inMilliseconds
        .remainder(1000)
        .toString()
        .padLeft(3, '0');
    return '$hours:$minutes:$seconds.$millis';
  }

  static String _formatClock(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}
