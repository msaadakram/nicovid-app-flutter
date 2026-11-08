import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nico_video.dart';

/// Persisted app state: settings, VIP status, watchlist and ad-free timer.
class PreferencesService extends ChangeNotifier {
  PreferencesService._(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyAutoDownload = 'auto_download';
  static const String _keyDefaultQuality = 'default_quality';
  static const String _keyVipActive = 'vip_active';
  static const String _keyVipExpiry = 'vip_expiry';
  static const String _keyAdFreeUntil = 'ad_free_until';
  static const String _keyWatchlist = 'watchlist';
  static const String _keyHistory = 'parse_history';
  static const String _keyOnboarded = 'onboarded';

  static Future<PreferencesService> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService._(prefs);
  }

  bool get autoDownload => _prefs.getBool(_keyAutoDownload) ?? false;

  Future<void> setAutoDownload(bool value) async {
    await _prefs.setBool(_keyAutoDownload, value);
    notifyListeners();
  }

  String get defaultQualityId => _prefs.getString(_keyDefaultQuality) ?? 'best';

  Future<void> setDefaultQuality(String value) async {
    await _prefs.setString(_keyDefaultQuality, value);
    notifyListeners();
  }

  bool get vipActive {
    final expiry = _prefs.getInt(_keyVipExpiry);
    if (expiry == null) return false;
    return DateTime.now().millisecondsSinceEpoch < expiry;
  }

  DateTime? get vipExpiry {
    final expiry = _prefs.getInt(_keyVipExpiry);
    if (expiry == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(expiry);
  }

  Future<void> activateVip({required int days}) async {
    final expiry = DateTime.now().add(Duration(days: days));
    await _prefs.setBool(_keyVipActive, true);
    await _prefs.setInt(_keyVipExpiry, expiry.millisecondsSinceEpoch);
    notifyListeners();
  }

  Future<void> cancelVip() async {
    await _prefs.remove(_keyVipExpiry);
    await _prefs.setBool(_keyVipActive, false);
    notifyListeners();
  }

  bool get adFreeActive => adFreeRemaining > Duration.zero;

  Duration get adFreeRemaining {
    final until = _prefs.getInt(_keyAdFreeUntil) ?? 0;
    final remaining = until - DateTime.now().millisecondsSinceEpoch;
    return remaining <= 0 ? Duration.zero : Duration(milliseconds: remaining);
  }

  Future<void> grantAdFree(Duration duration) async {
    final until = DateTime.now().millisecondsSinceEpoch + duration.inMilliseconds;
    await _prefs.setInt(_keyAdFreeUntil, until);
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
