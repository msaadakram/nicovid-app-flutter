import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:ffmpeg_kit_flutter_new/statistics.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import '../models/download_item.dart';
import '../models/media_platform.dart';
import '../models/nico_video.dart';
import 'backend_niconico_service.dart';
import 'ffmpeg_command.dart';
import 'notification_service.dart';
import 'preferences_service.dart';
import '../models/transcript.dart';
import '../core/app_strings.dart';
import 'transcript_service.dart';
import 'ytdlp_service.dart';

typedef DownloadProgressCallback = void Function(DownloadProgress progress);

enum DownloadType { video, audio }

/// A quality plus the kind of media the user picked in the download sheet.
class DownloadSelection {
  const DownloadSelection({required this.quality, required this.type});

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

/// On-device download engine: HTTP/FFmpeg transfers, on-device yt-dlp
/// metadata, and the backend only for Whisper transcripts when no caption
/// track exists locally.
class DownloadService extends ChangeNotifier {
  DownloadService({
    Dio? dio,
    String? baseDirectory,
    this.preferences,
    BackendNiconicoService? backendService,
    YtdlpService? ytdlpService,
    this.notifications,
  }) : _dio = dio ?? Dio(),
       _baseDirectoryOverride = baseDirectory,
       _backend = backendService ?? BackendNiconicoService(),
       _ytdlp = ytdlpService ?? YtdlpService();

  final Dio _dio;
  final String? _baseDirectoryOverride;
  final PreferencesService? preferences;
  final BackendNiconicoService _backend;
  final YtdlpService _ytdlp;

  /// Optional device notification hook (live progress + completion). Null in
  /// tests and on platforms without notifications.
  final NotificationService? notifications;

  String get _audioFormat =>
      (preferences?.audioFormat ?? 'mp3').trim().toLowerCase();

  int get _audioKbps => int.tryParse(preferences?.audioQuality ?? '192') ?? 192;

  final Map<String, _DownloadJob> _jobs = {};
  final List<DownloadItem> _history = [];
  bool _historyLoaded = false;
  Future<void>? _historyLoading;

  /// Serializes writes to history.json. Two downloads finishing at the same
  /// time used to write the file concurrently, which could leave a truncated
  /// JSON file and make every saved item disappear on the next launch.
  Future<void>? _historyWrite;

  List<DownloadProgress> get activeDownloads {
    final jobs = _jobs.values
        .where(
          (job) =>
              job.progress.status != DownloadStatus.completed &&
              job.progress.status != DownloadStatus.failed &&
              job.progress.status != DownloadStatus.canceled,
        )
        .toList();
    jobs.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return jobs.map((job) => job.progress).toList();
  }

  List<DownloadItem> get history => List.unmodifiable(_history);

  /// Progress for [jobId], including completed/failed jobs. Unlike
  /// [activeDownloads], this never drops a finished job, so detail screens can
  /// keep showing the final 100% state and transcript status.
  DownloadProgress? progressFor(String jobId) => _jobs[jobId]?.progress;

  /// The video behind a job, so a screen can offer an explicit transcription
  /// after the save completes.
  NicoVideoInfo? videoForJob(String jobId) => _jobs[jobId]?.request.video;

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
    final notifier = notifications;
    if (notifier != null) unawaited(notifier.ensurePermission());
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
        quality:
            video.bestQuality ??
            NicoQuality(id: 'thumb', label: AppStrings.thumbnailLabel),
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
    await _ensureDirectory(directory);

    final base = buildFileName(
      video.title,
      video.id,
      'transcript',
    ).replaceAll(RegExp(r'\.mp4$'), '');
    final extension = transcript.extension.isEmpty
        ? 'txt'
        : transcript.extension;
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
    String? qualityLabel,
    String extension = 'txt',
  }) async {
    final label = qualityLabel ?? AppStrings.transcriptQualityLabel;
    final directory = '${await _baseDirectory()}/transcripts';
    await _ensureDirectory(directory);
    final base = buildFileName(
      video.title,
      video.id,
      'transcript',
    ).replaceAll(RegExp(r'\.mp4$'), '');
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
      qualityLabel: label,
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
    await _discardFfmpegPart(job);
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.canceled,
        errorMessage: AppStrings.downloadCanceled,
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
    await _discardFfmpegPart(job);
    _update(job, job.progress.copyWith(status: DownloadStatus.paused));
  }

  Future<void> resumeDownload(String jobId) async {
    final job = _jobs[jobId];
    if (job == null) return;
    if (job.progress.status != DownloadStatus.paused) return;
    job.pauseRequested = false;
    job.cancelRequested = false;
    _update(job, job.progress.copyWith(status: DownloadStatus.downloading));
    unawaited(_run(job));
  }

  /// FFmpeg cannot resume a partial mux/encode, unlike HTTP downloads. Remove
  /// its `.part` on cancel/pause so a later retry never renames broken data.
  Future<void> _discardFfmpegPart(_DownloadJob job) async {
    if (!job.ffmpegOutput) return;
    final part = job.partFile;
    if (part != null && await part.exists()) {
      try {
        await part.delete();
      } catch (_) {}
    }
    job.partFile = null;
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
    final derivedBase =
        '${_directoryOf(item.filePath)}/${_baseNameOf(item.filePath)}_audio';
    for (final format in AudioOutputFormat.supported) {
      final derived = File('$derivedBase${format.extension}');
      if (await derived.exists()) {
        await derived.delete();
      }
    }
    _history.removeWhere((entry) => entry.id == item.id);
    await _persistHistory();
  }

  Future<void> renameFile(DownloadItem item, String newName) async {
    final source = File(item.filePath);
    if (!await source.exists()) {
      throw Exception(AppStrings.fileNotFound);
    }
    final sanitized = sanitizeFileName(newName);
    final targetPath =
        '${_directoryOf(item.filePath)}/$sanitized${_extensionOf(item.filePath)}';
    final target = File(targetPath);
    if (target.path == source.path) return;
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
      throw Exception(AppStrings.onlyVideoToMp3);
    }
    final source = File(videoItem.filePath);
    if (!await source.exists()) {
      throw Exception(AppStrings.videoFileMissing);
    }
    final format = AudioOutputFormat.byId(_audioFormat);
    final outputPath =
        '${_directoryOf(videoItem.filePath)}/${_baseNameOf(videoItem.filePath)}_audio${format.extension}';
    final output = File(outputPath);
    if (await output.exists()) {
      await output.delete();
    }

    final session = await FFmpegKit.executeWithArguments(
      FfmpegCommand.extractAudio(
        inputPath: source.path,
        outputPath: output.path,
        format: format.id,
        kbps: _audioKbps,
      ),
    );
    final returnCode = await session.getReturnCode();
    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getAllLogsAsString();
      throw Exception(_lastLogLine(logs));
    }

    final item = DownloadItem(
      id: 'audio_${DateTime.now().microsecondsSinceEpoch}',
      title: '${_baseNameOf(videoItem.filePath)} (${format.id.toUpperCase()})',
      filePath: outputPath,
      type: MediaType.audio,
      sizeBytes: await output.length(),
      createdAt: DateTime.now(),
      durationSeconds: videoItem.durationSeconds,
      sourceUrl: videoItem.sourceUrl,
      videoId: videoItem.videoId,
      qualityLabel: format.id.toUpperCase(),
    );
    _history.insert(0, item);
    await _persistHistory();
    return item;
  }

  Future<String> saveToGallery(DownloadItem item) async {
    final file = File(item.filePath);
    if (!await file.exists()) {
      throw Exception(AppStrings.fileMissing);
    }
    if (!await Gal.hasAccess(toAlbum: true)) {
      final granted = await Gal.requestAccess(toAlbum: true);
      if (!granted) {
        throw Exception(AppStrings.galleryPermissionDenied);
      }
    }
    switch (item.type) {
      case MediaType.video:
        await Gal.putVideo(item.filePath, album: 'NicoVid');
      case MediaType.image:
        await Gal.putImage(item.filePath, album: 'NicoVid');
      case MediaType.audio:
        throw Exception(AppStrings.mp3GalleryUnsupported);
      case MediaType.subtitle:
        throw Exception(AppStrings.transcriptGalleryUnsupported);
    }
    return item.filePath;
  }

  /// Concurrent callers share the same in-flight read. A completion that
  /// starts during startup must not race a second history load.
  Future<void> loadHistory() {
    final pending = _historyLoading;
    if (pending != null) return pending;
    if (_historyLoaded) return Future<void>.value();
    final loading = _readHistory();
    _historyLoading = loading;
    return loading;
  }

  Future<void> _readHistory() async {
    _historyLoaded = true;
    try {
      await _loadHistoryFromDisk();
    } finally {
      _historyLoading = null;
    }
  }

  Future<void> _loadHistoryFromDisk() async {
    final directory = await _baseDirectory();
    // Prefer the main file, but fall back to the last good backup when a write
    // was interrupted (app killed mid-write, storage full, etc.).
    for (final name in const <String>['history.json', 'history.json.bak']) {
      try {
        final file = File('$directory/$name');
        if (!await file.exists()) continue;
        final decoded = jsonDecode(await file.readAsString()) as List<dynamic>;
        final loaded = decoded
            .map(
              (entry) => DownloadItem.fromJson(entry as Map<String, dynamic>),
            )
            .toList();
        // Never discard items that were added to this service before the load
        // finished (e.g. a download that completed during app startup).
        final loadedIds = loaded.map((item) => item.id).toSet();
        _history.removeWhere((item) => loadedIds.contains(item.id));
        _history.insertAll(0, loaded);
        _history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
        return;
      } catch (_) {
        // Try the backup file next.
      }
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
      await _ensureDirectory(directory);
      final title = request.fileNameOverride ?? request.video.title;
      final fileName = buildFileName(
        title,
        request.video.id,
        request.quality.id,
      );
      final outputPath = '$directory/$fileName';
      job.outputPath = outputPath;
      job.partFile = File('$outputPath.part');
      _update(
        job,
        job.progress.copyWith(fileName: _fileNameWithExtension(outputPath)),
      );

      final url = request.quality.videoUrl;
      final audioUrl = request.quality.audioUrl;

      if (request.type == DownloadType.audio &&
          audioUrl != null &&
          audioUrl.isNotEmpty) {
        final audioPath = FfmpegCommand.audioPathFor(outputPath, _audioFormat);
        await _runAudioOnly(job, audioUrl, audioPath);
        final audioFile = File(audioPath);
        if (!await audioFile.exists() || await audioFile.length() == 0) {
          throw Exception(AppStrings.audioFileEmpty);
        }
        final audioSize = await audioFile.length();
        job.outputPath = audioPath;
        await _registerCompletedFile(
          job,
          filePath: audioPath,
          type: MediaType.audio,
          title: '${_baseNameOf(audioPath)} (${_audioFormat.toUpperCase()})',
          qualityLabel: _audioFormat.toUpperCase(),
        );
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
        throw Exception(AppStrings.noStreamForQuality);
      }

      final hasSeparateAudio =
          audioUrl != null && audioUrl.isNotEmpty && audioUrl != url;
      if (_isPlaylist(url) || hasSeparateAudio) {
        // HLS renditions and split DASH streams (yt-dlp video-only + audio
        // formats) are muxed on-device by FFmpeg instead of a plain HTTP
        // download, which would otherwise produce a silent/incomplete file.
        await _runWithFfmpeg(job, url, outputPath);
      } else {
        await _runWithHttp(job, url, outputPath);
      }

      final output = File(outputPath);
      if (!await output.exists() || await output.length() == 0) {
        throw Exception(AppStrings.downloadedFileEmpty);
      }
      final size = await output.length();

      if (request.type == DownloadType.audio) {
        final audioPath = FfmpegCommand.audioPathFor(outputPath, _audioFormat);
        await _extractAudioFile(outputPath, audioPath, job);
        final audioFile = File(audioPath);
        if (await audioFile.exists()) {
          await output.delete();
          job.outputPath = audioPath;
          final audioSize = await audioFile.length();
          await _registerCompletedFile(
            job,
            filePath: audioPath,
            type: MediaType.audio,
            title: '${_baseNameOf(outputPath)} (${_audioFormat.toUpperCase()})',
            qualityLabel: _audioFormat.toUpperCase(),
          );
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
      }

      await _registerCompletedFile(
        job,
        filePath: outputPath,
        type: MediaType.video,
        title: _baseNameOf(outputPath),
        qualityLabel: request.quality.label,
      );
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
    await _ensureDirectory(directory);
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
    _update(
      job,
      job.progress.copyWith(fileName: _fileNameWithExtension(outputPath)),
    );

    final url = request.video.sourceUrl;
    if (url.trim().isEmpty) {
      throw Exception(AppStrings.noSourceUrlForJob);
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
        quality: int.tryParse(preferences?.audioQuality ?? '192') ?? 192,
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
      throw Exception(AppStrings.noDownloadLinkReturned);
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

    final dio = _dio;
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
      throw Exception(AppStrings.downloadedFileEmpty);
    }
    final size = await output.length();
    final audioLabel = (preferences?.audioFormat ?? 'mp3').toUpperCase();

    await _registerCompletedFile(
      job,
      filePath: outputPath,
      type: request.type == DownloadType.audio
          ? MediaType.audio
          : MediaType.video,
      title: request.type == DownloadType.audio
          ? '${_baseNameOf(outputPath)} ($audioLabel)'
          : _baseNameOf(outputPath),
      qualityLabel: request.type == DownloadType.audio
          ? audioLabel
          : request.quality.label,
    );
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
      throw Exception(AppStrings.noThumbnailAvailable);
    }

    final directory = '${await _baseDirectory()}/thumbnails';
    await _ensureDirectory(directory);

    final response = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: const <String, String>{
          'Referer': 'https://www.nicovideo.jp/',
          'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
        },
      ),
    );

    final bytes = response.data ?? const <int>[];
    if (bytes.isEmpty) {
      throw Exception(AppStrings.thumbnailEmpty);
    }

    final contentType = response.headers.value(Headers.contentTypeHeader) ?? '';
    final extension = _extensionForContentType(contentType);
    final base = buildFileName(
      video.title,
      video.id,
      'thumb',
    ).replaceAll(RegExp(r'\.mp4$'), '');
    final outputPath = '$directory/$base.$extension';

    final file = File(outputPath);
    await file.writeAsBytes(bytes, flush: true);
    final size = bytes.length;

    job.outputPath = outputPath;
    await _registerCompletedFile(
      job,
      filePath: outputPath,
      type: MediaType.image,
      title: '${_baseNameOf(outputPath)} (${AppStrings.thumbnailLabel})',
      qualityLabel: extension.toUpperCase(),
      sourceUrl: video.sourceUrl,
      videoId: video.id,
    );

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
    if (_isPlaylist(audioUrl)) {
      await _runFfmpegCommand(
        job,
        FfmpegCommand.encodeAudioStream(
          url: audioUrl,
          outputPath: outputPath,
          format: _audioFormat,
          kbps: _audioKbps,
        ),
        outputPath,
      );
      return;
    }

    final tempPath = '$outputPath.source';
    try {
      await _runWithHttp(job, audioUrl, tempPath);
      if (job.cancelRequested || job.pauseRequested) return;
      await _extractAudioFile(tempPath, outputPath, job);
    } finally {
      final temp = File(tempPath);
      if (await temp.exists()) {
        try {
          await temp.delete();
        } catch (_) {}
      }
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
      'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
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
      throw Exception(AppStrings.serverEmptyResponse);
    }
    final contentLength =
        int.tryParse(
          response.headers.value(Headers.contentLengthHeader) ?? '',
        ) ??
        0;
    // Only append when the server actually honored the Range request (206).
    // If it ignored the header and returned the whole body (200), appending
    // would duplicate the leading bytes and corrupt the file — restart instead.
    final resumed = existing > 0 && response.statusCode == 206;
    final effectiveExisting = resumed ? existing : 0;
    final total = effectiveExisting + contentLength;
    final sink = partFile.openWrite(
      mode: resumed ? FileMode.append : FileMode.write,
    );
    var received = effectiveExisting;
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
    final audioUrl = job.request.quality.audioUrl;
    try {
      await _runFfmpegCommand(
        job,
        FfmpegCommand.muxVideo(
          videoUrl: url,
          outputPath: outputPath,
          audioUrl: audioUrl,
        ),
        outputPath,
      );
    } catch (error) {
      if (job.cancelRequested || job.pauseRequested) rethrow;
      final hasSeparateAudio =
          audioUrl != null && audioUrl.isNotEmpty && audioUrl != url;
      // Stream-copy cannot mux some split pairs into MP4 (e.g. WebM+Opus).
      // Retry those once with an on-device transcode instead of failing.
      if (!hasSeparateAudio || _isPlaylist(url)) rethrow;
      await _runFfmpegCommand(
        job,
        FfmpegCommand.muxVideo(
          videoUrl: url,
          outputPath: outputPath,
          audioUrl: audioUrl,
          transcode: true,
        ),
        outputPath,
      );
    }
  }

  Future<void> _extractAudioFile(
    String inputPath,
    String outputPath,
    _DownloadJob job,
  ) async {
    await _runFfmpegCommand(
      job,
      FfmpegCommand.extractAudio(
        inputPath: inputPath,
        outputPath: outputPath,
        format: _audioFormat,
        kbps: _audioKbps,
      ),
      outputPath,
    );
  }

  /// Runs one FFmpeg task against a `.part` file and promotes it only after a
  /// successful return code. A canceled or failed job never leaves a corrupt
  /// file at the final path.
  Future<void> _runFfmpegCommand(
    _DownloadJob job,
    List<String> arguments,
    String outputPath,
  ) async {
    await _ensureDirectory(_directoryOf(outputPath));
    final part = File('$outputPath.part');
    if (await part.exists()) {
      try {
        await part.delete();
      } catch (_) {}
    }
    job.partFile = part;
    job.outputPath = outputPath;
    job.ffmpegOutput = true;
    _update(
      job,
      job.progress.copyWith(
        status: DownloadStatus.processing,
        serverProcessing: false,
        serverReceivedBytes: 0,
        serverTotalBytes: 0,
        speedBytesPerSecond: 0,
      ),
    );

    final completer = Completer<void>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      arguments,
      (FFmpegSession completedSession) async {
        final returnCode = await completedSession.getReturnCode();
        if (completer.isCompleted) return;
        if (ReturnCode.isSuccess(returnCode)) {
          completer.complete();
        } else if (ReturnCode.isCancel(returnCode)) {
          completer.completeError(Exception(AppStrings.downloadCanceled));
        } else {
          final logs = await completedSession.getAllLogsAsString();
          completer.completeError(Exception(_lastLogLine(logs)));
        }
      },
      (log) {},
      (Statistics statistics) {
        _update(
          job,
          job.progress.copyWith(
            status: DownloadStatus.processing,
            receivedBytes: 0,
            totalBytes: 0,
            serverProcessing: false,
            serverReceivedBytes: statistics.getSize(),
            serverTotalBytes: 0,
            speedBytesPerSecond: statistics.getSpeed() * 1000,
          ),
        );
      },
    );
    job.ffmpegSession = session;
    await completer.future;

    if (job.cancelRequested || job.pauseRequested) return;
    final finalFile = File(outputPath);
    if (await finalFile.exists()) {
      try {
        await finalFile.delete();
      } catch (_) {}
    }
    await part.rename(outputPath);
    job.partFile = null;
    job.ffmpegOutput = false;
    job.outputPath = outputPath;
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

  /// Registers a finished file in the Downloads list exactly once.
  ///
  /// Every completion path (direct download, ffmpeg/backend job, audio,
  /// thumbnail) funnels through here so a finished video can never be left
  /// out of the list just because one branch forgot to record it.
  Future<void> _registerCompletedFile(
    _DownloadJob job, {
    required String filePath,
    required MediaType type,
    required String title,
    required String qualityLabel,
    int? durationSeconds,
    String? sourceUrl,
    String? videoId,
  }) async {
    // Never write history before it has been read: an early completion must
    // not overwrite entries saved by a previous session.
    await loadHistory();
    if (_history.any((item) => item.filePath == filePath)) return;
    final file = File(filePath);
    if (!await file.exists()) return;
    final size = await file.length();
    if (size <= 0) return;

    final item = DownloadItem(
      id: '${type.name}_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      filePath: filePath,
      type: type,
      sizeBytes: size,
      createdAt: DateTime.now(),
      durationSeconds: durationSeconds ?? job.request.video.durationSeconds,
      sourceUrl: sourceUrl ?? job.request.video.sourceUrl,
      videoId: videoId ?? job.request.video.id,
      qualityLabel: qualityLabel,
    );
    _history.insert(0, item);
    job.completionRegistered = true;
    await _persistHistory();
    notifyListeners();
    // Also place the file where the user can actually find it on the device
    // (public Downloads/NicoVid). Best-effort: never fail the download over it.
    unawaited(_exportToDevice(item));
  }

  static const MethodChannel _storageChannel = MethodChannel('nicovid/storage');

  /// Copies a finished media file into the device's public Downloads/NicoVid
  /// folder via the platform MediaStore bridge. The app-private copy stays in
  /// place for in-app playback and history.
  Future<void> _exportToDevice(DownloadItem item) async {
    if (!(preferences?.autoSaveToDevice ?? true)) return;
    if (item.type == MediaType.subtitle) return;
    try {
      final result = await _storageChannel.invokeMethod<Map<dynamic, dynamic>>(
        'saveToDownloads',
        <String, dynamic>{
          'path': item.filePath,
          'fileName': _fileNameWithExtension(item.filePath),
          'mimeType': _mimeTypeFor(item.type),
          // Empty subDir → the device's Download folder itself.
          'subDir': '',
        },
      );
      if (result != null && result['success'] != true) {
        // Surface nothing fatal; the file is still saved inside the app.
        return;
      }
    } catch (_) {
      // Channel unavailable (tests/desktop) or permission denied: keep the
      // in-app copy. The user can still export manually from the file menu.
    }
  }

  static String _mimeTypeFor(MediaType type) => switch (type) {
    MediaType.video => 'video/mp4',
    MediaType.audio => 'audio/mpeg',
    MediaType.image => 'image/jpeg',
    MediaType.subtitle => 'text/plain',
  };

  /// Safety net for the UI: whenever a job reaches the completed state, make
  /// sure a history entry for its output file actually exists. This covers
  /// branches that write a file but were interrupted before recording it.
  void _update(_DownloadJob job, DownloadProgress progress) {
    job.progress = progress;
    job.onProgress?.call(progress);
    _notify(job, progress);
    if (progress.status == DownloadStatus.completed &&
        !job.completionRegistered) {
      final path = job.outputPath;
      if (path != null) {
        job.completionRegistered = true;
        unawaited(
          _registerCompletedFile(
            job,
            filePath: path,
            type: _typeForJob(job),
            title: _baseNameOf(path),
            qualityLabel: job.request.quality.label,
          ),
        );
      }
    }
    notifyListeners();
  }

  /// Drives the device notification for a job: live progress while active,
  /// then a completion/failure result. Best-effort and throttled.
  void _notify(_DownloadJob job, DownloadProgress progress) {
    final notifier = notifications;
    if (notifier == null) return;
    switch (progress.status) {
      case DownloadStatus.completed:
        notifier.completed(job.id, progress.title);
      case DownloadStatus.failed:
        notifier.failed(
          job.id,
          progress.title,
          progress.errorMessage ?? AppStrings.statusDownloadFailed,
        );
      case DownloadStatus.canceled:
        notifier.canceled(job.id);
      case DownloadStatus.queued:
        notifier.progress(job.id, progress.title, 0, indeterminate: true);
      case DownloadStatus.downloading:
      case DownloadStatus.paused:
      case DownloadStatus.processing:
        final indeterminate = progress.status == DownloadStatus.processing
            ? progress.serverProgress <= 0
            : progress.totalBytes <= 0;
        notifier.progress(
          job.id,
          progress.title,
          progress.percent,
          indeterminate: indeterminate,
        );
    }
  }

  MediaType _typeForJob(_DownloadJob job) {
    if (job.isThumbnail) return MediaType.image;
    if (job.request.type == DownloadType.audio) return MediaType.audio;
    return MediaType.video;
  }

  // ── transcripts ──────────────────────────────────────────────
  // Transcripts are local-first: published captions are fetched on-device
  // (NicoNico subtitle APIs / yt-dlp caption tracks). Only when no caption
  // track exists does transcription fall back to the Whisper backend — the
  // single remaining server call in the engine. Transcription only runs when
  // the user asks for one; there is no automatic pass.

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
    await _runJobTranscript(job);
  }

  Future<void> _runJobTranscript(_DownloadJob job) async {
    if (job.progress.transcriptState == TranscriptState.queued ||
        job.progress.transcriptState == TranscriptState.generating) {
      return;
    }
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
        onProgress: (value) =>
            _setTranscript(job, TranscriptState.generating, progress: value),
      );
      _setTranscript(job, TranscriptState.ready, progress: 1, itemId: item.id);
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

  /// Local-first transcript: published captions (on-device via yt-dlp or the
  /// NicoNico subtitle/comment APIs) are used whenever they exist. The server
  /// Whisper job is the only remaining network fallback in the whole engine.
  Future<DownloadItem?> _tryLocalTranscript(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      onProgress?.call(0.05);
      if (video.platform == MediaPlatforms.niconicoId) {
        final result = await TranscriptService().buildTranscript(video);
        if (result.cues.isNotEmpty) {
          onProgress?.call(0.5);
          return await saveTranscript(video, result);
        }
        return null;
      }
      final cues = await _ytdlp.fetchCaptionCues(
        video.sourceUrl,
        language: preferences?.transcriptLanguage ?? 'ja',
      );
      if (cues.isEmpty) return null;
      onProgress?.call(0.5);
      return await saveTranscript(
        video,
        TranscriptResult(
          source: TranscriptSource.subtitles,
          cues: cues,
          extension: 'srt',
          title: AppStrings.subtitlesLabel,
          language: preferences?.transcriptLanguage ?? 'ja',
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<DownloadItem> _transcribeVideo(
    NicoVideoInfo video, {
    void Function(double progress)? onProgress,
  }) async {
    final existing = _findTranscript(video.id);
    if (existing != null) return existing;

    final local = await _tryLocalTranscript(video, onProgress: onProgress);
    if (local != null) return local;

    try {
      final jobId = await _backend.startTranscription(
        video.sourceUrl,
        language: preferences?.transcriptLanguage ?? 'ja',
        format: 'txt',
      );
      final result = await _backend.waitForJob(
        jobId,
        onProgress: (status) =>
            onProgress?.call((status.progress / 100).clamp(0.0, 1.0)),
      );
      final text = result.transcript?.trim() ?? '';
      if (text.isEmpty) {
        throw Exception(AppStrings.serverEmptyTranscript);
      }
      return await saveTranscriptText(
        video,
        text,
        qualityLabel: AppStrings.transcriptWhisperLabel,
      );
    } catch (error) {
      throw Exception(_transcriptError(error));
    }
  }

  static String _transcriptError(Object? error) {
    if (error is BackendException) return error.message;
    return AppStrings.couldNotGenerateTranscript;
  }

  Future<void> _persistHistory() async {
    // Snapshot the list now: a download may finish while an earlier write is
    // still in flight, and each writer must persist its own view of history.
    final snapshot = jsonEncode(_history.map((item) => item.toJson()).toList());
    final previous = _historyWrite;
    final completer = Completer<void>();
    _historyWrite = completer.future;
    if (previous != null) {
      try {
        await previous;
      } catch (_) {}
    }
    try {
      final directory = await _baseDirectory();
      await _ensureDirectory(directory);
      final file = File('$directory/history.json');
      if (await file.exists()) {
        await file.copy('$directory/history.json.bak');
      }
      await file.writeAsString(snapshot, flush: true);
    } catch (_) {
      // History still lives in memory; the next successful write repairs it.
    }
    if (!completer.isCompleted) completer.complete();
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
        return AppStrings.connectionTimedOut;
      case DioExceptionType.badResponse:
        return AppStrings.serverError(error.response?.statusCode);
      case DioExceptionType.cancel:
        return AppStrings.downloadCanceled;
      default:
        return AppStrings.networkErrorDownloading;
    }
  }

  static String _lastLogLine(String? logs) {
    if (logs == null || logs.trim().isEmpty) return AppStrings.processingFailed;
    final lines = logs
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return AppStrings.processingFailed;
    // Surface the real reason (e.g. "No such file or directory") instead of a
    // generic message, so failures can actually be diagnosed.
    final last = lines.last;
    return last.length > 160 ? '${last.substring(0, 160)}…' : last;
  }

  /// Creates [path] (and parents) if missing, retrying once on a transient
  /// failure. Used before every write so a "creation failed" error does not
  /// abort an otherwise valid download.
  Future<void> _ensureDirectory(String path) async {
    final dir = Directory(path);
    if (await dir.exists()) return;
    try {
      await dir.create(recursive: true);
    } catch (_) {
      await dir.parent.create(recursive: true);
      await dir.create(recursive: true);
    }
  }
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
  bool ffmpegOutput = false;
  File? partFile;
  String? outputPath;
  bool completionRegistered = false;
  bool cancelRequested = false;
  bool pauseRequested = false;

  /// Sliding window of (timestamp, bytesReceived) samples used to estimate
  /// the *current* download speed instead of an since-start average.
  final List<_SpeedSample> _samples = <_SpeedSample>[];

  /// Records a byte sample and returns bytes/sec over the recent window.
  double speedFor(int bytesNow) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _samples.add(_SpeedSample(now, bytesNow));
    // keep ~3 seconds of history
    while (_samples.length > 2 && now - _samples.first.timeMillis > 3000) {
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
