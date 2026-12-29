import 'package:flutter/foundation.dart';

import '../core/services/download_manager_service.dart';
import '../data/models/download/download_task.dart';

class DownloadProvider extends ChangeNotifier {
  final DownloadManagerService _service;
  List<DownloadTask> _tasks = [];

  DownloadProvider(this._service) {
    _service.onTaskUpdated = _handleTaskUpdated;
    _tasks = _service.loadTasks();
  }

  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  List<DownloadTask> get mediaTasks => _tasks
      .where((t) => t.kind == DownloadKind.media)
      .toList(growable: false);

  List<DownloadTask> get updateTasks => _tasks
      .where((t) => t.kind == DownloadKind.update)
      .toList(growable: false);

  List<DownloadTask> get activeTasks => _tasks
      .where((t) =>
          t.kind == DownloadKind.media &&
          (t.status == DownloadStatus.downloading ||
              t.status == DownloadStatus.queued))
      .toList(growable: false);

  int get activeCount => activeTasks.length;

  DownloadTask? taskForUrl(String url) =>
      _tasks.where((t) => t.url == url).firstOrNull;

  List<DownloadTask> activeTasksForMedia(String mediaUrl) =>
      activeTasks.where((t) => t.mediaUrl == mediaUrl).toList(growable: false);

  double get aggregateProgress {
    final active = activeTasks;
    if (active.isEmpty) return 0.0;
    final sum = active.fold<double>(0.0, (acc, t) => acc + t.progress);
    return (sum / active.length).clamp(0.0, 1.0);
  }

  void _handleTaskUpdated(DownloadTask updated) {
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx >= 0) {
      _tasks[idx] = updated;
    } else {
      _tasks.insert(0, updated);
    }
    notifyListeners();
  }

  Future<DownloadTask> enqueue({
    required String mediaUrl,
    required String title,
    String? episodeLabel,
    required String quality,
    required String url,
    DownloadKind kind = DownloadKind.media,
    String? targetDirectory,
  }) async {
    final task = await _service.enqueue(
      mediaUrl: mediaUrl,
      title: title,
      episodeLabel: episodeLabel,
      quality: quality,
      url: url,
      kind: kind,
      targetDirectory: targetDirectory,
    );
    _tasks = _service.loadTasks();
    notifyListeners();
    return task;
  }

  Future<void> pause(String id) async {
    await _service.pause(id);
    _tasks = _service.loadTasks();
    notifyListeners();
  }

  Future<void> resume(String id) async {
    await _service.resume(id);
    _tasks = _service.loadTasks();
    notifyListeners();
  }

  Future<void> cancel(String id) async {
    await _service.cancel(id);
    _tasks = _service.loadTasks();
    notifyListeners();
  }

  Future<void> remove(String id, {bool deleteFile = false}) async {
    await _service.remove(id, deleteFile: deleteFile);
    _tasks = _service.loadTasks();
    notifyListeners();
  }

  @override
  void dispose() {
    _service.onTaskUpdated = null;
    super.dispose();
  }
}
