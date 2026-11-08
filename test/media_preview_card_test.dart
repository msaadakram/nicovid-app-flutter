import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/widgets/media_preview_card.dart';

void main() {
  final video = NicoVideoInfo(
    id: 'sm9',
    title: 'Test video with a rather long title',
    description: 'Description',
    thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
    durationSeconds: 320,
    channelName: 'Channel',
    channelId: '42',
    registeredAt: null,
    viewCount: 10,
    commentCount: 2,
    likeCount: 3,
    tags: const ['tag'],
    qualities: const [
      NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080),
    ],
    sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
  );

  testWidgets('preview card shows the media quick actions', (tester) async {
    var audioTaps = 0;
    var thumbnailTaps = 0;
    var transcriptTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MediaPreviewCard(
              video: video,
              qualities: video.qualities,
              onPlay: () {},
              onDownload: () {},
              onAudio: () => audioTaps++,
              onThumbnail: () => thumbnailTaps++,
              onTranscript: () => transcriptTaps++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Audio'), findsOneWidget);
    expect(find.text('Thumbnail'), findsOneWidget);
    expect(find.text('Transcript'), findsOneWidget);

    await tester.tap(find.text('Audio'));
    await tester.tap(find.text('Thumbnail'));
    await tester.tap(find.text('Transcript'));

    expect(audioTaps, 1);
    expect(thumbnailTaps, 1);
    expect(transcriptTaps, 1);
  });
}
