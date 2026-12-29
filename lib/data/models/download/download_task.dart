enum DownloadKind {
  media,
  update;

  static DownloadKind fromStorage(String? value) {
    if (value == 'update') return DownloadKind.update;
    return DownloadKind.media;
  }
}

enum DownloadStatus {
  queued,
  downloading,
  paused,
  completed,
  failed,
  canceled;

  static DownloadStatus fromStorage(String? value) {
    return DownloadStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => DownloadStatus.queued,
    );
  }
}

class DownloadTask {
  final String id;
  final String mediaUrl;
  final String title;
  final String? episodeLabel;
  final String quality;
  final String url;
  final String savePath;
  final DownloadStatus status;
  final DownloadKind kind;
  final double progress;
  final int totalBytes;
  final int downloadedBytes;
  final DateTime createdAt;
  final String? errorMessage;

  const DownloadTask({
    required this.id,
    required this.mediaUrl,
    required this.title,
    this.episodeLabel,
    required this.quality,
    required this.url,
    required this.savePath,
    required this.status,
    this.kind = DownloadKind.media,
    this.progress = 0.0,
    this.totalBytes = 0,
    this.downloadedBytes = 0,
    required this.createdAt,
    this.errorMessage,
  });

  factory DownloadTask.fromJson(Map<String, dynamic> json) => DownloadTask(
        id: json['id'] as String,
        mediaUrl: json['mediaUrl'] as String? ?? '',
        title: json['title'] as String? ?? '',
        episodeLabel: json['episodeLabel'] as String?,
        quality: json['quality'] as String? ?? '',
        url: json['url'] as String? ?? '',
        savePath: json['savePath'] as String? ?? '',
        status: DownloadStatus.fromStorage(json['status'] as String?),
        kind: DownloadKind.fromStorage(json['kind'] as String?),
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
        downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
        createdAt: json['createdAt'] is String
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        errorMessage: json['errorMessage'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaUrl': mediaUrl,
        'title': title,
        'episodeLabel': episodeLabel,
        'quality': quality,
        'url': url,
        'savePath': savePath,
        'status': status.name,
        'kind': kind.name,
        'progress': progress,
        'totalBytes': totalBytes,
        'downloadedBytes': downloadedBytes,
        'createdAt': createdAt.toIso8601String(),
        'errorMessage': errorMessage,
      };

  DownloadTask copyWith({
    DownloadStatus? status,
    DownloadKind? kind,
    double? progress,
    int? totalBytes,
    int? downloadedBytes,
    String? savePath,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DownloadTask(
      id: id,
      mediaUrl: mediaUrl,
      title: title,
      episodeLabel: episodeLabel,
      quality: quality,
      url: url,
      savePath: savePath ?? this.savePath,
      status: status ?? this.status,
      kind: kind ?? this.kind,
      progress: progress ?? this.progress,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      createdAt: createdAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
