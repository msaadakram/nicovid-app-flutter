import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_progress_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDownloadService extends DownloadService {
  _FakeDownloadService(this.jobs);

  final List<DownloadProgress> jobs;
  final List<String> pausedJobs = <String>[];
  final List<String> canceledJobs = <String>[];

  @override
  List<DownloadProgress> get activeDownloads => List.unmodifiable(jobs);

  @override
  List<DownloadItem> get history => const <DownloadItem>[];

  @override
  DownloadProgress? progressFor(String jobId) {
    for (final job in jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  NicoVideoInfo? videoForJob(String jobId) => null;

  @override
  Future<void> pauseDownload(String jobId) async {
    pausedJobs.add(jobId);
  }

  @override
  Future<void> cancelDownload(String jobId) async {
    canceledJobs.add(jobId);
  }
}

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpProgress(
    WidgetTester tester,
    _FakeDownloadService service,
    String jobId,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DownloadProgressScreen(
            jobId: jobId,
            downloadService: service,
            videoTitle: 'Test video',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('completed progress screen shows Done', (tester) async {
    final service = _FakeDownloadService([
      DownloadProgress(
        id: 'done',
        title: 'Done video',
        receivedBytes: 10,
        totalBytes: 10,
        status: DownloadStatus.completed,
      ),
    ]);
    await pumpProgress(tester, service, 'done');
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pump();
  });

  testWidgets('downloading progress screen pauses and cancels', (tester) async {
    final service = _FakeDownloadService([
      DownloadProgress(
        id: 'job',
        title: 'Active video',
        receivedBytes: 5,
        totalBytes: 10,
        status: DownloadStatus.downloading,
        speedBytesPerSecond: 10,
      ),
    ]);
    await pumpProgress(tester, service, 'job');
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Cancel'), findsWidgets);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(service.pausedJobs, ['job']);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel download?'), findsOneWidget);
    await tester.tap(find.text('Cancel download'));
    await tester.pump();
    expect(service.canceledJobs, ['job']);
  });

  testWidgets('failed progress screen closes', (tester) async {
    final service = _FakeDownloadService([
      DownloadProgress(
        id: 'failed',
        title: 'Failed video',
        receivedBytes: 5,
        totalBytes: 10,
        status: DownloadStatus.failed,
        errorMessage: 'Network error',
      ),
    ]);
    await pumpProgress(tester, service, 'failed');
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
  });

  testWidgets('canceled progress screen closes', (tester) async {
    final service = _FakeDownloadService([
      DownloadProgress(
        id: 'canceled',
        title: 'Canceled video',
        receivedBytes: 5,
        totalBytes: 10,
        status: DownloadStatus.canceled,
      ),
    ]);
    await pumpProgress(tester, service, 'canceled');
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
  });
}
