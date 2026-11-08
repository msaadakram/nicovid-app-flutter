import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/models/transcript.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/transcript_service.dart';

void main() {
  final video = NicoVideoInfo(
    id: 'sm9',
    title: 'Test video',
    description: 'A description',
    thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
    durationSeconds: 120,
    channelName: 'Channel',
    channelId: '42',
    registeredAt: DateTime.utc(2020, 1, 2),
    viewCount: 10,
    commentCount: 2,
    likeCount: 3,
    tags: const ['tag'],
    qualities: const [NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080)],
    sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
  );

  group('TranscriptService.parseWebVtt', () {
    test('reads cues with start, end and text', () {
      const vtt = 'WEBVTT\n\n'
          '00:00:01.000 --> 00:00:04.500\n'
          'Hello\n\n'
          '00:00:05.250 --> 00:00:07.000\n'
          'World\n';

      final cues = TranscriptService.parseWebVtt(vtt);

      expect(cues.length, 2);
      expect(cues.first.start, const Duration(seconds: 1));
      expect(cues.first.end, const Duration(milliseconds: 4500));
      expect(cues.first.text, 'Hello');
      expect(cues.last.text, 'World');
    });

    test('ignores blocks without a timing line', () {
      const vtt = 'WEBVTT\n\nNOTE something\n\n00:00:01.000 --> 00:00:02.000\n'
          'Text\n';

      final cues = TranscriptService.parseWebVtt(vtt);

      expect(cues.length, 1);
      expect(cues.single.text, 'Text');
    });

    test('returns nothing for empty payloads', () {
      expect(TranscriptService.parseWebVtt(''), isEmpty);
      expect(TranscriptService.parseWebVtt('   '), isEmpty);
    });
  });

  group('TranscriptService.parseSrt', () {
    test('reads cues with comma separated timestamps', () {
      const srt = '1\n'
          '00:00:01,000 --> 00:00:04,500\n'
          'Hello\n\n'
          '2\n'
          '00:00:05,250 --> 00:00:07,000\n'
          'World\n';

      final cues = TranscriptService.parseSrt(srt);

      expect(cues.length, 2);
      expect(cues.first.start, const Duration(seconds: 1));
      expect(cues.first.end, const Duration(milliseconds: 4500));
      expect(cues.last.text, 'World');
    });

    test('keeps multiline cue text', () {
      const srt = '1\n00:00:01,000 --> 00:00:02,000\nline one\nline two\n';

      final cues = TranscriptService.parseSrt(srt);

      expect(cues.single.text, 'line one\nline two');
    });
  });

  group('TranscriptService.parseSubtitleCues', () {
    test('detects the subtitle format', () {
      const vtt = 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nText\n';
      const srt = '1\n00:00:01,000 --> 00:00:02,000\nText\n';

      expect(TranscriptService.parseSubtitleCues(vtt).length, 1);
      expect(TranscriptService.parseSubtitleCues(srt).length, 1);
      expect(TranscriptService.parseSubtitleCues(''), isEmpty);
    });
  });

  group('TranscriptService writers', () {
    final cues = [
      const TranscriptCue(
        start: Duration(seconds: 1),
        end: Duration(seconds: 4, milliseconds: 500),
        text: 'Hello',
      ),
      const TranscriptCue(
        start: Duration(seconds: 5),
        end: Duration(seconds: 7),
        text: 'World',
      ),
    ];

    test('writes srt documents', () {
      final srt = TranscriptService.toSrt(cues);

      expect(srt.contains('1\n00:00:01,000 --> 00:00:04,500\nHello'), isTrue);
      expect(srt.contains('2\n00:00:05,000 --> 00:00:07,000\nWorld'), isTrue);
    });

    test('writes webvtt documents', () {
      final vtt = TranscriptService.toWebVtt(cues);

      expect(vtt.startsWith('WEBVTT'), isTrue);
      expect(vtt.contains('00:00:01.000 --> 00:00:04.500'), isTrue);
    });

    test('writes plain text transcripts', () {
      final text = TranscriptService.toPlainText(cues);

      expect(text.contains('[00:01] Hello'), isTrue);
      expect(text.contains('[00:05] World'), isTrue);
    });

    test('uses a default end time when a cue has none', () {
      final rendered = TranscriptService.toSrt(const [
        TranscriptCue(start: Duration(seconds: 2), text: 'Text'),
      ]);

      expect(rendered.contains('00:00:02,000 --> 00:00:05,000'), isTrue);
    });
  });

  group('TranscriptService.buildMetadataTranscript', () {
    test('includes the video details', () {
      final text = TranscriptService.buildMetadataTranscript(video);

      expect(text.contains('Test video'), isTrue);
      expect(text.contains('Channel'), isTrue);
      expect(text.contains('sm9'), isTrue);
      expect(text.contains('A description'), isTrue);
      expect(text.contains('#tag'), isTrue);
    });
  });

  group('TranscriptService.renderTranscript', () {
    test('renders subtitles as srt', () {
      final rendered = TranscriptService.renderTranscript(
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [
            TranscriptCue(
              start: Duration(seconds: 1),
              end: Duration(seconds: 2),
              text: 'Hello',
            ),
          ],
          extension: 'srt',
          title: 'Subtitles',
        ),
      );

      expect(rendered.contains('00:00:01,000 --> 00:00:02,000'), isTrue);
    });

    test('keeps the raw payload when there are no cues', () {
      final rendered = TranscriptService.renderTranscript(
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [],
          extension: 'ttml',
          title: 'Subtitles',
          rawContent: '<tt/>',
        ),
      );

      expect(rendered, '<tt/>');
    });

    test('renders comments as plain text', () {
      final rendered = TranscriptService.renderTranscript(
        const TranscriptResult(
          source: TranscriptSource.comments,
          cues: [
            TranscriptCue(start: Duration(seconds: 3), text: 'Nice'),
          ],
          extension: 'txt',
          title: 'Comment transcript',
        ),
      );

      expect(rendered.contains('[00:03] Nice'), isTrue);
    });
  });

  group('TranscriptService.buildTranscript', () {
    test('uses the official subtitles when they exist', () async {
      const srt = '1\n00:00:01,000 --> 00:00:03,000\nHello\n';
      final dio = Dio()..httpClientAdapter = _RouteAdapter({
        '/api/watch/v3_guest/sm9': jsonEncode(<String, dynamic>{
          'data': <String, dynamic>{
            'subtitle': <String, dynamic>{
              'tracks': <dynamic>[
                <String, dynamic>{
                  'language': 'ja',
                  'label': 'Japanese',
                  'url': 'https://example.com/sub.srt',
                },
              ],
            },
          },
        }),
        'sub.srt': srt,
      });
      final service =
          TranscriptService(service: NiconicoService(dio: dio), dio: dio);

      final transcript = await service.buildTranscript(video);

      expect(transcript.source, TranscriptSource.subtitles);
      expect(transcript.cues.length, 1);
      expect(transcript.cues.first.text, 'Hello');
      expect(transcript.language, 'ja');
      expect(transcript.title, 'Japanese');
    });

    test('falls back to the timed comments', () async {
      final dio = Dio()..httpClientAdapter = _RouteAdapter({
        '/api/watch/v3_guest/sm9': jsonEncode(<String, dynamic>{
          'data': <String, dynamic>{
            'comment': <String, dynamic>{
              'nvComment': <String, dynamic>{
                'server': 'https://comment.example.com',
                'threadKey': 'key',
                'params': '{}',
              },
            },
          },
        }),
        '/v1/threads': jsonEncode(<String, dynamic>{
          'data': <String, dynamic>{
            'threads': <dynamic>[
              <String, dynamic>{
                'comments': <dynamic>[
                  <String, dynamic>{'content': 'first', 'time': 1000},
                  <String, dynamic>{'content': 'second', 'time': 500},
                ],
              },
            ],
          },
        }),
      });
      final service =
          TranscriptService(service: NiconicoService(dio: dio), dio: dio);

      final transcript = await service.buildTranscript(video);

      expect(transcript.source, TranscriptSource.comments);
      expect(transcript.cues.length, 2);
      expect(transcript.cues.first.text, 'second');
      expect(transcript.extension, 'txt');
    });

    test('falls back to the video information', () async {
      final dio = Dio()..httpClientAdapter = _RouteAdapter({
        '/api/watch/v3_guest/sm9': jsonEncode(<String, dynamic>{
          'data': <String, dynamic>{},
        }),
      });
      final service =
          TranscriptService(service: NiconicoService(dio: dio), dio: dio);

      final transcript = await service.buildTranscript(video);

      expect(transcript.source, TranscriptSource.metadata);
      expect(transcript.extension, 'txt');
      expect(transcript.rawContent.contains('Test video'), isTrue);
      expect(transcript.hasContent, isTrue);
    });
  });

  group('NiconicoService subtitle helpers', () {
    test('collects subtitle tracks from the watch api', () async {
      final dio = Dio()..httpClientAdapter = _RouteAdapter({
        '/api/watch/v3_guest/sm9': jsonEncode(<String, dynamic>{
          'data': <String, dynamic>{
            'subtitle': <String, dynamic>{
              'tracks': <dynamic>[
                <String, dynamic>{
                  'language': 'ja',
                  'label': 'Japanese',
                  'url': 'https://example.com/sub.srt',
                },
                <String, dynamic>{
                  'language': 'en',
                  'label': 'English',
                  'url': 'https://example.com/sub.vtt',
                },
              ],
            },
          },
        }),
      });
      final service = NiconicoService(dio: dio);

      final tracks = await service.fetchSubtitleTracks('sm9');

      expect(tracks.length, 2);
      expect(tracks.first.language, 'ja');
      expect(tracks.first.format, 'srt');
      expect(tracks.last.format, 'vtt');
    });

    test('returns no tracks when the api is unreachable', () async {
      final dio = Dio()..httpClientAdapter = _RouteAdapter(const {});
      final service = NiconicoService(dio: dio);

      expect(await service.fetchSubtitleTracks('sm9'), isEmpty);
      expect(await service.fetchCommentCues('sm9'), isEmpty);
      expect(await service.fetchSubtitleTracks(''), isEmpty);
    });
  });
}

class _RouteAdapter implements HttpClientAdapter {
  _RouteAdapter(this.routes);

  final Map<String, String> routes;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();
    for (final entry in routes.entries) {
      if (url.contains(entry.key)) {
        return ResponseBody.fromString(
          entry.value,
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      }
    }
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'no route for $url',
    );
  }
}
