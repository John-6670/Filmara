import 'media_detail.dart';
import 'download_link.dart';
import 'cast.dart';

class MovieDetail extends MediaDetail {
  MovieDetail({
    required super.title,
    super.posterUrl,
    super.backdropUrl,
    super.year,
    super.rating,
    super.genres,
    super.time,
    super.country,
    super.subtitle,
    super.doubled,
    required super.url,
    super.synopsis,
    super.cast,
    super.comments,
    super.downloadLinks,
  }) : super(type: 'movie');

  factory MovieDetail.fromJson(Map<String, dynamic> json) {
    return MovieDetail(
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
      synopsis: json['synopsis'],
      cast: (json['cast'] as List? ?? [])
          .map((e) => Cast.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      comments: List<String>.from(json['comments'] ?? []),
      downloadLinks: (json['downloadLinks'] as List? ?? [])
          .map((e) => DownloadLink.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'synopsis': synopsis,
    'cast': cast.map((e) => e.toJson()).toList(),
    'comments': comments,
    'downloadLinks': downloadLinks.map((e) => e.toJson()).toList(),
  };
}