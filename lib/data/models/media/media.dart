import 'package:hive/hive.dart';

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

  factory Media.fromJson(Map<String, dynamic> json) {
    return Media(
      title: json['title'],
      posterUrl: json['posterUrl'],
      backdropUrl: json['backdropUrl'],
      year: json['year'],
      rating: json['rating'],
      genres: List<String>.from(json['genres'] ?? []),
      country: json['country'],
      time: json['time'],
      subtitle: json['subtitle'],
      doubled: json['doubled'],
      url: json['url'],
      type: json['type'] ?? 'unknown',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'posterUrl': posterUrl,
    'backdropUrl': backdropUrl,
    'year': year,
    'rating': rating,
    'genres': genres,
    'country': country,
    'time': time,
    'subtitle': subtitle,
    'doubled': doubled,
    'url': url,
    'type': type,
  };
}