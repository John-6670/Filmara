class Media {
  final int? postId;
  final String title;
  final String? titleFa;
  final String? posterUrl;
  final String? backdropUrl;
  final String? year;
  final String? rating;
  final int? votes;
  final String? imdbId;
  final List<String> genres;
  final String? country;
  final int? time;
  final bool? subtitle;
  final bool? doubled;
  final String url;
  final String type; // 'movie' or 'series'

  Media({
    this.postId,
    required this.title,
    this.titleFa,
    this.posterUrl,
    this.backdropUrl,
    this.year,
    this.rating,
    this.votes,
    this.imdbId,
    this.genres = const [],
    this.country,
    this.time,
    this.subtitle,
    this.doubled,
    required this.url,
    this.type = 'unknown',
  });

  factory Media.fromJson(Map<String, dynamic> json) {
    return Media(
      postId: json['postId'] is int ? json['postId'] as int : int.tryParse('${json['postId'] ?? ''}'),
      title: json['title'] ?? '',
      titleFa: json['titleFa'],
      posterUrl: json['posterUrl'],
      backdropUrl: json['backdropUrl'],
      year: json['year'],
      rating: json['rating'],
      votes: json['votes'] is int ? json['votes'] as int : int.tryParse('${json['votes'] ?? ''}'),
      imdbId: json['imdbId'],
      genres: List<String>.from(json['genres'] ?? []),
      country: json['country'],
      time: json['time'],
      subtitle: json['subtitle'],
      doubled: json['doubled'],
      url: json['url'] ?? '',
      type: json['type'] ?? 'unknown',
    );
  }

  Map<String, dynamic> toJson() => {
    'postId': postId,
    'title': title,
    'titleFa': titleFa,
    'posterUrl': posterUrl,
    'backdropUrl': backdropUrl,
    'year': year,
    'rating': rating,
    'votes': votes,
    'imdbId': imdbId,
    'genres': genres,
    'country': country,
    'time': time,
    'subtitle': subtitle,
    'doubled': doubled,
    'url': url,
    'type': type,
  };
}
