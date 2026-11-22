import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/screens/downloads_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDownloadService extends DownloadService {
  _FakeDownloadService(this.jobs, [this.historyItems = const []]);

  final List<DownloadProgress> jobs;
  final List<DownloadItem> historyItems;

  @override
  List<DownloadProgress> get activeDownloads => List.unmodifiable(jobs);

  @override
  List<DownloadItem> get history => List.unmodifiable(historyItems);
}

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('downloads list shows every active download with live progress', (
    tester,
  ) async {
    final service = _FakeDownloadService(<DownloadProgress>[
      DownloadProgress(
        id: 'first',
        title: 'First active video',
        receivedBytes: 25,
        totalBytes: 100,
        status: DownloadStatus.downloading,
        videoId: 'sm100',
      ),
      DownloadProgress(
        id: 'second',
        title: 'Second active video',
        receivedBytes: 80,
        totalBytes: 100,
        status: DownloadStatus.downloading,
        videoId: 'sm200',
      ),
    ]);
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DownloadsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text(AppStrings.activeDownloadsLabel), findsOneWidget);
    expect(find.text('First active video'), findsOneWidget);
    expect(find.text('Second active video'), findsOneWidget);
    expect(find.text('DOWNLOADING · 25%'), findsOneWidget);
    expect(find.text('DOWNLOADING · 80%'), findsOneWidget);
    expect(find.text('25 B of 100 B'), findsOneWidget);
    expect(find.text('80 B of 100 B'), findsOneWidget);

    // The list refreshes each active job independently as its progress changes.
    service.jobs[0] = DownloadProgress(
      id: 'first',
      title: 'First active video',
      receivedBytes: 50,
      totalBytes: 100,
      status: DownloadStatus.downloading,
      videoId: 'sm100',
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('DOWNLOADING · 50%'), findsOneWidget);
    expect(find.text('DOWNLOADING · 80%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('downloads list shows completed videos', (tester) async {
    final service = _FakeDownloadService(const <DownloadProgress>[], [
      DownloadItem(
        id: 'video_1',
        title: 'Completed video',
        filePath: '/tmp/NicoVid/Completed video_sm9_720.mp4',
        type: MediaType.video,
        sizeBytes: 123,
        createdAt: DateTime(2026, 11, 22),
        qualityLabel: 'HD 720p',
      ),
    ]);
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DownloadsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Completed video'), findsOneWidget);

    await tester.tap(find.text(AppStrings.typeVideo));
    await tester.pump();
    expect(find.text('Completed video'), findsOneWidget);
  });
}
