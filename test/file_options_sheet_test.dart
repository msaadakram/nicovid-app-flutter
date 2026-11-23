import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/widgets/file_options_sheet.dart';

Future<FileAction?> openFileOptions(
  WidgetTester tester,
  DownloadItem item, {
  required String actionText,
}) async {
  final completer = Completer<FileAction?>();
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            completer.complete(await showFileOptionsSheet(context, item: item));
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  expect(find.text(actionText), findsOneWidget);
  await tester.ensureVisible(find.text(actionText));
  await tester.pumpAndSettle();
  await tester.tap(find.text(actionText));
  await tester.pumpAndSettle();
  expect(completer.isCompleted, isTrue);
  return completer.future;
}

void main() {
  final video = DownloadItem(
    id: 'video',
    title: 'Video',
    filePath: '/tmp/NicoVid/video.mp4',
    type: MediaType.video,
    sizeBytes: 10,
    createdAt: DateTime.now(),
  );

  final audio = DownloadItem(
    id: 'audio',
    title: 'Audio',
    filePath: '/tmp/NicoVid/audio.mp3',
    type: MediaType.audio,
    sizeBytes: 10,
    createdAt: DateTime.now(),
  );

  final image = DownloadItem(
    id: 'image',
    title: 'Image',
    filePath: '/tmp/NicoVid/image.jpg',
    type: MediaType.image,
    sizeBytes: 10,
    createdAt: DateTime.now(),
  );

  testWidgets('video file menu returns every file action', (tester) async {
    for (final action in [
      (FileAction.play, 'Open'),
      (FileAction.share, 'Share'),
      (FileAction.viewLocation, 'View File Location'),
      (FileAction.saveToGallery, 'Save to Gallery'),
      (FileAction.extractAudio, 'Extract Audio'),
      (FileAction.transcribe, 'Generate transcript'),
      (FileAction.rename, 'Rename'),
      (FileAction.delete, 'Delete'),
    ]) {
      final result = await openFileOptions(
        tester,
        video,
        actionText: action.$2,
      );
      expect(result, action.$1, reason: action.$2);
    }
  });

  testWidgets('audio file menu adds Set Ringtone', (tester) async {
    const actions = [
      (FileAction.play, 'Open'),
      (FileAction.setRingtone, 'Set Ringtone'),
      (FileAction.share, 'Share'),
      (FileAction.viewLocation, 'View File Location'),
      (FileAction.transcribe, 'Generate transcript'),
    ];
    for (final action in actions) {
      final result = await openFileOptions(
        tester,
        audio,
        actionText: action.$2,
      );
      expect(result, action.$1, reason: action.$2);
    }
  });

  testWidgets('image file menu returns Open and Save to Gallery', (
    tester,
  ) async {
    for (final action in [
      (FileAction.play, 'Open'),
      (FileAction.saveToGallery, 'Save to Gallery'),
    ]) {
      final result = await openFileOptions(
        tester,
        image,
        actionText: action.$2,
      );
      expect(result, action.$1, reason: action.$2);
    }
  });
}
