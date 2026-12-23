import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../models/app_settings.dart';
import '../models/download_task.dart';
import '../models/favorite_item.dart';
import '../models/media_info.dart';
import '../providers/noobs_alldl_provider.dart';
import 'download_manager.dart';
import 'platform_saver.dart';
import 'storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService storage = StorageService();
  late final PlatformSaver saver;
  late final NoobsAllDlProvider provider;
  late final DownloadManager downloads;
  final Uuid _uuid = const Uuid();

  AppSettings _settings = const AppSettings();
  List<FavoriteItem> _favorites = [];
  int _selectedTab = 0;
  String? _pendingUrlForHome;
  String? _detectedClipboardUrl;
  String? _lastDismissedClipboardUrl;
  bool _initialized = false;

  AppSettings get settings => _settings;
  List<FavoriteItem> get favorites => List.unmodifiable(_favorites);
  int get selectedTab => _selectedTab;
  String? get pendingUrlForHome => _pendingUrlForHome;
  String? get detectedClipboardUrl => _detectedClipboardUrl;
  bool get initialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    await storage.init();
    _settings = storage.loadSettings();
    _favorites = storage.loadFavorites();

    saver = createPlatformSaver();
    provider = NoobsAllDlProvider(
      proxyBaseUrl: _settings.proxyBaseUrl,
      useProxyOnMobile: _settings.useProxyOnMobile,
    );
    downloads = DownloadManager(
      storage: storage,
      saver: saver,
      provider: provider,
    );
    downloads.init(
      maxConcurrent: _settings.maxConcurrentDownloads,
      subfolder: _settings.preferredDownloadSubfolder ?? 'GHOST',
    );
    downloads.addListener(notifyListeners);

    _initialized = true;
    notifyListeners();
  }

  void setTab(int index) {
    if (index == _selectedTab) return;
    _selectedTab = index;
    notifyListeners();
  }

  /// Sends a URL (e.g., from the built-in browser or favorites) directly to Home.
  void sendUrlToDownloader(String url) {
    _pendingUrlForHome = url;
    _selectedTab = 0;
    notifyListeners();
  }

  String? consumePendingUrlForHome() {
    final url = _pendingUrlForHome;
    _pendingUrlForHome = null;
    return url;
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    provider.proxyBaseUrl = updated.proxyBaseUrl;
    provider.useProxyOnMobile = updated.useProxyOnMobile;
    downloads.updateConfig(
      maxConcurrent: updated.maxConcurrentDownloads,
      subfolder: updated.preferredDownloadSubfolder,
    );
    await storage.saveSettings(updated);
    if (!updated.autoClipboardDetection) {
      _detectedClipboardUrl = null;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await updateSettings(_settings.copyWith(onboardingCompleted: true));
  }

  Future<void> checkClipboardForSupportedUrl() async {
    if (!_settings.autoClipboardDetection) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text == null || text.isEmpty) return;
      final url = GhostFormatters.extractFirstUrl(text);
      if (url == null) return;
      if (url == _lastDismissedClipboardUrl) return;
      if (AppConstants.detectPlatform(url) != null) {
        if (_detectedClipboardUrl != url) {
          _detectedClipboardUrl = url;
          notifyListeners();
        }
      }
    } catch (_) {
      // Clipboard read may be denied by browser permissions; fail silently.
    }
  }

  void dismissClipboardBanner() {
    _lastDismissedClipboardUrl = _detectedClipboardUrl;
    _detectedClipboardUrl = null;
    notifyListeners();
  }

  bool isFavorite(String sourceUrl) {
    final norm = sourceUrl.trim();
    return _favorites.any((f) => f.sourceUrl.trim() == norm);
  }

  Future<bool> toggleFavoriteFromMedia(MediaInfo media) async {
    final existingIdx =
        _favorites.indexWhere((f) => f.sourceUrl.trim() == media.inputUrl.trim());
    if (existingIdx != -1) {
      _favorites = List.of(_favorites)..removeAt(existingIdx);
      await storage.saveFavorites(_favorites);
      notifyListeners();
      return false;
    }

    final item = FavoriteItem(
      id: _uuid.v4(),
      sourceUrl: media.inputUrl,
      title: media.title,
      platform: media.platform,
      thumbnailUrl: media.thumbnailUrl,
      lastMediaUrl: media.primaryVideo?.downloadUrl ?? media.formats.first.downloadUrl,
      format: media.formats.first.format,
      savedAt: DateTime.now(),
    );
    _favorites = [item, ..._favorites];
    await storage.saveFavorites(_favorites);
    notifyListeners();
    return true;
  }

  Future<bool> toggleFavoriteFromTask(DownloadTask task) async {
    final existingIdx =
        _favorites.indexWhere((f) => f.sourceUrl.trim() == task.sourceUrl.trim());
    if (existingIdx != -1) {
      _favorites = List.of(_favorites)..removeAt(existingIdx);
      await storage.saveFavorites(_favorites);
      notifyListeners();
      return false;
    }

    final item = FavoriteItem(
      id: _uuid.v4(),
      sourceUrl: task.sourceUrl,
      title: task.title,
      platform: task.platform,
      thumbnailUrl: task.thumbnailUrl,
      lastMediaUrl: task.mediaUrl,
      localFilePath: task.localFilePath,
      format: task.format,
      savedAt: DateTime.now(),
    );
    _favorites = [item, ..._favorites];
    await storage.saveFavorites(_favorites);
    notifyListeners();
    return true;
  }

  Future<void> removeFavorite(String id) async {
    _favorites = _favorites.where((f) => f.id != id).toList();
    await storage.saveFavorites(_favorites);
    notifyListeners();
  }

  /// Picks default format matching user's preference from genuinely returned formats.
  MediaFormatItem pickPreferredFormat(MediaInfo media) {
    final pref = _settings.defaultQuality;
    if (pref == 'audio' && media.audioFormats.isNotEmpty) {
      return media.audioFormats.first;
    }
    if (pref != 'highest' && pref != 'audio') {
      final match = media.videoFormats.where(
        (f) => f.quality.toLowerCase().contains(pref.toLowerCase()),
      );
      if (match.isNotEmpty) return match.first;
    }
    return media.primaryVideo ?? media.formats.first;
  }

  @override
  void dispose() {
    downloads.removeListener(notifyListeners);
    downloads.dispose();
    super.dispose();
  }
}

/// Lightweight InheritedNotifier so any widget can reactively access AppController.
class GhostScope extends InheritedNotifier<AppController> {
  const GhostScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GhostScope>();
    assert(scope != null, 'GhostScope not found in widget tree');
    return scope!.notifier!;
  }
}
