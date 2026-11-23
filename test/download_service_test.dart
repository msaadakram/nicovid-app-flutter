import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/download_item.dart';
import 'package:nicovid/models/nico_video.dart';
import 'package:nicovid/models/transcript.dart';
import 'package:nicovid/services/backend_niconico_service.dart';
import 'package:nicovid/services/download_service.dart';

void main() {
  group('file name helpers', () {
    test('buildFileName combines title, id and quality', () {
      expect(
        buildFileName('Funny Cat Video', 'sm9', '1080'),
        'Funny Cat Video_sm9_1080.mp4',
      );
    });

    test('sanitizeFileName removes path separators and control characters', () {
      expect(sanitizeFileName('a/b\\c:d*e?f"g<h>i|j'), 'a b c d e f g h i j');
      expect(sanitizeFileName('   '), 'nicovideo');
    });

    test('sanitizeFileName truncates long titles', () {
      final result = sanitizeFileName('x' * 200);
      expect(result.length, 80);
    });
  });

  group('formatting helpers', () {
    test('formatFileSize formats byte counts', () {
      expect(formatFileSize(0), '0 B');
      expect(formatFileSize(1024), '1.0 KB');
      expect(formatFileSize(1024 * 1024 * 3), '3.0 MB');
    });

    test('formatDuration formats seconds', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(75), '01:15');
      expect(formatDuration(3725), '1:02:05');
    });
  });

  group('progress model', () {
    test('server percentage is not mistaken for bytes', () {
      const progress = DownloadProgress(
        id: 'dl_1',
        title: 'Test',
        receivedBytes: 0,
        totalBytes: 0,
        status: DownloadStatus.processing,
        serverProgress: 42,
        serverReceivedBytes: 5 * 1024 * 1024,
        serverTotalBytes: 10 * 1024 * 1024,
      );

      expect(progress.percent, 42);
      expect(progress.downloadedBytes, 5 * 1024 * 1024);
      expect(progress.remainingBytes, 5 * 1024 * 1024);
      expect(progress.knownTotalBytes, 10 * 1024 * 1024);
      expect(progress.progress, closeTo(0.42, 0.0001));
    });

    test('server 100% stays below 100 until the file transfers', () {
      const progress = DownloadProgress(
        id: 'dl_1',
        title: 'Test',
        receivedBytes: 0,
        totalBytes: 0,
        status: DownloadStatus.processing,
        serverProgress: 100,
      );

      expect(progress.percent, 99);
    });

    test('transfer exposes downloaded and remaining bytes', () {
      const progress = DownloadProgress(
        id: 'dl_1',
        title: 'Test',
        receivedBytes: 4 * 1024 * 1024,
        totalBytes: 10 * 1024 * 1024,
        status: DownloadStatus.downloading,
        speedBytesPerSecond: 1024 * 1024,
      );

      expect(progress.percent, 40);
      expect(progress.remainingBytes, 6 * 1024 * 1024);
      expect(progress.downloadedBytes, 4 * 1024 * 1024);
      expect(progress.knownTotalBytes, 10 * 1024 * 1024);
    });
  });

  group('models', () {
    test('quality badge maps height to label', () {
      const fhd = NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080);
      const hd = NicoQuality(id: '720', label: 'HD 720p', height: 720);
      const sd = NicoQuality(id: '480', label: 'SD 480p', height: 480);

      expect(fhd.badge, 'FHD');
      expect(hd.badge, 'HD');
      expect(sd.badge, 'SD');
    });

    test('video info survives a json round trip', () {
      const video = NicoVideoInfo(
        id: 'sm9',
        title: 'Test',
        description: 'Description',
        thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
        durationSeconds: 120,
        channelName: 'Channel',
        channelId: '42',
        registeredAt: null,
        viewCount: 10,
        commentCount: 2,
        likeCount: 3,
        tags: ['tag'],
        qualities: [NicoQuality(id: '1080', label: 'FHD 1080p', height: 1080)],
        sourceUrl: 'https://www.nicovideo.jp/watch/sm9',
      );

      final restored = NicoVideoInfo.fromJson(video.toJson());
      expect(restored.id, video.id);
      expect(restored.title, video.title);
      expect(restored.qualities.length, 1);
      expect(restored.bestQuality?.id, '1080');
    });
  });

  group('media downloads', () {
    late Directory tempDir;
    late NicoVideoInfo video;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('nicovid_media_test');
      video = NicoVideoInfo(
        id: 'sm9',
        title: 'Test video',
        description: 'Description',
        thumbnailUrl: 'https://img.cdn.nimg.jp/thumb.jpg',
        durationSeconds: 120,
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
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('downloads a thumbnail and stores it in the history', () async {
      final dio = Dio()..httpClientAdapter = _ImageAdapter();
      final service = DownloadService(dio: dio, baseDirectory: tempDir.path);

      final jobId = await service.startThumbnailDownload(video);
      await _waitUntil(() => service.history.isNotEmpty);
      await _waitUntil(
        () => service.progressFor(jobId)?.status == DownloadStatus.completed,
      );

      final item = service.history.first;
      expect(item.type, MediaType.image);
      expect(item.filePath.endsWith('.jpg'), isTrue);
      expect(File(item.filePath).existsSync(), isTrue);
      expect(item.sizeBytes, 3);
      expect(service.activeDownloads, isEmpty);
      expect(service.progressFor(jobId), isNotNull);
      expect(service.progressFor(jobId)?.status, DownloadStatus.completed);
    });

    test('saves a completed video download to history', () async {
      final quality = const NicoQuality(
        id: '720',
        label: 'HD 720p',
        videoUrl: 'https://example.test/video.mp4',
      );
      final dio = Dio()..httpClientAdapter = _VideoAdapter();
      final service = DownloadService(dio: dio, baseDirectory: tempDir.path);

      final jobId = await service.startDownload(
        DownloadRequest(video: video, quality: quality),
      );
      await _waitUntil(
        () => service.progressFor(jobId)?.status == DownloadStatus.completed,
      );

      expect(service.history, hasLength(1));
      expect(service.history.first.type, MediaType.video);
      expect(service.history.first.filePath, contains('.mp4'));
      expect(File(service.history.first.filePath).existsSync(), isTrue);
      expect(File(service.history.first.filePath).lengthSync(), greaterThan(0));
      expect(service.progressFor(jobId)?.status, DownloadStatus.completed);
      expect(service.activeDownloads, isEmpty);
    });

    test('renaming to the same name keeps the file available', () async {
      final service = DownloadService(baseDirectory: tempDir.path);
      final item = await service.saveTranscript(
        video,
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [
            TranscriptCue(
              start: Duration(seconds: 1),
              end: Duration(seconds: 2),
              text: 'Hello',
            ),
          ],
          extension: 'txt',
          title: 'Keep me',
        ),
      );
      final originalPath = item.filePath;
      // The saved name is `Test video_sm9_transcript.txt`; renaming to that
      // same base used to delete the source file before renaming it.
      await service.renameFile(item, 'Test video_sm9_transcript');

      expect(File(originalPath).existsSync(), isTrue);
      expect(service.history, hasLength(1));
      expect(service.history.first.filePath, originalPath);
    });

    test('records backend-completed video downloads in history', () async {
      final dio = Dio()..httpClientAdapter = _VideoAdapter();
      final backend = _FakeBackendVideo('https://example.test/video.mp4', 4);
      final service = DownloadService(
        dio: dio,
        baseDirectory: tempDir.path,
        backendService: backend,
      );
      final quality = const NicoQuality(
        id: '720',
        label: 'HD 720p',
        videoUrl: 'https://example.test/video.mp4',
      );

      final jobId = await service.startDownload(
        DownloadRequest(video: video, quality: quality, viaBackend: true),
      );
      await _waitUntil(
        () => service.progressFor(jobId)?.status == DownloadStatus.completed,
      );

      expect(service.history, hasLength(1));
      expect(service.history.first.type, MediaType.video);
      expect(service.history.first.filePath, contains('.mp4'));
      expect(File(service.history.first.filePath).existsSync(), isTrue);
      expect(File(service.history.first.filePath).lengthSync(), greaterThan(0));
      expect(service.progressFor(jobId)?.status, DownloadStatus.completed);
      expect(service.activeDownloads, isEmpty);
    });

    test('only transcribes when the user asks for it', () async {
      final quality = const NicoQuality(
        id: '1080',
        label: 'FHD 1080p',
        height: 1080,
        videoUrl: 'https://example.test/video.mp4',
      );
      final dio = Dio()..httpClientAdapter = _VideoAdapter();
      final service = DownloadService(
        dio: dio,
        baseDirectory: tempDir.path,
        backendService: _FakeBackend(),
      );

      final jobId = await service.startDownload(
        DownloadRequest(video: video, quality: quality),
      );
      await _waitUntil(
        () => service.progressFor(jobId)?.status == DownloadStatus.completed,
      );

      // Saving must not start Whisper on its own.
      expect(service.hasTranscript(video.id), isFalse);
      expect(service.progressFor(jobId)?.transcriptState, TranscriptState.none);
      expect(
        service.history.any((item) => item.type == MediaType.subtitle),
        isFalse,
      );

      // The explicit request goes to the backend and saves the result.
      await service.transcribeJob(jobId);
      expect(
        service.progressFor(jobId)?.transcriptState,
        TranscriptState.ready,
      );
      expect(service.hasTranscript(video.id), isTrue);
      expect(
        service.history.any((item) => item.type == MediaType.video),
        isTrue,
      );
      expect(
        service.history.any((item) => item.type == MediaType.subtitle),
        isTrue,
      );
    });

    test('transcribes through the backend and saves a subtitle', () async {
      final service = DownloadService(
        baseDirectory: tempDir.path,
        backendService: _FakeBackend(),
      );

      final item = await service.transcribeVideo(video);
      expect(item.type, MediaType.subtitle);
      expect(item.qualityLabel, 'Transcript (Whisper)');
      expect(File(item.filePath).readAsStringSync(), 'hello from whisper');
      expect(service.hasTranscript(video.id), isTrue);
      expect(service.history.length, 1);

      // Asking again returns the existing transcript instead of duplicating it.
      final again = await service.transcribeVideo(video);
      expect(again.id, item.id);
      expect(service.history.length, 1);
    });

    test('writes a transcript file and stores it in the history', () async {
      final service = DownloadService(baseDirectory: tempDir.path);

      final item = await service.saveTranscript(
        video,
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
          title: 'Japanese',
        ),
      );

      expect(item.type, MediaType.subtitle);
      expect(item.qualityLabel, 'Japanese');
      expect(item.filePath.contains('transcripts'), isTrue);
      expect(File(item.filePath).readAsStringSync(), contains('Hello'));
      expect(service.history.length, 1);
      expect(service.history.first.id, item.id);
      expect(service.hasTranscript(video.id), isTrue);
    });

    test('marks a download failed when the server returns an error', () async {
      final dio = Dio()..httpClientAdapter = _FailingVideoAdapter();
      final service = DownloadService(dio: dio, baseDirectory: tempDir.path);
      final quality = const NicoQuality(
        id: '720',
        label: 'HD 720p',
        videoUrl: 'https://example.test/missing.mp4',
      );

      final jobId = await service.startDownload(
        DownloadRequest(video: video, quality: quality),
      );
      await _waitUntil(
        () => service.progressFor(jobId)?.status == DownloadStatus.failed,
      );

      expect(service.progressFor(jobId)?.errorMessage, isNotNull);
      expect(service.history, isEmpty);
      expect(service.activeDownloads, isEmpty);
    });

    test('renameFile moves the file and updates the history entry', () async {
      final service = DownloadService(baseDirectory: tempDir.path);
      final item = await service.saveTranscript(
        video,
        const TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: [
            TranscriptCue(
              start: Duration(seconds: 1),
              end: Duration(seconds: 2),
              text: 'Hello',
            ),
          ],
          extension: 'txt',
          title: 'Old name',
        ),
      );

      await service.renameFile(item, 'New name');

      expect(File(item.filePath).existsSync(), isFalse);
      expect(service.history.first.title, 'New name');
      expect(File(service.history.first.filePath).existsSync(), isTrue);
      expect(service.history.first.filePath, contains('New name'));
    });

    test('extractAudio rejects non-video items', () async {
      final service = DownloadService(baseDirectory: tempDir.path);
      final audioItem = DownloadItem(
        id: 'audio',
        title: 'An audio file',
        filePath: '/tmp/audio.mp3',
        type: MediaType.audio,
        sizeBytes: 1,
        createdAt: DateTime(2026),
      );

      await expectLater(
        () => service.extractAudio(audioItem),
        throwsA(isA<Exception>()),
      );
    });
  });
}

class _VideoAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody(
      Stream<Uint8List>.fromIterable(<Uint8List>[
        Uint8List.fromList(<int>[1, 2, 3, 4]),
      ]),
      200,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: <String>['4'],
        Headers.contentTypeHeader: <String>['video/mp4'],
      },
    );
  }
}

class _FailingVideoAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      'not found',
      404,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['text/plain'],
      },
    );
  }
}

class _FakeBackendVideo extends BackendNiconicoService {
  _FakeBackendVideo(this.downloadUrl, this.sizeBytes) : super(dio: Dio());

  final String downloadUrl;
  final int sizeBytes;

  @override
  Future<String> startVideoDownload(
    String url, {
    String? quality,
    String? formatId,
    String container = 'mp4',
  }) async {
    return 'job_video';
  }

  @override
  Future<BackendJobResult> waitForJob(
    String jobId, {
    Duration pollInterval = const Duration(milliseconds: 1500),
    void Function(BackendJob status)? onProgress,
    bool Function()? isCanceled,
  }) async {
    onProgress?.call(
      const BackendJob(
        id: 'job_video',
        status: BackendJobStatus.completed,
        type: 'video',
        progress: 100,
        downloadedBytes: 0,
        totalBytes: 0,
        speedBytesPerSecond: 0,
        error: null,
        transcript: null,
      ),
    );
    return BackendJobResult(
      jobId: 'job_video',
      status: BackendJobStatus.completed,
      filename: 'video.mp4',
      sizeBytes: sizeBytes,
      downloadUrl: downloadUrl,
      transcript: null,
      segments: null,
      jsonFilename: null,
      jsonDownloadUrl: null,
      jsonSizeBytes: 0,
      error: null,
      expiresAt: null,
    );
  }

  @override
  String absoluteUrl(String path) => downloadUrl;
}

class _FakeBackend extends BackendNiconicoService {
  _FakeBackend() : super(dio: Dio());

  @override
  Future<String> startTranscription(
    String url, {
    String format = 'txt',
    String language = 'ja',
  }) async {
    return 'job_1';
  }

  @override
  Future<BackendJobResult> waitForJob(
    String jobId, {
    Duration pollInterval = const Duration(milliseconds: 1500),
    void Function(BackendJob status)? onProgress,
    bool Function()? isCanceled,
  }) async {
    onProgress?.call(
      const BackendJob(
        id: 'job_1',
        status: BackendJobStatus.transcribing,
        type: 'transcript',
        progress: 50,
        downloadedBytes: 0,
        totalBytes: 0,
        speedBytesPerSecond: 0,
        error: null,
        transcript: null,
      ),
    );
    return const BackendJobResult(
      jobId: 'job_1',
      status: BackendJobStatus.completed,
      filename: 'transcript.txt',
      sizeBytes: 19,
      downloadUrl: '/download/transcript.txt',
      transcript: 'hello from whisper',
      segments: null,
      jsonFilename: null,
      jsonDownloadUrl: null,
      jsonSizeBytes: 0,
      error: null,
      expiresAt: null,
    );
  }
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  throw StateError('Timed out while waiting for the download');
}

class _ImageAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromBytes(
      <int>[1, 2, 3],
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['image/jpeg'],
      },
    );
  }
}
