import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/download/download_task.dart';
import 'cache_service.dart';

class DownloadManagerService {
  final Dio _dio;
  final Box? _injectedBox;
  final Map<String, DownloadTask> _memoryTasks = {};
  final Map<String, CancelToken> _cancelTokens = {};
  void Function(DownloadTask task)? onTaskUpdated;

  DownloadManagerService({
    Dio? dio,
    Box? box,
  })  : _dio = dio ?? Dio(),
        _injectedBox = box;

  Box? get _box {
    if (_injectedBox != null && _injectedBox.isOpen) return _injectedBox;
    try {
      if (Hive.isBoxOpen(CacheService.downloadsBox)) {
        return Hive.box(CacheService.downloadsBox);
      }
    } catch (_) {}
    return null;
  }

  List<DownloadTask> loadTasks() {
    final tasks = <DownloadTask>[];
    final box = _box;
    if (box != null) {
      for (final val in box.values) {
        if (val is Map) {
          try {
            tasks.add(DownloadTask.fromJson(Map<String, dynamic>.from(val)));
          } catch (_) {}
        }
      }
    } else {
      tasks.addAll(_memoryTasks.values);
    }
    tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tasks;
  }

  Future<void> _save(DownloadTask task) async {
    final box = _box;
    if (box != null) {
      await box.put(task.id, task.toJson());
    } else {
      _memoryTasks[task.id] = task;
    }
    onTaskUpdated?.call(task);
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
    final existing = loadTasks()
        .where(
          (t) =>
              t.url == url &&
              t.kind == kind &&
              (t.status == DownloadStatus.queued ||
                  t.status == DownloadStatus.downloading),
        )
        .firstOrNull;
    if (existing != null) {
      return existing;
    }

    final id = '${url.hashCode}_${DateTime.now().millisecondsSinceEpoch}';
    final safeName = _buildFileName(title, episodeLabel, quality, url, kind);
    String savePath = safeName;

    if (kIsWeb) {
      final task = DownloadTask(
        id: id,
        mediaUrl: mediaUrl,
        title: title,
        episodeLabel: episodeLabel,
        quality: quality,
        url: url,
        savePath: safeName,
        status: DownloadStatus.completed,
        kind: kind,
        progress: 1.0,
        createdAt: DateTime.now(),
      );
      await _save(task);
      final uri = Uri.tryParse(url.trim());
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return task;
    }

    try {
      Directory targetDir;
      if (targetDirectory != null && targetDirectory.trim().isNotEmpty) {
        targetDir = Directory(targetDirectory.trim());
      } else if (kind == DownloadKind.update) {
        final temp = await getTemporaryDirectory();
        targetDir =
            Directory('${temp.path}${Platform.pathSeparator}FilmaraUpdates');
      } else {
        final dir = await getDownloadsDirectory() ??
            await getApplicationDocumentsDirectory();
        targetDir = Directory('${dir.path}${Platform.pathSeparator}Filmara');
      }
      if (!targetDir.existsSync()) {
        await targetDir.create(recursive: true);
      }
      savePath = '${targetDir.path}${Platform.pathSeparator}$safeName';
    } catch (_) {
      savePath = safeName;
    }

    final task = DownloadTask(
      id: id,
      mediaUrl: mediaUrl,
      title: title,
      episodeLabel: episodeLabel,
      quality: quality,
      url: url,
      savePath: savePath,
      status: DownloadStatus.queued,
      kind: kind,
      createdAt: DateTime.now(),
    );
    await _save(task);
    unawaited(_startDownload(task));
    return task;
  }

  Future<void> _startDownload(DownloadTask initial) async {
    if (kIsWeb) return;
    final token = CancelToken();
    _cancelTokens[initial.id] = token;

    int existingBytes = 0;
    File? file;
    try {
      file = File(initial.savePath);
      if (file.existsSync()) {
        existingBytes = file.lengthSync();
      }
    } catch (_) {}

    var current = initial.copyWith(
      status: DownloadStatus.downloading,
      downloadedBytes: existingBytes,
      clearError: true,
    );
    await _save(current);

    try {
      final headers = <String, dynamic>{
        if (existingBytes > 0) 'Range': 'bytes=$existingBytes-',
      };

      final response = await _dio.get<ResponseBody>(
        current.url,
        cancelToken: token,
        options: Options(
          responseType: ResponseType.stream,
          headers: headers,
          receiveTimeout: const Duration(minutes: 30),
        ),
      );

      final isPartial = response.statusCode == 206 && existingBytes > 0;
      final contentLenHeader = response.headers.value('content-length');
      final contentLen = int.tryParse(contentLenHeader ?? '') ?? 0;
      final totalBytes = isPartial
          ? existingBytes + contentLen
          : (contentLen > 0 ? contentLen : current.totalBytes);

      final sink = file!.openWrite(
        mode: isPartial ? FileMode.append : FileMode.write,
      );
      int received = isPartial ? existingBytes : 0;
      var lastNotify = DateTime.now();

      try {
        await for (final chunk in response.data!.stream) {
          if (token.isCancelled) break;
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now();
          if (now.difference(lastNotify).inMilliseconds > 250) {
            lastNotify = now;
            final progress =
                totalBytes > 0 ? (received / totalBytes).clamp(0.0, 1.0) : 0.0;
            current = current.copyWith(
              downloadedBytes: received,
              totalBytes: totalBytes,
              progress: progress,
            );
            await _save(current);
          }
        }
      } finally {
        await sink.close();
      }

      if (!token.isCancelled) {
        current = current.copyWith(
          status: DownloadStatus.completed,
          downloadedBytes: received,
          totalBytes: totalBytes > 0 ? totalBytes : received,
          progress: 1.0,
        );
        await _save(current);
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return;
      }
      current = current.copyWith(
        status: DownloadStatus.failed,
        errorMessage: e.message ?? 'خطا در دانلود فایل',
      );
      await _save(current);
    } catch (e) {
      current = current.copyWith(
        status: DownloadStatus.failed,
        errorMessage: e.toString(),
      );
      await _save(current);
    } finally {
      _cancelTokens.remove(initial.id);
    }
  }

  Future<void> pause(String id) async {
    _cancelTokens[id]?.cancel('paused');
    _cancelTokens.remove(id);
    final task = _findById(id);
    if (task != null) {
      await _save(task.copyWith(status: DownloadStatus.paused));
    }
  }

  Future<void> resume(String id) async {
    final task = _findById(id);
    if (task == null) return;
    if (task.status == DownloadStatus.downloading) return;
    unawaited(_startDownload(task));
  }

  Future<void> cancel(String id) async {
    _cancelTokens[id]?.cancel('canceled');
    _cancelTokens.remove(id);
    final task = _findById(id);
    if (task != null) {
      await _save(task.copyWith(status: DownloadStatus.canceled));
    }
  }

  Future<void> remove(String id, {bool deleteFile = false}) async {
    _cancelTokens[id]?.cancel('removed');
    _cancelTokens.remove(id);
    final task = _findById(id);
    if (deleteFile && task != null && !kIsWeb) {
      try {
        final file = File(task.savePath);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (_) {}
    }
    final box = _box;
    if (box != null) {
      await box.delete(id);
    } else {
      _memoryTasks.remove(id);
    }
  }

  DownloadTask? _findById(String id) {
    final box = _box;
    if (box != null) {
      final raw = box.get(id);
      if (raw is Map) {
        return DownloadTask.fromJson(Map<String, dynamic>.from(raw));
      }
      return null;
    }
    return _memoryTasks[id];
  }

  String _buildFileName(
    String title,
    String? episodeLabel,
    String quality,
    String url,
    DownloadKind kind,
  ) {
    if (kind == DownloadKind.update) {
      final uri = Uri.tryParse(url);
      final last = uri != null && uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : '';
      if (last.isNotEmpty) {
        return last.replaceAll(RegExp(r'[^\w.-]+'), '_');
      }
    }
    final parts = [
      title,
      if (episodeLabel != null && episodeLabel.isNotEmpty) episodeLabel,
      quality,
    ].join('_');
    final sanitized =
        parts.replaceAll(RegExp(r'[^\w\u0600-\u06FF.-]+'), '_').trim();
    final extMatch = RegExp(
      r'\.(mp4|mkv|avi|mov|webm|apk|exe|zip)(?:\?|$)',
      caseSensitive: false,
    ).firstMatch(url);
    final ext = extMatch != null ? extMatch.group(1)!.toLowerCase() : 'mp4';
    return '$sanitized.$ext';
  }
}
