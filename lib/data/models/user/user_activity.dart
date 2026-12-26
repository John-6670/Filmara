class WatchedItem {
  final String mediaUrl;
  final int? postId;
  final String mediaTitle;
  final String? mediaPoster;
  final String mediaType; // movie | series
  final DateTime watchedAt;
  final String? episodeId; // for series: "S01E01"
  final String? seasonLabel;
  final String? episodeLabel;
  final int? totalEpisodes;
  final bool isWatched; // user can toggle off

  WatchedItem({
    required this.mediaUrl,
    this.postId,
    required this.mediaTitle,
    this.mediaPoster,
    required this.mediaType,
    required this.watchedAt,
    this.episodeId,
    this.seasonLabel,
    this.episodeLabel,
    this.totalEpisodes,
    this.isWatched = true,
  });

  factory WatchedItem.fromJson(Map<String, dynamic> json) => WatchedItem(
        mediaUrl: json['mediaUrl'] as String,
        postId: json['postId'] is int
            ? json['postId'] as int
            : int.tryParse('${json['postId'] ?? ''}'),
        mediaTitle: json['mediaTitle'] as String,
        mediaPoster: json['mediaPoster'] as String?,
        mediaType: json['mediaType'] as String,
        watchedAt: DateTime.parse(json['watchedAt'] as String),
        episodeId: json['episodeId'] as String?,
        seasonLabel: json['seasonLabel'] as String?,
        episodeLabel: json['episodeLabel'] as String?,
        totalEpisodes: json['totalEpisodes'] is int
            ? json['totalEpisodes'] as int
            : int.tryParse('${json['totalEpisodes'] ?? ''}'),
        isWatched: json['isWatched'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'mediaUrl': mediaUrl,
        'postId': postId,
        'mediaTitle': mediaTitle,
        'mediaPoster': mediaPoster,
        'mediaType': mediaType,
        'watchedAt': watchedAt.toIso8601String(),
        'episodeId': episodeId,
        'seasonLabel': seasonLabel,
        'episodeLabel': episodeLabel,
        'totalEpisodes': totalEpisodes,
        'isWatched': isWatched,
      };

  // Helper: unique key per movie/episode
  String get storageKey =>
      episodeId != null ? '$mediaUrl#$episodeId' : mediaUrl;

  WatchedItem copyWith({
    String? mediaUrl,
    int? postId,
    String? mediaTitle,
    String? mediaPoster,
    String? mediaType,
    DateTime? watchedAt,
    String? episodeId,
    String? seasonLabel,
    String? episodeLabel,
    int? totalEpisodes,
    bool? isWatched,
  }) =>
      WatchedItem(
        mediaUrl: mediaUrl ?? this.mediaUrl,
        postId: postId ?? this.postId,
        mediaTitle: mediaTitle ?? this.mediaTitle,
        mediaPoster: mediaPoster ?? this.mediaPoster,
        mediaType: mediaType ?? this.mediaType,
        watchedAt: watchedAt ?? this.watchedAt,
        episodeId: episodeId ?? this.episodeId,
        seasonLabel: seasonLabel ?? this.seasonLabel,
        episodeLabel: episodeLabel ?? this.episodeLabel,
        totalEpisodes: totalEpisodes ?? this.totalEpisodes,
        isWatched: isWatched ?? this.isWatched,
      );
}

class SeriesProgress {
  final String mediaUrl;
  final int? postId;
  final String mediaTitle;
  final String? mediaPoster;
  final Set<String> watchedEpisodeIds;
  final int totalEpisodes;
  final DateTime lastWatchedAt;
  final String? lastEpisodeLabel;

  const SeriesProgress({
    required this.mediaUrl,
    this.postId,
    required this.mediaTitle,
    this.mediaPoster,
    required this.watchedEpisodeIds,
    required this.totalEpisodes,
    required this.lastWatchedAt,
    this.lastEpisodeLabel,
  });

  int get watchedCount => watchedEpisodeIds.length;

  double get progress => totalEpisodes > 0
      ? (watchedCount / totalEpisodes).clamp(0.0, 1.0)
      : (watchedCount > 0 ? 1.0 : 0.0);

  bool get isCompleted => totalEpisodes > 0 && watchedCount >= totalEpisodes;
}

class WatchlistItem {
  final String mediaUrl;
  final int? postId;
  final String mediaTitle;
  final String? mediaPoster;
  final String mediaType;
  final DateTime addedAt;
  final bool isFavorite; // true = favorites, false = watchlist

  WatchlistItem({
    required this.mediaUrl,
    this.postId,
    required this.mediaTitle,
    this.mediaPoster,
    required this.mediaType,
    required this.addedAt,
    this.isFavorite = false,
  });

  factory WatchlistItem.fromJson(Map<String, dynamic> json) => WatchlistItem(
        mediaUrl: json['mediaUrl'] as String,
        postId: json['postId'] is int
            ? json['postId'] as int
            : int.tryParse('${json['postId'] ?? ''}'),
        mediaTitle: json['mediaTitle'] as String,
        mediaPoster: json['mediaPoster'] as String?,
        mediaType: json['mediaType'] as String,
        addedAt: DateTime.parse(json['addedAt'] as String),
        isFavorite: json['isFavorite'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'mediaUrl': mediaUrl,
        'postId': postId,
        'mediaTitle': mediaTitle,
        'mediaPoster': mediaPoster,
        'mediaType': mediaType,
        'addedAt': addedAt.toIso8601String(),
        'isFavorite': isFavorite,
      };

  String get storageKey => mediaUrl;
}
