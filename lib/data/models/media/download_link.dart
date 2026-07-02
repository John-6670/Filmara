class DownloadLink {
  final String type;
  final String quality;
  final String url;
  final String? season;
  final String? episode;

  const DownloadLink({
    required this.type,
    required this.quality,
    required this.url,
    this.season,
    this.episode,
  });

  factory DownloadLink.fromJson(Map<String, dynamic> json) {
    return DownloadLink(
      type: json['type'],
      quality: json['quality'],
      url: json['url'],
      season: json['season'],
      episode: json['episode'],
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'quality': quality,
    'url': url,
    'season': season,
    'episode': episode,
  };
}