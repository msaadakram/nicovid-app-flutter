import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/screens/transcript_reader_screen.dart';

/// Pumps the reader inside [WidgetTester.runAsync] so the screen's real file
/// I/O can complete; `pumpAndSettle` alone runs in a fake-async zone where the
/// read never finishes and the loading spinner animates forever.
Future<void> pumpReader(WidgetTester tester, DownloadItem item) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: TranscriptReaderScreen(item: item),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('transcript reader reads, searches, copies and exports', (
    tester,
  ) async {
    // The real clipboard platform channel has no test implementation, so
    // `Clipboard.setData` would never complete. Capture the text instead.
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    final directory = Directory.systemTemp.createTempSync('nicovid_reader');
    addTearDown(() {
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });
    final file = File('${directory.path}/transcript.srt');
    await tester.runAsync(() async {
      await file.writeAsString('''
1
00:00:00,000 --> 00:00:01,000
Hello

2
00:00:02,000 --> 00:00:03,000
World
''', flush: true);
    });

    final item = DownloadItem(
      id: 'subtitle',
      title: 'Test transcript',
      filePath: file.path,
      type: MediaType.subtitle,
      sizeBytes: 40,
      createdAt: DateTime.now(),
    );

    await pumpReader(tester, item);

    expect(find.text(AppStrings.transcriptReady), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('World'), findsOneWidget);

    // Copy button.
    await tester.tap(find.byIcon(Icons.content_copy_rounded));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.transcriptCopied), findsOneWidget);
    expect(copiedText, contains('Hello'));
    expect(copiedText, contains('World'));

    // Search filters cues (query differs from the cue text so the field
    // itself does not count as a match).
    await tester.enterText(find.byType(TextField), 'Wor');
    await tester.pumpAndSettle();
    expect(find.text('World'), findsOneWidget);
    expect(find.text('Hello'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('World'), findsOneWidget);

    // Export format toggles.
    expect(find.text('TXT'), findsOneWidget);
    expect(find.text('SRT'), findsOneWidget);
    await tester.tap(find.text('SRT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TXT'));
    await tester.pumpAndSettle();

    // Download/export entry point.
    expect(find.text(AppStrings.downloadTranscript), findsOneWidget);
    await tester.tap(find.text(AppStrings.downloadTranscript));
    // The export writes a temp file with real I/O before invoking share.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('transcript reader shows an error for a missing file', (
    tester,
  ) async {
    final item = DownloadItem(
      id: 'missing',
      title: 'Missing transcript',
      filePath: '/tmp/does-not-exist-nicovid.txt',
      type: MediaType.subtitle,
      sizeBytes: 0,
      createdAt: DateTime.now(),
    );
    await pumpReader(tester, item);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.textContaining(
        AppStrings.couldNotReadTranscript('').split(' — ').first,
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.transcriptCopied), findsNothing);
  });
}
