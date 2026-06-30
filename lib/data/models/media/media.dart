class Media {
  final String title;
  final String? posterUrl;
  final String? backdropUrl;
  final String? year;
  final String? rating;
  final List<String> genres;
  final String? country;
  final int? time;
  final bool? subtitle;
  final bool? doubled;
  final String url;
  final String type; // 'movie' or 'series'

  Media({
    required this.title,
    this.posterUrl,
    this.backdropUrl,
    this.year,
    this.rating,
    this.genres = const [],
    this.country,
    this.time,
    this.subtitle,
    this.doubled,
    required this.url,
    this.type = 'unknown',
  });
}