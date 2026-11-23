import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/transcript_reader_screen.dart';
import 'package:nicovid/screens/transcripts_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTranscriptService extends DownloadService {
  _FakeTranscriptService(this._history);

  final List<DownloadItem> _history;
  bool fail = false;
  int transcribeCalls = 0;

  @override
  List<DownloadItem> get history => List<DownloadItem>.unmodifiable(_history);

  @override
  Future<DownloadItem> transcribeVideo(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    transcribeCalls++;
    if (fail) throw Exception('Backend unavailable');
    onProgress?.call(0.5);
    final item = DownloadItem(
      id: 'generated',
      title: 'Generated transcript',
      filePath: '/tmp/generated.srt',
      type: MediaType.subtitle,
      sizeBytes: 12,
      createdAt: DateTime(2026),
      durationSeconds: 120,
    );
    _history.insert(0, item);
    notifyListeners();
    return item;
  }
}

class _WatchPageAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path == '/watch/sm9') {
      return ResponseBody.fromString(
        '<html><head><title>Resolved title</title></head><body></body></html>',
        200,
        headers: <String, List<String>>{
          'content-type': <String>['text/html'],
        },
      );
    }
    if (options.uri.path.contains('/api/watch/v3_guest')) {
      return ResponseBody.fromString(
        jsonEncode(<String, dynamic>{
          'meta': <String, dynamic>{'status': 200},
          'data': <String, dynamic>{
            'video': <String, dynamic>{
              'id': 'sm9',
              'title': 'Resolved title',
              'duration': 120,
            },
          },
        }),
        200,
        headers: <String, List<String>>{
          'content-type': <String>['application/json'],
        },
      );
    }
    return ResponseBody.fromString('{}', 404);
  }
}

DownloadItem _transcript(String id, String title) => DownloadItem(
  id: id,
  title: title,
  filePath: '/tmp/$id.srt',
  type: MediaType.subtitle,
  sizeBytes: 2048,
  createdAt: DateTime(2026),
  durationSeconds: 65,
  qualityLabel: 'Japanese',
);

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpTranscripts(
    WidgetTester tester,
    DownloadService service, {
    NiconicoService? niconicoService,
  }) async {
    final preferences = await PreferencesService.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          backgroundColor: const Color(0xFFF4F6F3),
          body: TranscriptsScreen(
            preferences: preferences,
            downloadService: service,
            niconicoService: niconicoService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('new transcript button opens a link dialog', (tester) async {
    final service = _FakeTranscriptService(<DownloadItem>[]);
    await pumpTranscripts(tester, service);

    expect(find.text('No transcripts yet'), findsOneWidget);

    await tester.tap(find.text('New transcript'));
    await tester.pumpAndSettle();

    expect(find.text('New transcript'), findsWidgets);
    expect(_linkField(), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(_linkField(), findsNothing);
  });

  testWidgets('lists transcripts only and filters by search', (tester) async {
    final service = _FakeTranscriptService([
      _transcript('cooking', 'Cooking show'),
      _transcript('gaming', 'Gaming stream'),
      DownloadItem(
        id: 'video',
        title: 'A downloaded video',
        filePath: '/tmp/video.mp4',
        type: MediaType.video,
        sizeBytes: 1024,
        createdAt: DateTime(2026),
      ),
    ]);
    await pumpTranscripts(tester, service);

    expect(find.text('Cooking show'), findsOneWidget);
    expect(find.text('Gaming stream'), findsOneWidget);
    expect(find.text('A downloaded video'), findsNothing);

    await tester.enterText(find.byType(TextField), 'cook');
    await tester.pumpAndSettle();
    expect(find.text('Cooking show'), findsOneWidget);
    expect(find.text('Gaming stream'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Cooking show'), findsOneWidget);
    expect(find.text('Gaming stream'), findsOneWidget);

    // The "All"/"Ready" segmented control switches without crashing.
    await tester.tap(find.text(AppStrings.transcriptsFilterReady).first);
    await tester.pumpAndSettle();
    expect(find.text('Cooking show'), findsOneWidget);
    await tester.tap(find.text(AppStrings.transcriptsFilterAll).first);
    await tester.pumpAndSettle();
    expect(find.text('Cooking show'), findsOneWidget);
  });

  testWidgets('tapping a transcript opens the reader', (tester) async {
    final service = _FakeTranscriptService([
      _transcript('cooking', 'Cooking show'),
    ]);
    await pumpTranscripts(tester, service);

    await tester.tap(find.text('Cooking show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TranscriptReaderScreen), findsOneWidget);
  });

  testWidgets('new transcript resolves a link and saves the result', (
    tester,
  ) async {
    final service = _FakeTranscriptService(<DownloadItem>[]);
    final dio = Dio()..httpClientAdapter = _WatchPageAdapter();
    await pumpTranscripts(
      tester,
      service,
      niconicoService: NiconicoService(dio: dio),
    );

    await tester.tap(find.text('New transcript'));
    await tester.pumpAndSettle();
    await tester.enterText(_linkField(), 'https://www.nicovideo.jp/watch/sm9');
    await tester.tap(find.text(AppStrings.transcribeAction));
    await tester.pumpAndSettle();

    expect(service.transcribeCalls, 1);
    expect(find.text('Generated transcript'), findsWidgets);
    expect(find.text(AppStrings.transcribing), findsNothing);
  });

  testWidgets('new transcript reports a failed generation', (tester) async {
    final service = _FakeTranscriptService(<DownloadItem>[])..fail = true;
    final dio = Dio()..httpClientAdapter = _WatchPageAdapter();
    await pumpTranscripts(
      tester,
      service,
      niconicoService: NiconicoService(dio: dio),
    );

    await tester.tap(find.text('New transcript'));
    await tester.pumpAndSettle();
    await tester.enterText(_linkField(), 'https://www.nicovideo.jp/watch/sm9');
    await tester.tap(find.text(AppStrings.transcribeAction));
    await tester.pumpAndSettle();

    expect(service.transcribeCalls, 1);
    expect(find.text('Backend unavailable'), findsOneWidget);
    expect(find.text(AppStrings.transcribing), findsNothing);
    expect(find.text(AppStrings.newTranscript), findsWidgets);
  });
}

/// The link field inside the "New transcript" dialog.
Finder _linkField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.hintText?.contains('nicovideo') == true,
);
