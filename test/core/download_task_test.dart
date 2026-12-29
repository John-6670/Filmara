import 'package:filmara/core/services/download_manager_service.dart';
import 'package:filmara/data/models/download/download_task.dart';
import 'package:filmara/providers/download_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDownloadManagerService extends DownloadManagerService {
  final Map<String, DownloadTask> _tasks = {};
  int enqueueCalls = 0;

  @override
  List<DownloadTask> loadTasks() {
    final list = _tasks.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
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
              (t.status == DownloadStatus.queued ||
                  t.status == DownloadStatus.downloading),
        )
        .firstOrNull;
    if (existing != null) return existing;

    enqueueCalls++;
    final task = DownloadTask(
      id: 'fake-$enqueueCalls',
      mediaUrl: mediaUrl,
      title: title,
      episodeLabel: episodeLabel,
      quality: quality,
      url: url,
      savePath: '/tmp/fake-$enqueueCalls.mp4',
      status: DownloadStatus.downloading,
      progress: 0.4,
      createdAt: DateTime.now(),
    );
    _tasks[task.id] = task;
    onTaskUpdated?.call(task);
    return task;
  }

  void seed(DownloadTask task) {
    _tasks[task.id] = task;
    onTaskUpdated?.call(task);
  }
}

void main() {
  test('DownloadTask serializes and deserializes round-trip', () {
    final task = DownloadTask(
      id: 'task-1',
      mediaUrl: 'https://www.f2mx.top/1/demo/',
      title: 'Demo Movie',
      episodeLabel: 'قسمت 1',
      quality: '1080p',
      url: 'https://cdn.example.com/demo.mp4',
      savePath: '/tmp/demo.mp4',
      status: DownloadStatus.downloading,
      progress: 0.45,
      totalBytes: 1000,
      downloadedBytes: 450,
      createdAt: DateTime(2026, 4, 1, 12, 0),
    );

    final roundTrip = DownloadTask.fromJson(task.toJson());
    expect(roundTrip.id, 'task-1');
    expect(roundTrip.title, 'Demo Movie');
    expect(roundTrip.status, DownloadStatus.downloading);
    expect(roundTrip.progress, 0.45);
    expect(roundTrip.downloadedBytes, 450);
    expect(roundTrip.totalBytes, 1000);
  });

  test('DownloadStatus.fromStorage falls back to queued for unknown value', () {
    expect(DownloadStatus.fromStorage('completed'), DownloadStatus.completed);
    expect(DownloadStatus.fromStorage('unknown'), DownloadStatus.queued);
  });

  test('DownloadProvider exposes active lookup helpers and deduplicates active URL',
      () async {
    final service = _FakeDownloadManagerService();
    final provider = DownloadProvider(service);

    expect(provider.activeCount, 0);
    expect(provider.aggregateProgress, 0.0);

    final t1 = await provider.enqueue(
      mediaUrl: 'https://www.f2mx.top/1/demo/',
      title: 'Demo',
      quality: '1080p',
      url: 'https://cdn.example.com/demo-1080.mp4',
    );
    final t1Dup = await provider.enqueue(
      mediaUrl: 'https://www.f2mx.top/1/demo/',
      title: 'Demo',
      quality: '1080p',
      url: 'https://cdn.example.com/demo-1080.mp4',
    );

    expect(t1Dup.id, t1.id);
    expect(service.enqueueCalls, 1);
    expect(provider.activeCount, 1);
    expect(provider.taskForUrl('https://cdn.example.com/demo-1080.mp4')?.id, t1.id);
    expect(provider.activeTasksForMedia('https://www.f2mx.top/1/demo/').length, 1);

    service.seed(DownloadTask(
      id: 'task-2',
      mediaUrl: 'https://www.f2mx.top/2/other/',
      title: 'Other',
      quality: '720p',
      url: 'https://cdn.example.com/other-720.mp4',
      savePath: '/tmp/other.mp4',
      status: DownloadStatus.downloading,
      progress: 0.8,
      createdAt: DateTime.now(),
    ));

    expect(provider.activeCount, 2);
    expect(provider.aggregateProgress, closeTo(0.6, 0.001));
    provider.dispose();
  });
}
