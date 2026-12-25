class WatchedItem {
  final String mediaUrl;
  final String mediaTitle;
  final String? mediaPoster;
  final String mediaType;   // movie | series
  final DateTime watchedAt;
  final String? episodeId;     // for series: "S01E01" or episode URL
  final bool isWatched;        // user can toggle off

  WatchedItem({
    required this.mediaUrl,
    required this.mediaTitle,
    this.mediaPoster,
    required this.mediaType,
    required this.watchedAt,
    this.episodeId,
    this.isWatched = true,
  });

  factory WatchedItem.fromJson(Map<String, dynamic> json) => WatchedItem(
    mediaUrl: json['mediaUrl'] as String,
    mediaTitle: json['mediaTitle'] as String,
    mediaPoster: json['mediaPoster'] as String?,
    mediaType: json['mediaType'] as String,
    watchedAt: DateTime.parse(json['watchedAt'] as String),
    episodeId: json['episodeId'] as String?,
    isWatched: json['isWatched'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'mediaUrl': mediaUrl,
    'mediaTitle': mediaTitle,
    'mediaPoster': mediaPoster,
    'mediaType': mediaType,
    'watchedAt': watchedAt.toIso8601String(),
    'episodeId': episodeId,
    'isWatched': isWatched,
  };

  // Helper: unique key per movie/episode
  String get storageKey => episodeId != null ? '$mediaUrl#$episodeId' : mediaUrl;

  WatchedItem copyWith({
    String? mediaUrl,
    String? mediaTitle,
    String? mediaPoster,
    String? mediaType,
    DateTime? watchedAt,
    String? episodeId,
    bool? isWatched,
  }) => WatchedItem(
    mediaUrl: mediaUrl ?? this.mediaUrl,
    mediaTitle: mediaTitle ?? this.mediaTitle,
    mediaPoster: mediaPoster ?? this.mediaPoster,
    mediaType: mediaType ?? this.mediaType,
    watchedAt: watchedAt ?? this.watchedAt,
    episodeId: episodeId ?? this.episodeId,
    isWatched: isWatched ?? this.isWatched,
  );
}

class WatchlistItem {
  final String mediaUrl;
  final String mediaTitle;
  final String? mediaPoster;
  final String mediaType;
  final DateTime addedAt;
  final bool isFavorite;       // true = favorites, false = watchlist

  WatchlistItem({
    required this.mediaUrl,
    required this.mediaTitle,
    this.mediaPoster,
    required this.mediaType,
    required this.addedAt,
    this.isFavorite = false,
  });

  factory WatchlistItem.fromJson(Map<String, dynamic> json) => WatchlistItem(
    mediaUrl: json['mediaUrl'] as String,
    mediaTitle: json['mediaTitle'] as String,
    mediaPoster: json['mediaPoster'] as String?,
    mediaType: json['mediaType'] as String,
    addedAt: DateTime.parse(json['addedAt'] as String),
    isFavorite: json['isFavorite'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'mediaUrl': mediaUrl,
    'mediaTitle': mediaTitle,
    'mediaPoster': mediaPoster,
    'mediaType': mediaType,
    'addedAt': addedAt.toIso8601String(),
    'isFavorite': isFavorite,
  };

  String get storageKey => mediaUrl;
}