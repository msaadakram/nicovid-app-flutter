import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/transcript.dart';

void main() {
  group('TranscriptCue', () {
    test('round trips through json', () {
      const cue = TranscriptCue(
        start: Duration(seconds: 2),
        end: Duration(seconds: 4),
        text: 'Hello',
      );

      final decoded = TranscriptCue.fromJson(cue.toJson());

      expect(decoded.start, const Duration(seconds: 2));
      expect(decoded.end, const Duration(seconds: 4));
      expect(decoded.text, 'Hello');
    });

    test('defaults missing json fields', () {
      final cue = TranscriptCue.fromJson(const <String, dynamic>{});

      expect(cue.start, Duration.zero);
      expect(cue.end, isNull);
      expect(cue.text, '');
      expect(cue.isNotEmpty, isFalse);
    });

    test('isNotEmpty ignores whitespace', () {
      expect(
        const TranscriptCue(start: Duration.zero, text: '  ').isNotEmpty,
        isFalse,
      );
      expect(
        const TranscriptCue(start: Duration.zero, text: 'line').isNotEmpty,
        isTrue,
      );
    });
  });

  group('NicoSubtitleTrack', () {
    test('is usable with a url or inline content', () {
      expect(
        const NicoSubtitleTrack(url: 'https://example.test/sub.vtt').isUsable,
        isTrue,
      );
      expect(
        const NicoSubtitleTrack(url: '', inlineContent: 'WEBVTT').isUsable,
        isTrue,
      );
      expect(const NicoSubtitleTrack(url: '').isUsable, isFalse);
    });
  });

  group('TranscriptResult', () {
    test('has content from raw text or non-empty cues', () {
      expect(
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [],
          extension: 'vtt',
          title: 'Raw',
          rawContent: 'WEBVTT',
        ).hasContent,
        isTrue,
      );
      expect(
        const TranscriptResult(
          source: TranscriptSource.comments,
          cues: [TranscriptCue(start: Duration.zero, text: 'Line')],
          extension: 'txt',
          title: 'Cues',
        ).hasContent,
        isTrue,
      );
      expect(
        const TranscriptResult(
          source: TranscriptSource.metadata,
          cues: [TranscriptCue(start: Duration.zero, text: ' ')],
          extension: 'txt',
          title: 'Empty',
          rawContent: '   ',
        ).hasContent,
        isFalse,
      );
    });
  });
}
