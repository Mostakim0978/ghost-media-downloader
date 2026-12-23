import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/download_task.dart';
import '../models/favorite_item.dart';

class StorageService {
  static const String _keySettings = 'ghost_settings_v2';
  static const String _keyTasks = 'ghost_tasks_v1';
  static const String _keyFavorites = 'ghost_favorites_v1';
  static const String _keyTotalDownloads = 'ghost_stat_total_downloads';
  static const String _keyTotalBytes = 'ghost_stat_total_bytes';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  AppSettings loadSettings() {
    final raw = _prefs?.getString(_keySettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs?.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  List<DownloadTask> loadTasks() {
    final raw = _prefs?.getString(_keyTasks);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(DownloadTask.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTasks(List<DownloadTask> tasks) async {
    final encoded = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await _prefs?.setString(_keyTasks, encoded);
  }

  List<FavoriteItem> loadFavorites() {
    final raw = _prefs?.getString(_keyFavorites);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(FavoriteItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFavorites(List<FavoriteItem> favorites) async {
    final encoded = jsonEncode(favorites.map((f) => f.toJson()).toList());
    await _prefs?.setString(_keyFavorites, encoded);
  }

  int loadTotalDownloadsStat() => _prefs?.getInt(_keyTotalDownloads) ?? 0;

  int loadTotalBytesStat() => _prefs?.getInt(_keyTotalBytes) ?? 0;

  Future<void> saveStats({
    required int totalDownloads,
    required int totalBytes,
  }) async {
    await _prefs?.setInt(_keyTotalDownloads, totalDownloads);
    await _prefs?.setInt(_keyTotalBytes, totalBytes);
  }
}
