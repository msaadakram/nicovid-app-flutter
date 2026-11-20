import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:ffmpeg_kit_flutter_new/statistics.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import '../models/download_item.dart';
import '../models/nico_video.dart';
import 'backend_niconico_service.dart';
import 'preferences_service.dart';
import '../models/transcript.dart';
import 'transcript_service.dart';

typedef DownloadProgressCallback = void Function(DownloadProgress progress);

enum DownloadType { video, audio }

/// A quality plus the kind of media the user picked in the download sheet.
class DownloadSelection {
  const DownloadSelection({
    required this.quality,
    required this.type,
  });

  final NicoQuality quality;
  final DownloadType type;

  bool get isAudio => type == DownloadType.audio;
}

class DownloadRequest {
  const DownloadRequest({
    required this.video,
    required this.quality,
    this.type = DownloadType.video,
    this.fileNameOverride,
    this.viaBackend = false,
  });

  final NicoVideoInfo video;
  final NicoQuality quality;
  final DownloadType type;
  final String? fileNameOverride;

  /// When true, the job is executed by the backend (api.downforge.me) and the
  /// resulting file is streamed to this device from the server.
  final bool viaBackend;
}

/// Downloads niconico streams to the device and keeps a persisted history.
class DownloadService extends ChangeNotifier {
  DownloadService({
    Dio? dio,
    String? baseDirectory,
    this.preferences,
    BackendNiconicoService? backendService,
    TranscriptService? transcriptService,
  })  : _dio = dio ?? Dio(),
        _baseDirectoryOverride = baseDirectory,
        _backend = backendService ?? BackendNiconicoService(),
        _transcriptService = transcriptService ?? TranscriptService();

  final Dio _dio;
  final String? _baseDirectoryOverride;
  final PreferencesService? preferences;
  final BackendNiconicoService _backend;
  final TranscriptService _transcriptService;

  final Map<String, _DownloadJob> _jobs = {};
  final List<DownloadItem> _history = [];
  bool _historyLoaded = false;

  List<DownloadProgress> get activeDownloads {
    final jobs = _jobs.values
        .where((job) =>
            job.progress.status != DownloadStatus.completed &&
            job.progress.status != DownloadStatus.failed &&
            job.progress.status != DownloadStatus.canceled)
        .toList();
    jobs.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return jobs.map((job) => job.progress).toList();
  }

  List<DownloadItem> get history => List.unmodifiable(_history);

  /// Progress for [jobId], including completed/failed jobs. Unlike
  /// [activeDownloads], this never drops a finished job, so detail screens can
  /// keep showing the final 100% state and transcript status.
  DownloadProgress? progressFor(String jobId) => _jobs[jobId]?.progress;

  /// True when a transcript for [videoId] already exists in the library.
  bool hasTranscript(String videoId) => _findTranscript(videoId) != null;

  Future<String> startDownload(
    DownloadRequest request, {
    DownloadProgressCallback? onProgress,
  }) async {
    final id = 'dl_${DateTime.now().microsecondsSinceEpoch}';
    final job = _DownloadJob(
      id: id,
      request: request,
      progress: DownloadProgress(
        id: id,
        title: request.video.title,
        receivedBytes: 0,
        totalBytes: 0,
        status: DownloadStatus.queued,
        videoId: request.video.id,
        thumbnailUrl: request.video.thumbnailUrl,
        isAudio: request.type == DownloadType.audio,
      ),
      startedAt: DateTime.now(),
      onProgress: onProgress,
    );
    _jobs[id] = job;
    unawaited(_run(job));
    return id;
  }

  /// Downloads the thumbnail image of a video and registers it in the history.
  Future<String> startThumbnailDownload(NicoVideoInfo video) async {
    final id = 'thumb_${DateTime.now().microsecondsSinceEpoch}';
    final job = _DownloadJob(
      id: id,
      request: DownloadRequest(
        video: video,
        quality: video.bestQuality ??
            const NicoQuality(id: 'thumb', label: 'Thumbnail'),
      ),
      progress: DownloadProgress(
        id: id,
        title: video.title,
        receivedBytes: 0,
        totalBytes: 0,
        status: DownloadStatus.queued,
        videoId: video.id,
        thumbnailUrl: video.thumbnailUrl,
      ),
      startedAt: DateTime.now(),
      runner: _runThumbnail,
      isThumbnail: true,
    );
    _jobs[id] = job;
    unawaited(_run(job));
    return id;
  }

  /// Writes a transcript file for a video and registers it in the history.
  Future<DownloadItem> saveTranscript(
    NicoVideoInfo video,
    TranscriptResult transcript,
  ) async {
    final directory = '${await _baseDirectory()}/transcripts';
    if (!await Directory(directory).exists()) {
      await Directory(directory).create(recursive: true);
    }

    final base = buildFileName(video.title, video.id, 'transcript')
        .replaceAll(RegExp(r'\.mp4$'), '');
    final extension = transcript.extension.isEmpty ? 'txt' : transcript.extension;
    final outputPath = '$directory/$base.$extension';

    await File(outputPath).writeAsString(
      TranscriptService.renderTranscript(transcript),
      flush: true,
    );

    final file = File(outputPath);
    final item = DownloadItem(
      id: 'subtitle_${DateTime.now().microsecondsSinceEpoch}',
      title: '${_baseNameOf(outputPath)} (${extension.toUpperCase()})',
      filePath: outputPath,
      type: MediaType.subtitle,
      sizeBytes: await file.length(),
      createdAt: DateTime.now(),
      durationSeconds: video.durationSeconds,
      sourceUrl: video.sourceUrl,
      videoId: video.id,
      qualityLabel: transcript.title,
    );
    _history.insert(0, item);
    await _persistHistory();
    notifyListeners();
    return item;
  }

  /// Save a plain-text transcript received from the backend (api.downforge.me).
  Future<DownloadItem> saveTranscriptText(
    NicoVideoInfo video,
    String text, {
    String qualityLabel = 'Transcript',
    String extension = 'txt',
  }) async {
    final directory = '${await _baseDirectory()}/transcripts';
    if (!await Directory(directory).exists()) {
      await Directory(directory).create(recursive: true);
    }
    final base = buildFileName(video.title, video.id, 'transcript')
        .replaceAll(RegExp(r'\.mp4$'), '');
    final outputPath = '$directory/$base.${extension.toLowerCase()}';
    await File(outputPath).writeAsString(text, flush: true);
    final file = File(outputPath);
    final item = DownloadItem(
      id: 'subtitle_${DateTime.now().microsecondsSinceEpoch}',
      title: '${_baseNameOf(outputPath)} (${extension.toUpperCase()})',
      filePath: outputPath,
      type: MediaType.subtitle,
      sizeBytes: await file.length(),
      createdAt: DateTime.now(),
      durationSeconds: video.durationSeconds,
      sourceUrl: video.sourceUrl,
      videoId: video.id,
      qualityLabel: qualityLabel,
    );
    _history.insert(0, item);
    await _persistHistory();
    notifyListeners();
    return item;
  }

  Future<void> cancelDownload(String jobId) async {
    final job = _jobs[jobId];
    if (job == null) return;
    job.cancelRequested = true;
    job.cancelToken?.cancel('canceled by user');
    await job.ffmpegSession?.cancel();
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.canceled,
        errorMessage: 'Download canceled',
      ),
    );
  }

  Future<void> pauseDownload(String jobId) async {
    final job = _jobs[jobId];
    if (job == null) return;
    if (job.progress.status != DownloadStatus.downloading) return;
    job.pauseRequested = true;
    job.cancelToken?.cancel('paused by user');
    await job.ffmpegSession?.cancel();
    _update(
      job,
      job.progress.copyWith(status: DownloadStatus.paused),
    );
  }

  Future<void> resumeDownload(String jobId) async {
    final job = _jobs[jobId];
    if (job == null) return;
    if (job.progress.status != DownloadStatus.paused) return;
    job.pauseRequested = false;
    job.cancelRequested = false;
    _update(
      job,
      job.progress.copyWith(status: DownloadStatus.downloading),
    );
    unawaited(_run(job));
  }

  Future<void> deleteDownload(String jobId) async {
    final job = _jobs.remove(jobId);
    if (job == null) return;
    job.cancelRequested = true;
    job.cancelToken?.cancel('deleted');
    await job.ffmpegSession?.cancel();
    final part = job.partFile;
    if (part != null && await part.exists()) {
      await part.delete();
    }
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _persistHistory();
  }

  Future<void> deleteFile(DownloadItem item) async {
    final file = File(item.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    final mp3 = File(_swapExtension(item.filePath, '.mp3'));
    if (await mp3.exists()) {
      await mp3.delete();
    }
    _history.removeWhere((entry) => entry.id == item.id);
    await _persistHistory();
  }

  Future<void> renameFile(DownloadItem item, String newName) async {
    final source = File(item.filePath);
    if (!await source.exists()) {
      throw Exception('File not found');
    }
    final sanitized = sanitizeFileName(newName);
    final targetPath = '${_directoryOf(item.filePath)}/$sanitized${_extensionOf(item.filePath)}';
    final target = File(targetPath);
    if (await target.exists()) {
      await target.delete();
    }
    await source.rename(targetPath);
    final index = _history.indexWhere((entry) => entry.id == item.id);
    if (index >= 0) {
      _history[index] = DownloadItem(
        id: _history[index].id,
        title: sanitized,
        filePath: targetPath,
        type: _history[index].type,
        sizeBytes: _history[index].sizeBytes,
        createdAt: _history[index].createdAt,
        durationSeconds: _history[index].durationSeconds,
        thumbnailPath: _history[index].thumbnailPath,
        sourceUrl: _history[index].sourceUrl,
        videoId: _history[index].videoId,
        qualityLabel: _history[index].qualityLabel,
      );
      await _persistHistory();
    }
  }

  Future<DownloadItem> extractAudio(DownloadItem videoItem) async {
    if (videoItem.type != MediaType.video) {
      throw Exception('Only video files can be converted to MP3');
    }
    final source = File(videoItem.filePath);
    if (!await source.exists()) {
      throw Exception('Video file is missing');
    }
    final outputPath =
        '${_directoryOf(videoItem.filePath)}/${_baseNameOf(videoItem.filePath)}_audio.mp3';
    final output = File(outputPath);
    if (await output.exists()) {
      await output.delete();
    }

    final session = await FFmpegKit.execute(
      '-i ${_escape(source.path)} -vn -acodec libmp3lame -q:a 2 ${_escape(output.path)}',
    );
    final returnCode = await session.getReturnCode();
    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getAllLogsAsString();
      throw Exception(_lastLogLine(logs));
    }

    final item = DownloadItem(
      id: 'audio_${DateTime.now().microsecondsSinceEpoch}',
      title: '${_baseNameOf(videoItem.filePath)} (MP3)',
      filePath: outputPath,
      type: MediaType.audio,
      sizeBytes: await output.length(),
      createdAt: DateTime.now(),
      durationSeconds: videoItem.durationSeconds,
      sourceUrl: videoItem.sourceUrl,
      videoId: videoItem.videoId,
      qualityLabel: 'MP3',
    );
    _history.insert(0, item);
    await _persistHistory();
    return item;
  }

  Future<String> saveToGallery(DownloadItem item) async {
    final file = File(item.filePath);
    if (!await file.exists()) {
      throw Exception('File is missing');
    }
    if (!await Gal.hasAccess(toAlbum: true)) {
      final granted = await Gal.requestAccess(toAlbum: true);
      if (!granted) {
        throw Exception('Gallery permission denied');
      }
    }
    switch (item.type) {
      case MediaType.video:
        await Gal.putVideo(item.filePath, album: 'NicoVid');
      case MediaType.image:
        await Gal.putImage(item.filePath, album: 'NicoVid');
      case MediaType.audio:
        throw UnsupportedError(
          'MP3 files cannot be exported to the gallery on Android',
        );
      case MediaType.subtitle:
        throw UnsupportedError(
          'Transcript files cannot be exported to the gallery',
        );
    }
    return item.filePath;
  }

  Future<void> loadHistory() async {
    if (_historyLoaded) return;
    _historyLoaded = true;
    try {
      final file = File('${await _baseDirectory()}/history.json');
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      _history
        ..clear()
        ..addAll(decoded.map((entry) =>
            DownloadItem.fromJson(entry as Map<String, dynamic>)));
    } catch (_) {
      _history.clear();
    }
  }

  Future<void> _run(_DownloadJob job) async {
    final request = job.request;
    try {
      if (request.viaBackend) {
        await _runViaBackend(job);
        return;
      }

      final runner = job.runner;
      if (runner != null) {
        await runner(job);
        return;
      }

      final directory = await _baseDirectory();
      if (!await Directory(directory).exists()) {
        await Directory(directory).create(recursive: true);
      }
      final title = request.fileNameOverride ?? request.video.title;
      final fileName = buildFileName(
        title,
        request.video.id,
        request.quality.id,
      );
      final outputPath = '$directory/$fileName';
      job.outputPath = outputPath;
      job.partFile = File('$outputPath.part');
      _update(job, job.progress.copyWith(fileName: _fileNameWithExtension(outputPath)));

      final url = request.quality.videoUrl;
      final audioUrl = request.quality.audioUrl;

      if (request.type == DownloadType.audio &&
          audioUrl != null &&
          audioUrl.isNotEmpty) {
        final audioPath = _swapExtension(outputPath, '.mp3');
        await _runAudioOnly(job, audioUrl, audioPath);
        final audioFile = File(audioPath);
        if (!await audioFile.exists() || await audioFile.length() == 0) {
          throw Exception('The audio file is empty');
        }
        final audioSize = await audioFile.length();
        final item = DownloadItem(
          id: 'audio_${DateTime.now().microsecondsSinceEpoch}',
          title: '${_baseNameOf(audioPath)} (MP3)',
          filePath: audioPath,
          type: MediaType.audio,
          sizeBytes: audioSize,
          createdAt: DateTime.now(),
          durationSeconds: request.video.durationSeconds,
          sourceUrl: request.video.sourceUrl,
          videoId: request.video.id,
          qualityLabel: 'MP3',
        );
        _history.insert(0, item);
        await _persistHistory();
        _update(
          job,
          job.progress.copyWith(
            status: DownloadStatus.completed,
            receivedBytes: audioSize,
            totalBytes: audioSize,
          ),
        );
        return;
      }

      if (url == null || url.isEmpty) {
        throw Exception('No stream is available for this quality');
      }

      if (_isPlaylist(url)) {
        await _runWithFfmpeg(job, url, outputPath);
      } else {
        await _runWithHttp(job, url, outputPath);
      }

      final output = File(outputPath);
      if (!await output.exists() || await output.length() == 0) {
        throw Exception('The downloaded file is empty');
      }
      final size = await output.length();

      if (request.type == DownloadType.audio) {
        final audioPath = _swapExtension(outputPath, '.mp3');
        await _extractAudioFile(outputPath, audioPath);
        final audioFile = File(audioPath);
        if (await audioFile.exists()) {
          await output.delete();
          final item = DownloadItem(
            id: 'audio_${DateTime.now().microsecondsSinceEpoch}',
            title: '${_baseNameOf(outputPath)} (MP3)',
            filePath: audioPath,
            type: MediaType.audio,
            sizeBytes: await audioFile.length(),
            createdAt: DateTime.now(),
            durationSeconds: request.video.durationSeconds,
            sourceUrl: request.video.sourceUrl,
            videoId: request.video.id,
            qualityLabel: 'MP3',
          );
          _history.insert(0, item);
          await _persistHistory();
          _update(
            job,
            job.progress.copyWith(
              status: DownloadStatus.completed,
              receivedBytes: item.sizeBytes,
              totalBytes: item.sizeBytes,
            ),
          );
          return;
        }
      }

      final item = DownloadItem(
        id: 'item_${DateTime.now().microsecondsSinceEpoch}',
        title: _baseNameOf(outputPath),
        filePath: outputPath,
        type: MediaType.video,
        sizeBytes: size,
        createdAt: DateTime.now(),
        durationSeconds: request.video.durationSeconds,
        sourceUrl: request.video.sourceUrl,
        videoId: request.video.id,
        qualityLabel: request.quality.label,
      );
      _history.insert(0, item);
      await _persistHistory();
      _update(
        job,
        job.progress.copyWith(
          status: DownloadStatus.completed,
          receivedBytes: size,
          totalBytes: size,
        ),
      );
    } on DioException catch (error) {
      if (job.cancelRequested || job.pauseRequested) return;
      _fail(job, _dioMessage(error));
    } catch (error) {
      if (job.cancelRequested || job.pauseRequested) return;
      _fail(job, error.toString().replaceFirst('Exception: ', ''));
    }
  }


  /// Downloads via the backend job queue (api.downforge.me) and streams the
  /// finished file back to this device. The server downloads, muxes and
  /// serves the file with HTTP Range support; files auto-expire on the
  /// server (default ~60 minutes).
  Future<void> _runViaBackend(_DownloadJob job) async {
    final request = job.request;
    final service = _backend;

    final directory = await _baseDirectory();
    if (!await Directory(directory).exists()) {
      await Directory(directory).create(recursive: true);
    }
    final title = request.fileNameOverride ?? request.video.title;
    var fileName = buildFileName(title, request.video.id, request.quality.id);
    if (request.type != DownloadType.video) {
      final audioFormat = (preferences?.audioFormat ?? 'mp3').toLowerCase();
      fileName = _swapExtension(fileName, '.$audioFormat');
    }
    final outputPath = '$directory/$fileName';
    final output = File(outputPath);
    final partFile = File('$outputPath.part');
    job.outputPath = outputPath;
    job.partFile = partFile;
    _update(job, job.progress.copyWith(fileName: _fileNameWithExtension(outputPath)));

    final url = request.video.sourceUrl;
    if (url.trim().isEmpty) {
      throw Exception('No source URL for the backend job');
    }

    void onBackendProgress(BackendJob status) {
      // The backend reports a percentage (0–100) plus optional byte counters.
      // Never write the percentage into receivedBytes/totalBytes: the UI would
      // render it as "54 B of 100 B". Keep it in serverProgress instead.
      _update(
        job,
        job.progress.copyWith(
          status: DownloadStatus.processing,
          receivedBytes: 0,
          totalBytes: 0,
          speedBytesPerSecond: 0,
          serverProcessing: true,
          serverProgress: status.progress.clamp(0, 100).toDouble(),
          serverReceivedBytes: status.downloadedBytes,
          serverTotalBytes: status.totalBytes,
        ),
      );
    }

    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.processing,
        receivedBytes: 0,
        totalBytes: 0,
        serverProcessing: true,
        serverProgress: 0,
        serverReceivedBytes: 0,
        serverTotalBytes: 0,
      ),
    );

    String backendJobId;
    if (request.type == DownloadType.audio) {
      backendJobId = await service.startAudioDownload(
        url,
        format: preferences?.audioFormat ?? 'mp3',
        quality:
            int.tryParse(preferences?.audioQuality ?? '192') ?? 192,
      );
    } else {
      backendJobId = await service.startVideoDownload(
        url,
        quality: request.quality.id,
      );
    }

    final result = await service.waitForJob(
      backendJobId,
      onProgress: onBackendProgress,
      isCanceled: () => job.cancelRequested || job.pauseRequested,
    );

    final downloadPath = result.downloadUrl;
    if (downloadPath == null || downloadPath.isEmpty) {
      throw Exception('The server did not return a download link');
    }

    final expectedSize = result.sizeBytes > 0 ? result.sizeBytes : 0;
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.downloading,
        receivedBytes: 0,
        totalBytes: expectedSize,
        speedBytesPerSecond: 0,
        serverProcessing: false,
      ),
    );

    final dio = Dio();
    final cancelToken = CancelToken();
    job.cancelToken = cancelToken;
    await dio.download(
      service.absoluteUrl(downloadPath),
      partFile.path,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        final speed = job.speedFor(received);
        _update(
          job,
          job.progress.copyWith(
            status: DownloadStatus.downloading,
            receivedBytes: received,
            totalBytes: total > 0
                ? total
                : (expectedSize > 0
                    ? expectedSize
                    : (received > 0 ? received : 1)),
            speedBytesPerSecond: speed,
          ),
        );
      },
    );

    if (job.cancelRequested || job.pauseRequested) {
      final part = File(partFile.path);
      if (await part.exists()) {
        try {
          await part.delete();
        } catch (_) {}
      }
      return;
    }

    if (await partFile.exists()) {
      await partFile.rename(output.path);
    }
    if (!await output.exists() || await output.length() == 0) {
      throw Exception('The downloaded file is empty');
    }
    final size = await output.length();

    final item = DownloadItem(
      id: request.type == DownloadType.audio
          ? 'audio_${DateTime.now().microsecondsSinceEpoch}'
          : 'item_${DateTime.now().microsecondsSinceEpoch}',
      title: request.type == DownloadType.audio
          ? '${_baseNameOf(outputPath)} (MP3)'
          : _baseNameOf(outputPath),
      filePath: outputPath,
      type: request.type == DownloadType.audio
          ? MediaType.audio
          : MediaType.video,
      sizeBytes: size,
      createdAt: DateTime.now(),
      durationSeconds: request.video.durationSeconds,
      sourceUrl: request.video.sourceUrl,
      videoId: request.video.id,
      qualityLabel:
          request.type == DownloadType.audio ? 'MP3' : request.quality.label,
    );
    _history.insert(0, item);
    await _persistHistory();
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.completed,
        receivedBytes: size,
        totalBytes: size,
      ),
    );
  }

  Future<void> _runThumbnail(_DownloadJob job) async {
    final video = job.request.video;
    final url = video.thumbnailUrl;
    if (url.isEmpty) {
      throw Exception('No thumbnail is available for this video');
    }

    final directory = '${await _baseDirectory()}/thumbnails';
    if (!await Directory(directory).exists()) {
      await Directory(directory).create(recursive: true);
    }

    final response = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: const <String, String>{
          'Referer': 'https://www.nicovideo.jp/',
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
        },
      ),
    );

    final bytes = response.data ?? const <int>[];
    if (bytes.isEmpty) {
      throw Exception('The thumbnail is empty');
    }

    final contentType = response.headers.value(Headers.contentTypeHeader) ?? '';
    final extension = _extensionForContentType(contentType);
    final base = buildFileName(video.title, video.id, 'thumb')
        .replaceAll(RegExp(r'\.mp4$'), '');
    final outputPath = '$directory/$base.$extension';

    final file = File(outputPath);
    await file.writeAsBytes(bytes, flush: true);
    final size = bytes.length;

    final item = DownloadItem(
      id: 'image_${DateTime.now().microsecondsSinceEpoch}',
      title: '${_baseNameOf(outputPath)} (Thumbnail)',
      filePath: outputPath,
      type: MediaType.image,
      sizeBytes: size,
      createdAt: DateTime.now(),
      sourceUrl: video.sourceUrl,
      videoId: video.id,
      qualityLabel: extension.toUpperCase(),
    );
    _history.insert(0, item);
    await _persistHistory();

    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.completed,
        receivedBytes: size,
        totalBytes: size,
      ),
    );
  }

  Future<void> _runAudioOnly(
    _DownloadJob job,
    String audioUrl,
    String outputPath,
  ) async {
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.processing,
        serverProcessing: false,
        serverReceivedBytes: 0,
        serverTotalBytes: 0,
      ),
    );

    final header = 'Referer: https://www.nicovideo.jp/\r\n'
        'User-Agent: Mozilla/5.0\r\n';

    if (_isPlaylist(audioUrl)) {
      final session = await FFmpegKit.executeWithArgumentsAsync(
        <String>[
          '-headers',
          header,
          '-i',
          audioUrl,
          '-vn',
          '-acodec',
          'libmp3lame',
          '-q:a',
          '2',
          '-y',
          outputPath,
        ],
        (FFmpegSession completed) async {},
        (log) {},
        (Statistics statistics) {
          final size = statistics.getSize();
          _update(
            job,
            job.progress.copyWith(
              status: DownloadStatus.processing,
              receivedBytes: 0,
              totalBytes: 0,
              serverProcessing: false,
              serverReceivedBytes: size,
              serverTotalBytes: 0,
              speedBytesPerSecond: statistics.getSpeed() * 1000,
            ),
          );
        },
      );
      job.ffmpegSession = session;
      final returnCode = await session.getReturnCode();
      if (!ReturnCode.isSuccess(returnCode)) {
        final logs = await session.getAllLogsAsString();
        throw Exception(_lastLogLine(logs));
      }
      return;
    }

    final tempPath = '$outputPath.source';
    await _runWithHttp(job, audioUrl, tempPath);
    await _extractAudioFile(tempPath, outputPath);
    final temp = File(tempPath);
    if (await temp.exists()) {
      await temp.delete();
    }
  }

  static String _extensionForContentType(String contentType) {
    final lower = contentType.toLowerCase();
    if (lower.contains('webp')) return 'webp';
    if (lower.contains('png')) return 'png';
    return 'jpg';
  }

  Future<void> _runWithHttp(
    _DownloadJob job,
    String url,
    String outputPath,
  ) async {
    final partFile = File('$outputPath.part');
    final existing = await partFile.exists() ? await partFile.length() : 0;
    final cancelToken = CancelToken();
    job.cancelToken = cancelToken;

    final headers = <String, dynamic>{
      'Referer': 'https://www.nicovideo.jp/',
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
    };
    if (existing > 0) {
      headers['Range'] = 'bytes=$existing-';
    }

    final response = await _dio.get<ResponseBody>(
      url,
      options: Options(
        responseType: ResponseType.stream,
        headers: headers,
        followRedirects: true,
      ),
      cancelToken: cancelToken,
    );

    final body = response.data;
    if (body == null) {
      throw Exception('The server returned an empty response');
    }
    final contentLength = int.tryParse(
          response.headers.value(Headers.contentLengthHeader) ?? '',
        ) ??
        0;
    final total = existing + contentLength;
    final sink = partFile.openWrite(
      mode: existing > 0 ? FileMode.append : FileMode.write,
    );
    var received = existing;
    var lastEmit = DateTime.now();

    try {
      await for (final chunk in body.stream) {
        sink.add(chunk);
        received += chunk.length;
        final now = DateTime.now();
        if (now.difference(lastEmit).inMilliseconds >= 200 ||
            received == total) {
          final speed = job.speedFor(received);
          _update(
            job,
            job.progress.copyWith(
              status: DownloadStatus.downloading,
              receivedBytes: received,
              totalBytes: total,
              speedBytesPerSecond: speed,
            ),
          );
          lastEmit = now;
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    if (job.cancelRequested || job.pauseRequested) return;
    await partFile.rename(outputPath);
  }

  Future<void> _runWithFfmpeg(
    _DownloadJob job,
    String url,
    String outputPath,
  ) async {
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.processing,
        serverProcessing: false,
        serverReceivedBytes: 0,
        serverTotalBytes: 0,
      ),
    );
    final audioUrl = job.request.quality.audioUrl;
    final header = 'Referer: https://www.nicovideo.jp/\r\n'
        'User-Agent: Mozilla/5.0\r\n';

    final arguments = <String>[];
    arguments.addAll(['-headers', header]);
    arguments.addAll(['-i', url]);
    if (audioUrl != null && audioUrl.isNotEmpty && audioUrl != url) {
      arguments.addAll(['-headers', header]);
      arguments.addAll(['-i', audioUrl]);
      arguments.addAll(['-map', '0:v:0', '-map', '1:a:0']);
    }
    arguments.addAll(['-c', 'copy', '-y', outputPath]);

    final completer = Completer<void>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      arguments,
      (FFmpegSession completedSession) async {
        final returnCode = await completedSession.getReturnCode();
        if (!completer.isCompleted) {
          if (ReturnCode.isSuccess(returnCode)) {
            completer.complete();
          } else if (ReturnCode.isCancel(returnCode)) {
            completer.completeError(Exception('canceled'));
          } else {
            final logs = await completedSession.getAllLogsAsString();
            completer.completeError(Exception(_lastLogLine(logs)));
          }
        }
      },
      (log) {},
      (Statistics statistics) {
        final size = statistics.getSize();
        _update(
          job,
          job.progress.copyWith(
            status: DownloadStatus.processing,
            receivedBytes: 0,
            totalBytes: 0,
            serverProcessing: false,
            serverReceivedBytes: size,
            serverTotalBytes: 0,
            speedBytesPerSecond: statistics.getSpeed() * 1000,
          ),
        );
      },
    );
    job.ffmpegSession = session;
    await completer.future;
  }

  Future<void> _extractAudioFile(String inputPath, String outputPath) async {
    final session = await FFmpegKit.execute(
      '-i ${_escape(inputPath)} -vn -acodec libmp3lame -q:a 2 -y ${_escape(outputPath)}',
    );
    final returnCode = await session.getReturnCode();
    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getAllLogsAsString();
      throw Exception(_lastLogLine(logs));
    }
  }

  void _fail(_DownloadJob job, String message) {
    final part = job.partFile;
    if (part != null && part.existsSync()) {
      part.deleteSync();
    }
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.failed,
        errorMessage: message,
      ),
    );
  }

  void _update(_DownloadJob job, DownloadProgress progress) {
    job.progress = progress;
    job.onProgress?.call(progress);
    notifyListeners();
    if (progress.status == DownloadStatus.completed) {
      _maybeAutoTranscribe(job);
    }
  }

  // ── transcripts ──────────────────────────────────────────────
  // Transcripts are generated by the backend (Whisper via Groq). They run
  // automatically after a successful save unless the user turns that off in
  // Settings; the download screen also exposes a manual retry button.

  DownloadItem? _findTranscript(String videoId) {
    for (final item in _history) {
      if (item.type == MediaType.subtitle && item.videoId == videoId) {
        return item;
      }
    }
    return null;
  }

  /// Transcribe [video] on demand (used by the Transcripts tab). Returns an
  /// existing transcript when one is already in the library.
  Future<DownloadItem> transcribeVideo(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    final existing = _findTranscript(video.id);
    if (existing != null) return existing;
    return _transcribeVideo(video, onProgress: onProgress);
  }

  /// Retry/start transcription for a download job from the progress screen.
  Future<void> transcribeJob(String jobId) async {
    final job = _jobs[jobId];
    if (job == null) return;
    if (job.progress.transcriptState == TranscriptState.queued ||
        job.progress.transcriptState == TranscriptState.generating) {
      return;
    }
    job.transcriptStarted = false;
    await _runJobTranscript(job);
  }

  void _maybeAutoTranscribe(_DownloadJob job) {
    if (job.isThumbnail || job.transcriptStarted) return;
    if (!(preferences?.autoTranscribe ?? true)) return;
    job.transcriptStarted = true;
    unawaited(_runJobTranscript(job));
  }

  Future<void> _runJobTranscript(_DownloadJob job) async {
    if (job.progress.transcriptState == TranscriptState.queued ||
        job.progress.transcriptState == TranscriptState.generating) {
      return;
    }
    job.transcriptStarted = true;
    final video = job.request.video;

    final existing = _findTranscript(video.id);
    if (existing != null) {
      _setTranscript(job, TranscriptState.ready, itemId: existing.id);
      return;
    }

    _setTranscript(job, TranscriptState.generating, progress: 0);
    try {
      final item = await _transcribeVideo(
        video,
        onProgress: (value) => _setTranscript(
          job,
          TranscriptState.generating,
          progress: value,
        ),
      );
      _setTranscript(
        job,
        TranscriptState.ready,
        progress: 1,
        itemId: item.id,
      );
    } catch (error) {
      _setTranscript(
        job,
        TranscriptState.failed,
        error: _transcriptError(error),
      );
    }
  }

  void _setTranscript(
    _DownloadJob job,
    TranscriptState state, {
    double? progress,
    String? itemId,
    String? error,
  }) {
    _update(
      job,
      job.progress.copyWith(
        transcriptState: state,
        transcriptProgress: progress ?? job.progress.transcriptProgress,
        transcriptItemId: itemId ?? job.progress.transcriptItemId,
        transcriptError: error ?? '',
      ),
    );
  }

  Future<DownloadItem> _transcribeVideo(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    final existing = _findTranscript(video.id);
    if (existing != null) return existing;

    final backend = _backend;
    Object? backendError;
    try {
      final jobId = await backend.startTranscription(
        video.sourceUrl,
        language: preferences?.transcriptLanguage ?? 'ja',
        format: 'txt',
      );
      final result = await backend.waitForJob(
        jobId,
        onProgress: (status) => onProgress
            ?.call((status.progress / 100).clamp(0.0, 1.0)),
      );
      final text = result.transcript?.trim() ?? '';
      if (text.isEmpty) {
        throw Exception('The server returned an empty transcript');
      }
      return await saveTranscriptText(
        video,
        text,
        qualityLabel: 'Transcript (Whisper)',
      );
    } catch (error) {
      backendError = error;
    }

    // Backend unavailable/failed — try the on-device timed text/comment track.
    // A metadata-only fallback is not a real transcript, so it is rejected.
    try {
      final transcript = await _transcriptService.buildTranscript(video);
      if (transcript.source == TranscriptSource.metadata) {
        throw Exception('No captions are available for this video');
      }
      return await saveTranscript(video, transcript);
    } catch (_) {
      throw Exception(_transcriptError(backendError));
    }
  }

  static String _transcriptError(Object? error) {
    final raw = error?.toString().replaceFirst('Exception: ', '').trim() ?? '';
    if (raw.isEmpty) return 'Could not generate the transcript.';
    return raw;
  }

  Future<void> _persistHistory() async {
    try {
      final directory = await _baseDirectory();
      if (!await Directory(directory).exists()) {
        await Directory(directory).create(recursive: true);
      }
      final file = File('$directory/history.json');
      await file.writeAsString(
        jsonEncode(_history.map((item) => item.toJson()).toList()),
      );
    } catch (_) {
      return;
    }
  }

  Future<String> _baseDirectory() async {
    final override = _baseDirectoryOverride;
    if (override != null) return override;
    final root = await getApplicationDocumentsDirectory();
    return '${root.path}/NicoVid';
  }

  static bool _isPlaylist(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') || lower.contains('manifest');
  }

  static String _dioMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The connection timed out';
      case DioExceptionType.badResponse:
        return 'Server error (${error.response?.statusCode ?? 'unknown'})';
      case DioExceptionType.cancel:
        return 'Download canceled';
      default:
        return 'Network error while downloading';
    }
  }

  static String _lastLogLine(String? logs) {
    if (logs == null || logs.trim().isEmpty) return 'Processing failed';
    final lines = logs
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return 'Processing failed';
    return lines.last;
  }

  static String _escape(String path) => path.replaceAll("'", r"'\''");
}

class _DownloadJob {
  _DownloadJob({
    required this.id,
    required this.request,
    required this.progress,
    required this.startedAt,
    this.onProgress,
    this.runner,
    this.isThumbnail = false,
  });

  final String id;
  final DownloadRequest request;
  final DateTime startedAt;
  final DownloadProgressCallback? onProgress;
  final bool isThumbnail;

  /// Custom worker used by jobs that do not download a media stream.
  final Future<void> Function(_DownloadJob job)? runner;

  DownloadProgress progress;
  CancelToken? cancelToken;
  FFmpegSession? ffmpegSession;
  File? partFile;
  String? outputPath;
  bool cancelRequested = false;
  bool pauseRequested = false;
  bool transcriptStarted = false;

  /// Sliding window of (timestamp, bytesReceived) samples used to estimate
  /// the *current* download speed instead of an since-start average.
  final List<_SpeedSample> _samples = <_SpeedSample>[];

  /// Records a byte sample and returns bytes/sec over the recent window.
  double speedFor(int bytesNow) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _samples.add(_SpeedSample(now, bytesNow));
    // keep ~3 seconds of history
    while (_samples.length > 2 &&
        now - _samples.first.timeMillis > 3000) {
      _samples.removeAt(0);
    }
    final first = _samples.first;
    final last = _samples.last;
    final seconds = (last.timeMillis - first.timeMillis) / 1000;
    final bytes = last.bytesReceived - first.bytesReceived;
    return seconds <= 0 ? 0 : bytes / seconds;
  }
}

class _SpeedSample {
  const _SpeedSample(this.timeMillis, this.bytesReceived);
  final int timeMillis;
  final int bytesReceived;
}

/// Builds a safe file name for a downloaded video.
String buildFileName(String title, String videoId, String qualityId) {
  final safeTitle = sanitizeFileName(title);
  final safeQuality = sanitizeFileName(qualityId);
  final name = '${safeTitle}_${videoId}_$safeQuality';
  return '$name.mp4';
}

/// Removes characters that are not allowed in file names.
String sanitizeFileName(String name) {
  final cleaned = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleaned.isEmpty) return 'nicovideo';
  return cleaned.length > 80 ? cleaned.substring(0, 80).trim() : cleaned;
}

/// Formats a byte count for display.
String formatFileSize(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  var size = bytes.toDouble();
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}

/// Formats a duration in seconds as mm:ss.
String formatDuration(int seconds) {
  final duration = Duration(seconds: seconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final secs = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$minutes:$secs';
  return '$minutes:$secs';
}

String _directoryOf(String path) {
  final index = path.lastIndexOf('/');
  return index <= 0 ? path : path.substring(0, index);
}

/// File name including its extension (e.g. `clip_sm9_720.mp4`).
String _fileNameWithExtension(String path) => path.split('/').last;

String _baseNameOf(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

String _extensionOf(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot);
}

String _swapExtension(String path, String extension) {
  final base = _baseNameOf(path);
  return '${_directoryOf(path)}/$base$extension';
}
