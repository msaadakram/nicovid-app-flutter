import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_strings.dart';

/// Persisted app state: settings and parse history.
class PreferencesService extends ChangeNotifier {
  PreferencesService._(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyAutoDownload = 'auto_download';
  static const String _keyAutoSaveToDevice = 'auto_save_to_device';
  static const String _keyDefaultQuality = 'default_quality';
  static const String _keyAudioFormat = 'audio_format';
  static const String _keyAudioQuality = 'audio_quality';
  static const String _keyTranscriptLanguage = 'transcript_language';
  static const String _keyHistory = 'parse_history';
  static const String _keyOnboarded = 'onboarded';
  static const String _keyAppLanguage = 'app_language';
  static const String _keyLanguageChosen = 'language_chosen';

  static Future<PreferencesService> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService._(prefs);
  }

  /// The interface language the user picked (English until they choose).
  AppLanguage get appLanguage =>
      AppLanguage.fromCode(_prefs.getString(_keyAppLanguage));

  /// False on the very first launch, before the language picker is answered.
  bool get hasChosenLanguage => _prefs.getBool(_keyLanguageChosen) ?? false;

  /// Stores the picked interface language and marks onboarding as done.
  Future<void> setAppLanguage(AppLanguage language) async {
    await _prefs.setString(_keyAppLanguage, language.code);
    await _prefs.setBool(_keyLanguageChosen, true);
    notifyListeners();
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

  /// When true (the default), finished videos/audio/images are also copied to
  /// the device's public Downloads/NicoVid folder so they show up in the
  /// system Files app, not just inside NicoVid.
  bool get autoSaveToDevice => _prefs.getBool(_keyAutoSaveToDevice) ?? true;

  Future<void> setAutoSaveToDevice(bool value) async {
    await _prefs.setBool(_keyAutoSaveToDevice, value);
    notifyListeners();
  }

  String get defaultQualityId => _prefs.getString(_keyDefaultQuality) ?? 'best';

  Future<void> setDefaultQuality(String value) async {
    await _prefs.setString(_keyDefaultQuality, value);
    notifyListeners();
  }

  List<String> get parseHistory =>
      _prefs.getStringList(_keyHistory) ?? const [];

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
