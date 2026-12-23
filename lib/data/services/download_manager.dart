import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/formatters.dart';
import '../models/download_task.dart';
import '../models/media_info.dart';
import '../providers/media_provider.dart';
import 'platform_saver.dart';
import 'storage_service.dart';

class DownloadManager extends ChangeNotifier {
  final StorageService _storage;
  final PlatformSaver _saver;
  final MediaProvider _provider;
  final Dio _downloadDio;
  final Uuid _uuid = const Uuid();

  List<DownloadTask> _tasks = [];
  final Map<String, CancelToken> _activeTokens = {};
  int _maxConcurrent = 2;
  String _downloadSubfolder = 'GHOST';

  int _totalDownloadsCompleted = 0;
  int _totalBytesDownloaded = 0;

  DownloadManager({
    required this._storage,
    required this._saver,
    required this._provider,
  }) : _downloadDio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(minutes: 15),
          ),
        );

  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  List<DownloadTask> get activeTasks => _tasks
      .where((t) =>
          t.status == DownloadStatus.downloading ||
          t.status == DownloadStatus.queued ||
          t.status == DownloadStatus.paused)
      .toList();

  List<DownloadTask> get completedTasks =>
      _tasks.where((t) => t.status == DownloadStatus.completed).toList();

  List<DownloadTask> get failedTasks => _tasks
      .where((t) =>
          t.status == DownloadStatus.failed ||
          t.status == DownloadStatus.cancelled)
      .toList();

  int get activeCount => _tasks
      .where((t) =>
          t.status == DownloadStatus.downloading ||
          t.status == DownloadStatus.queued)
      .length;

  int get totalDownloadsCompleted => _totalDownloadsCompleted;
  int get totalBytesDownloaded => _totalBytesDownloaded;
  bool get supportsPauseResume => _saver.supportsPauseResume;
  bool get supportsLocalFilePlayback => _saver.supportsLocalFilePlayback;

  void init({
    required int maxConcurrent,
    required String subfolder,
  }) {
    _maxConcurrent = maxConcurrent.clamp(1, 4);
    _downloadSubfolder = subfolder;
    _tasks = _storage.loadTasks();
    _totalDownloadsCompleted = _storage.loadTotalDownloadsStat();
    _totalBytesDownloaded = _storage.loadTotalBytesStat();
    notifyListeners();
  }

  void updateConfig({int? maxConcurrent, String? subfolder}) {
    if (maxConcurrent != null) {
      _maxConcurrent = maxConcurrent.clamp(1, 4);
    }
    if (subfolder != null && subfolder.trim().isNotEmpty) {
      _downloadSubfolder = subfolder.trim();
    }
    _pumpQueue();
  }

  Future<DownloadTask> enqueue({
    required MediaInfo media,
    required MediaFormatItem format,
  }) async {
    final task = DownloadTask(
      id: _uuid.v4(),
      sourceUrl: media.inputUrl,
      mediaUrl: format.downloadUrl,
      title: media.title,
      platform: media.platform,
      thumbnailUrl: media.thumbnailUrl,
      quality: format.quality,
      format: format.format,
      kind: format.kind,
      fileName: GhostFormatters.sanitizeFilename(media.title, format.format),
      status: DownloadStatus.queued,
      totalBytes: format.fileSizeBytes,
      supportsResume: _saver.supportsPauseResume,
      createdAt: DateTime.now(),
    );

    _tasks = [task, ..._tasks];
    await _persist();
    notifyListeners();
    _pumpQueue();
    return task;
  }

  void _pumpQueue() {
    final runningCount = _activeTokens.length;
    if (runningCount >= _maxConcurrent) return;

    final slots = _maxConcurrent - runningCount;
    final queued =
        _tasks.where((t) => t.status == DownloadStatus.queued).toList();
    // Start oldest queued tasks first (FIFO)
    final toStart = queued.reversed.take(slots);
    for (final task in toStart) {
      unawaited(_executeTask(task.id, tryResume: false));
    }
  }

  Future<void> _executeTask(String taskId, {required bool tryResume}) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    if (_activeTokens.containsKey(taskId)) return;

    final token = CancelToken();
    _activeTokens[taskId] = token;

    _updateTask(
      taskId,
      (t) => t.copyWith(
        status: DownloadStatus.downloading,
        clearError: true,
        speedBytesPerSecond: 0,
      ),
      persistNow: false,
    );

    final task = _tasks.firstWhere((t) => t.id == taskId);
    final streamUrl = _provider.buildStreamUrl(
      task.mediaUrl,
      fileName: task.fileName,
      inline: false,
    );

    try {
      final result = await _saver.downloadStream(
        dio: _downloadDio,
        url: streamUrl,
        fileName: task.fileName,
        taskId: task.id,
        cancelToken: token,
        subfolder: _downloadSubfolder,
        tryResume: tryResume,
        isAudio: task.isAudio,
        onProgress: (update) {
          _updateTask(
            taskId,
            (t) => t.copyWith(
              downloadedBytes: update.downloadedBytes,
              totalBytes: update.totalBytes,
              speedBytesPerSecond: update.speedBytesPerSecond,
              supportsResume: update.supportsResume,
            ),
            persistNow: false,
          );
        },
      );

      _activeTokens.remove(taskId);
      _totalDownloadsCompleted++;
      _totalBytesDownloaded += result.finalBytes;
      await _storage.saveStats(
        totalDownloads: _totalDownloadsCompleted,
        totalBytes: _totalBytesDownloaded,
      );

      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.completed,
          localFilePath: result.localFilePath,
          downloadedBytes: result.finalBytes,
          totalBytes: result.finalBytes,
          speedBytesPerSecond: 0,
          supportsResume: result.supportsResume,
          savedToGallery: result.savedToGallery,
          galleryLocation: result.galleryLocation,
          completedAt: DateTime.now(),
          clearError: true,
        ),
      );
    } on DioException catch (e) {
      _activeTokens.remove(taskId);
      if (e.type == DioExceptionType.cancel) {
        // Status was already set to paused or cancelled by caller.
      } else {
        final code = e.response?.statusCode;
        final msg = code == 403 || code == 404 || code == 410
            ? 'Download stream expired (HTTP $code). Tap Retry to refresh link.'
            : (e.message ?? 'Download interrupted due to network error.');
        _updateTask(
          taskId,
          (t) => t.copyWith(
            status: DownloadStatus.failed,
            speedBytesPerSecond: 0,
            errorMessage: msg,
          ),
        );
      }
    } catch (e) {
      _activeTokens.remove(taskId);
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.failed,
          speedBytesPerSecond: 0,
          errorMessage: e.toString(),
        ),
      );
    } finally {
      _pumpQueue();
    }
  }

  Future<void> pauseTask(String taskId) async {
    if (!_saver.supportsPauseResume) return;
    final token = _activeTokens.remove(taskId);
    _updateTask(
      taskId,
      (t) => t.copyWith(
        status: DownloadStatus.paused,
        speedBytesPerSecond: 0,
      ),
    );
    token?.cancel('Paused by user');
    _pumpQueue();
  }

  Future<void> resumeTask(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];
    if (task.status != DownloadStatus.paused) return;

    if (_activeTokens.length < _maxConcurrent) {
      unawaited(_executeTask(taskId, tryResume: task.supportsResume));
    } else {
      _updateTask(
        taskId,
        (t) => t.copyWith(status: DownloadStatus.queued, clearError: true),
      );
    }
  }

  Future<void> cancelTask(String taskId) async {
    final token = _activeTokens.remove(taskId);
    token?.cancel('Cancelled by user');
    await _saver.deleteFile(null, taskId: taskId);
    _updateTask(
      taskId,
      (t) => t.copyWith(
        status: DownloadStatus.cancelled,
        speedBytesPerSecond: 0,
        errorMessage: 'Cancelled',
      ),
    );
    _pumpQueue();
  }

  /// Retries a failed/cancelled download, refreshing the stream URL via the API
  /// when the previous stream token expired.
  Future<void> retryTask(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];

    _updateTask(
      taskId,
      (t) => t.copyWith(
        status: DownloadStatus.queued,
        downloadedBytes: 0,
        speedBytesPerSecond: 0,
        clearError: true,
      ),
      persistNow: false,
    );

    // Refresh the stream link cleanly from the provider so expired stream tokens succeed.
    if (task.sourceUrl.isNotEmpty) {
      try {
        final fresh = await _provider.resolveMedia(task.sourceUrl);
        final matching = fresh.formats.where((f) => f.kind == task.kind);
        final chosen = matching.isNotEmpty ? matching.first : fresh.formats.first;
        _updateTask(
          taskId,
          (t) => t.copyWith(
            mediaUrl: chosen.downloadUrl,
            totalBytes: chosen.fileSizeBytes ?? t.totalBytes,
          ),
        );
      } catch (e) {
        _updateTask(
          taskId,
          (t) => t.copyWith(
            status: DownloadStatus.failed,
            errorMessage: e.toString(),
          ),
        );
        return;
      }
    }

    _pumpQueue();
  }

  Future<void> deleteTask(String taskId, {bool deleteLocalFile = true}) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];
    final token = _activeTokens.remove(taskId);
    token?.cancel('Deleted');

    if (deleteLocalFile) {
      await _saver.deleteFile(task.localFilePath, taskId: task.id);
    }

    _tasks = List.of(_tasks)..removeAt(idx);
    await _persist();
    notifyListeners();
    _pumpQueue();
  }

  Future<void> clearHistory({bool deleteFiles = false}) async {
    final toRemove = _tasks.where((t) => !t.isActive).toList();
    if (deleteFiles) {
      for (final task in toRemove) {
        await _saver.deleteFile(task.localFilePath, taskId: task.id);
      }
    }
    _tasks = _tasks.where((t) => t.isActive).toList();
    await _persist();
    notifyListeners();
  }

  Future<bool> hasLocalFile(DownloadTask task) =>
      _saver.fileExists(task.localFilePath);

  Future<void> shareTask(DownloadTask task) => _saver.shareMedia(
        title: task.title,
        localFilePath: task.localFilePath,
        sourceUrl: task.sourceUrl,
      );

  Future<({bool saved, String? location, String? error})> saveTaskToGallery(
      DownloadTask task) async {
    final path = task.localFilePath;
    if (path == null || path.isEmpty) {
      return (saved: false, location: null, error: 'Local file not found.');
    }
    final res = await _saver.saveExistingToGallery(
      localFilePath: path,
      fileName: task.fileName,
      isAudio: task.isAudio,
    );
    if (res.saved) {
      _updateTask(
        task.id,
        (t) => t.copyWith(
          savedToGallery: true,
          galleryLocation: res.location,
        ),
      );
    }
    return res;
  }

  Future<StorageUsageInfo> getStorageUsage() =>
      _saver.getStorageUsage(subfolder: _downloadSubfolder);

  void _updateTask(
    String id,
    DownloadTask Function(DownloadTask) transform, {
    bool persistNow = true,
  }) {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final copy = List.of(_tasks);
    copy[idx] = transform(copy[idx]);
    _tasks = copy;
    if (persistNow) {
      unawaited(_persist());
    }
    notifyListeners();
  }

  Future<void> _persist() => _storage.saveTasks(_tasks);

  @override
  void dispose() {
    for (final token in _activeTokens.values) {
      token.cancel('App disposed');
    }
    _activeTokens.clear();
    super.dispose();
  }
}
