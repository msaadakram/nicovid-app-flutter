import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/screens/download_progress_screen.dart';
import 'package:nicovid/screens/downloads_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:nicovid/widgets/download_item_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDownloadsService extends DownloadService {
  _FakeDownloadsService({
    List<DownloadItem> history = const <DownloadItem>[],
    List<DownloadProgress> active = const <DownloadProgress>[],
  }) : _history = List<DownloadItem>.from(history),
       _active = List<DownloadProgress>.from(active);

  final List<DownloadItem> _history;
  final List<DownloadProgress> _active;
  final List<String> canceled = <String>[];
  final List<String> renamed = <String>[];
  final List<String> deleted = <String>[];
  int clearCalls = 0;
  int extractCalls = 0;
  bool transcriptExists = false;

  @override
  List<DownloadItem> get history => List<DownloadItem>.unmodifiable(_history);

  @override
  List<DownloadProgress> get activeDownloads =>
      List<DownloadProgress>.unmodifiable(_active);

  @override
  Future<void> cancelDownload(String jobId) async {
    canceled.add(jobId);
    _active.removeWhere((job) => job.id == jobId);
    notifyListeners();
  }

  @override
  Future<void> clearHistory() async {
    clearCalls++;
    _history.clear();
    notifyListeners();
  }

  @override
  Future<void> renameFile(DownloadItem item, String newName) async {
    renamed.add(newName);
  }

  @override
  Future<void> deleteFile(DownloadItem item) async {
    deleted.add(item.id);
    _history.removeWhere((entry) => entry.id == item.id);
    notifyListeners();
  }

  @override
  Future<DownloadItem> extractAudio(DownloadItem videoItem) async {
    extractCalls++;
    return DownloadItem(
      id: 'audio',
      title: 'Extracted audio',
      filePath: '/tmp/extracted.mp3',
      type: MediaType.audio,
      sizeBytes: 10,
      createdAt: DateTime(2026),
    );
  }

  @override
  Future<String> saveToGallery(DownloadItem item) async => '/gallery/out.png';

  @override
  bool hasTranscript(String videoId) => transcriptExists;

  @override
  Future<DownloadItem> transcribeVideo(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    final item = DownloadItem(
      id: 'generated',
      title: 'Generated transcript',
      filePath: '/tmp/generated.srt',
      type: MediaType.subtitle,
      sizeBytes: 10,
      createdAt: DateTime(2026),
    );
    _history.insert(0, item);
    notifyListeners();
    return item;
  }

  @override
  DownloadProgress? progressFor(String jobId) {
    for (final job in _active) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  NicoVideoInfo? videoForJob(String jobId) => null;
}

DownloadItem _item(
  String id,
  String title, {
  MediaType type = MediaType.video,
  String? sourceUrl = 'https://www.nicovideo.jp/watch/sm9',
  String? qualityLabel = 'HD 720p',
  String? videoId,
  DateTime? createdAt,
}) => DownloadItem(
  id: id,
  title: title,
  filePath: '/tmp/$id.mp4',
  type: type,
  sizeBytes: 1024,
  createdAt: createdAt ?? DateTime(2026, 11, 22),
  qualityLabel: qualityLabel,
  sourceUrl: sourceUrl,
  videoId: videoId,
);

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpDownloads(
    WidgetTester tester,
    _FakeDownloadsService service,
  ) async {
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
  }

  /// The screen owns a periodic refresh timer; dispose it before the test ends.
  Future<void> disposeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
  }

  Finder itemMenu() => find.descendant(
    of: find.byType(DownloadItemCard),
    matching: find.byIcon(Icons.more_vert_rounded),
  );

  Future<void> tapSheetAction(WidgetTester tester, String label) async {
    final finder = find.text(label);
    expect(finder, findsWidgets);
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  testWidgets('tabs and search filter the saved list', (tester) async {
    final service = _FakeDownloadsService(
      history: [
        _item('video', 'Video A'),
        _item(
          'audio',
          'Audio B',
          type: MediaType.audio,
          qualityLabel: 'MP3 192 kbps',
        ),
        _item(
          'image',
          'Image C',
          type: MediaType.image,
          qualityLabel: 'Thumbnail',
        ),
      ],
    );
    await pumpDownloads(tester, service);

    expect(find.text('Video A'), findsOneWidget);
    expect(find.text('Audio B'), findsOneWidget);
    expect(find.text('Image C'), findsOneWidget);

    await tester.tap(find.text(AppStrings.typeVideo).first);
    await tester.pump();
    expect(find.text('Video A'), findsOneWidget);
    expect(find.text('Audio B'), findsNothing);
    expect(find.text('Image C'), findsNothing);

    await tester.tap(find.text(AppStrings.typeAudio).first);
    await tester.pump();
    expect(find.text('Video A'), findsNothing);
    expect(find.text('Audio B'), findsOneWidget);

    await tester.tap(find.text(AppStrings.typeOther).first);
    await tester.pump();
    expect(find.text('Image C'), findsOneWidget);
    expect(find.text('Audio B'), findsNothing);

    await tester.tap(find.text(AppStrings.tabAll).first);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Audio');
    await tester.pump();
    expect(find.text('Audio B'), findsOneWidget);
    expect(find.text('Video A'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('Video A'), findsOneWidget);
    expect(find.text('Audio B'), findsOneWidget);

    await disposeScreen(tester);
  });

  testWidgets('sort toggle reverses the order', (tester) async {
    final service = _FakeDownloadsService(
      history: [
        _item('older', 'Older clip', createdAt: DateTime(2026, 1, 1)),
        _item('newer', 'Newer clip', createdAt: DateTime(2026, 2, 1)),
      ],
    );
    await pumpDownloads(tester, service);

    expect(
      tester.getTopLeft(find.text('Newer clip')).dy,
      lessThan(tester.getTopLeft(find.text('Older clip')).dy),
    );

    await tester.tap(find.byIcon(Icons.arrow_downward_rounded));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Older clip')).dy,
      lessThan(tester.getTopLeft(find.text('Newer clip')).dy),
    );

    await disposeScreen(tester);
  });

  testWidgets('clear history asks for confirmation and empties the list', (
    tester,
  ) async {
    final service = _FakeDownloadsService(history: [_item('video', 'Video A')]);
    await pumpDownloads(tester, service);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.clearHistoryTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(service.clearCalls, 0);
    expect(find.text('Video A'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.clear));
    await tester.pumpAndSettle();

    expect(service.clearCalls, 1);
    expect(find.text(AppStrings.downloadsEmptyTitle), findsOneWidget);

    await disposeScreen(tester);
  });

  testWidgets('active download opens the progress screen', (tester) async {
    final service = _FakeDownloadsService(
      active: [
        DownloadProgress(
          id: 'job',
          title: 'Active video',
          receivedBytes: 25,
          totalBytes: 100,
          status: DownloadStatus.downloading,
          videoId: 'sm9',
        ),
      ],
    );
    await pumpDownloads(tester, service);

    await tester.tap(find.text('Active video'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DownloadProgressScreen), findsOneWidget);

    await disposeScreen(tester);
  });

  testWidgets('active download can be canceled', (tester) async {
    final service = _FakeDownloadsService(
      active: [
        DownloadProgress(
          id: 'job',
          title: 'Active video',
          receivedBytes: 25,
          totalBytes: 100,
          status: DownloadStatus.downloading,
          videoId: 'sm9',
        ),
      ],
    );
    await pumpDownloads(tester, service);

    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.cancelDownloadTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.cancelDownloadAction));
    await tester.pumpAndSettle();
    expect(service.canceled, <String>['job']);

    await disposeScreen(tester);
  });

  testWidgets('file menu copies the path and renames the file', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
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

    final service = _FakeDownloadsService(history: [_item('video', 'Video A')]);
    await pumpDownloads(tester, service);

    await tester.tap(itemMenu());
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.optionViewFileLocation);
    expect(find.text(AppStrings.pathCopied), findsOneWidget);
    expect(copied, '/tmp/video.mp4');

    await tester.tap(itemMenu());
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.rename);
    final renameField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(renameField, 'Renamed clip');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(service.renamed, <String>['Renamed clip']);

    await disposeScreen(tester);
  });

  testWidgets('file menu deletes after confirmation', (tester) async {
    final service = _FakeDownloadsService(history: [_item('video', 'Video A')]);
    await pumpDownloads(tester, service);

    await tester.tap(itemMenu());
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.delete);
    expect(find.text(AppStrings.deleteMediaTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.delete).last);
    await tester.pumpAndSettle();

    expect(service.deleted, <String>['video']);
    expect(find.text(AppStrings.downloadsEmptyTitle), findsOneWidget);

    await disposeScreen(tester);
  });

  testWidgets('file menu extracts audio and saves images to the gallery', (
    tester,
  ) async {
    final service = _FakeDownloadsService(
      history: [
        _item('video', 'Video A'),
        _item(
          'image',
          'Image C',
          type: MediaType.image,
          qualityLabel: 'Thumbnail',
        ),
      ],
    );
    await pumpDownloads(tester, service);

    await tester.tap(itemMenu().first);
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.extractAudio);
    expect(service.extractCalls, 1);
    expect(find.text(AppStrings.mp3Created), findsOneWidget);

    await tester.tap(itemMenu().last);
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.saveToGallery);
    expect(
      find.text(AppStrings.savedToGallery('/gallery/out.png')),
      findsOneWidget,
    );

    await disposeScreen(tester);
  });

  testWidgets('file menu handles ringtone and transcript availability', (
    tester,
  ) async {
    final service = _FakeDownloadsService(
      history: [
        _item(
          'audio',
          'Audio B',
          type: MediaType.audio,
          qualityLabel: 'MP3 192 kbps',
        ),
        _item('video', 'Video A', sourceUrl: null, videoId: 'sm9'),
        _item(
          'video2',
          'Video D',
          sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
          videoId: 'sm9',
        ),
      ],
    );
    await pumpDownloads(tester, service);

    await tester.tap(itemMenu().first);
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.setAsRingtone);
    expect(find.text(AppStrings.ringtoneUnavailable), findsOneWidget);

    // No source URL means there is nothing to transcribe.
    await tester.tap(itemMenu().at(1));
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.generateTranscript);
    expect(find.text(AppStrings.noSourceLinkToTranscribe), findsOneWidget);

    service.transcriptExists = true;
    await tester.tap(itemMenu().last);
    await tester.pumpAndSettle();
    await tapSheetAction(tester, AppStrings.generateTranscript);
    expect(find.text(AppStrings.transcriptAlreadyExists), findsOneWidget);

    await disposeScreen(tester);
  });
}
