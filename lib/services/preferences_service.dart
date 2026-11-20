import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nico_video.dart';

/// Persisted app state: settings, watchlist and parse history.
class PreferencesService extends ChangeNotifier {
  PreferencesService._(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyAutoDownload = 'auto_download';
  static const String _keyDefaultQuality = 'default_quality';
  static const String _keyAudioFormat = 'audio_format';
  static const String _keyAudioQuality = 'audio_quality';
  static const String _keyAutoTranscribe = 'auto_transcribe';
  static const String _keyTranscriptLanguage = 'transcript_language';
  static const String _keyWatchlist = 'watchlist';
  static const String _keyHistory = 'parse_history';
  static const String _keyOnboarded = 'onboarded';

  static Future<PreferencesService> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService._(prefs);
  }

  bool get autoDownload => _prefs.getBool(_keyAutoDownload) ?? false;

  String get audioFormat => _prefs.getString(_keyAudioFormat) ?? 'mp3';

  Future<void> setAudioFormat(String value) async {
    await _prefs.setString(_keyAudioFormat, value);
    notifyListeners();
  }

  String get audioQuality => _prefs.getString(_keyAudioQuality) ?? '192';

  Future<void> setAudioQuality(String value) async {
    await _prefs.setString(_keyAudioQuality, value);
    notifyListeners();
  }

  /// Start a Whisper transcript automatically when a download finishes.
  bool get autoTranscribe => _prefs.getBool(_keyAutoTranscribe) ?? true;

  Future<void> setAutoTranscribe(bool value) async {
    await _prefs.setBool(_keyAutoTranscribe, value);
    notifyListeners();
  }

  /// Language passed to the transcription backend ('ja' or 'en').
  String get transcriptLanguage =>
      _prefs.getString(_keyTranscriptLanguage) ?? 'ja';

  Future<void> setTranscriptLanguage(String value) async {
    await _prefs.setString(_keyTranscriptLanguage, value);
    notifyListeners();
  }

  Future<void> setAutoDownload(bool value) async {
    await _prefs.setBool(_keyAutoDownload, value);
    notifyListeners();
  }

  String get defaultQualityId => _prefs.getString(_keyDefaultQuality) ?? 'best';

  Future<void> setDefaultQuality(String value) async {
    await _prefs.setString(_keyDefaultQuality, value);
    notifyListeners();
  }

  List<NicoVideoInfo> get watchlist {
    final raw = _prefs.getStringList(_keyWatchlist) ?? const [];
    final items = <NicoVideoInfo>[];
    for (final entry in raw) {
      try {
        items.add(NicoVideoInfo.fromRawJson(entry));
      } catch (_) {
        continue;
      }
    }
    return items;
  }

  bool isInWatchlist(String videoId) =>
      watchlist.any((item) => item.id == videoId);

  Future<void> toggleWatchlist(NicoVideoInfo video) async {
    final items = watchlist;
    final index = items.indexWhere((item) => item.id == video.id);
    if (index >= 0) {
      items.removeAt(index);
    } else {
      items.insert(0, video);
    }
    await _prefs.setStringList(
      _keyWatchlist,
      items.map((item) => jsonEncode(item.toJson())).toList(),
    );
    notifyListeners();
  }

  List<String> get parseHistory => _prefs.getStringList(_keyHistory) ?? const [];

  Future<void> addParseHistory(String url) async {
    final items = parseHistory.where((item) => item != url).toList();
    items.insert(0, url);
    if (items.length > 20) items.removeRange(20, items.length);
    await _prefs.setStringList(_keyHistory, items);
    notifyListeners();
  }

  bool get onboarded => _prefs.getBool(_keyOnboarded) ?? false;

  Future<void> setOnboarded(bool value) async {
    await _prefs.setBool(_keyOnboarded, value);
    notifyListeners();
  }
}
