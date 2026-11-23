import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows download notifications on the device: a live progress notification
/// while a file transfers, then a completion/failure notification.
///
/// The public entry points are synchronous so the download service can call
/// them from its progress hook without awaiting; the plugin work is fired and
/// forgotten internally.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionAsked = false;
  bool _permissionGranted = false;

  final Map<String, int> _ids = <String, int>{};
  final Map<String, int> _lastPercent = <String, int>{};
  final Map<String, bool> _lastIndeterminate = <String, bool>{};
  int _nextId = 1000;

  static const String _channelId = 'nicovid_downloads';
  static const String _channelName = 'Downloads';
  static const String _channelDescription = 'Download progress and results';

  /// Initializes the plugin and creates the notification channel. Safe to call
  /// more than once.
  Future<void> init() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.low,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    _initialized = true;
  }

  /// Requests the Android 13+ notification permission once.
  Future<void> ensurePermission() async {
    if (_permissionAsked) return;
    _permissionAsked = true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await android?.areNotificationsEnabled() ?? false;
      if (enabled) {
        _permissionGranted = true;
        return;
      }
      final granted = await android?.requestNotificationsPermission() ?? false;
      _permissionGranted = granted;
    } catch (_) {
      _permissionGranted = false;
    }
  }

  int _idFor(String jobId) => _ids.putIfAbsent(jobId, () => _nextId++);

  /// Live progress notification. Throttled to whole-percent changes so the
  /// plugin is not hammered on every byte tick.
  void progress(
    String jobId,
    String title,
    int percent, {
    bool indeterminate = false,
  }) {
    if (!_initialized || !_permissionGranted) return;
    if (!indeterminate &&
        _lastPercent[jobId] == percent &&
        _lastIndeterminate[jobId] == false) {
      return;
    }
    _lastPercent[jobId] = percent;
    _lastIndeterminate[jobId] = indeterminate;
    final clamped = percent.clamp(0, 100);
    unawaited(
      _show(
        jobId,
        title,
        indeterminate ? 'Preparing…' : '$clamped%',
        ongoing: true,
        showProgress: true,
        progress: clamped,
        indeterminate: indeterminate,
      ),
    );
  }

  /// Replaces the progress notification with a finished one.
  void completed(String jobId, String title) {
    if (!_initialized || !_permissionGranted) return;
    _lastPercent.remove(jobId);
    _lastIndeterminate.remove(jobId);
    unawaited(_show(jobId, title, 'Saved to Downloads', ongoing: false));
  }

  void failed(String jobId, String title, String message) {
    if (!_initialized || !_permissionGranted) return;
    _lastPercent.remove(jobId);
    _lastIndeterminate.remove(jobId);
    unawaited(_show(jobId, title, message, ongoing: false));
  }

  void canceled(String jobId) {
    _lastPercent.remove(jobId);
    _lastIndeterminate.remove(jobId);
    final id = _ids[jobId];
    if (id == null || !_initialized) return;
    unawaited(_plugin.cancel(id));
  }

  Future<void> _show(
    String jobId,
    String title,
    String body, {
    required bool ongoing,
    bool showProgress = false,
    int progress = 0,
    bool indeterminate = false,
  }) async {
    try {
      final android = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: ongoing ? Importance.low : Importance.defaultImportance,
        priority: ongoing ? Priority.low : Priority.defaultPriority,
        ongoing: ongoing,
        autoCancel: !ongoing,
        onlyAlertOnce: true,
        showProgress: showProgress,
        maxProgress: 100,
        progress: progress,
        indeterminate: indeterminate,
      );
      await _plugin.show(
        _idFor(jobId),
        title,
        body,
        NotificationDetails(android: android),
      );
    } catch (_) {
      // Notifications are best-effort; never break a download over them.
    }
  }
}
