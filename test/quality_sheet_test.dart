import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/widgets/quality_sheet.dart';

void main() {
  const qualities = <NicoQuality>[
    NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080),
    NicoQuality(id: '720', label: 'HD 720p', height: 720),
  ];

  testWidgets('quality sheet returns the selected video quality', (
    tester,
  ) async {
    DownloadSelection? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showQualitySheet(
                  context,
                  qualities: qualities,
                  defaultQualityId: '1080',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Download Options'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Audio'), findsOneWidget);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.type, DownloadType.video);
    expect(result!.quality.id, '1080');
  });

  testWidgets('quality sheet can switch to an audio download', (tester) async {
    DownloadSelection? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showQualitySheet(
                  context,
                  qualities: qualities,
                  defaultQualityId: '720',
                  initialType: DownloadType.audio,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.downloadAudioMp3), findsOneWidget);

    await tester.tap(find.text(AppStrings.downloadAudioMp3));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.type, DownloadType.audio);
    expect(result!.isAudio, isTrue);
    expect(result!.quality.id, '720');
  });

  test('audio-only size estimate uses the selected bitrate', () {
    expect(
      estimateQualitySize(
        const NicoQuality(id: 'audio', label: 'Audio', audioBitrate: 128000),
        120,
      ),
      '~2 MB',
    );
    expect(
      estimateQualitySize(
        const NicoQuality(id: 'audio', label: 'Audio', audioBitrate: 320000),
        120,
      ),
      '~5 MB',
    );
  });
}
