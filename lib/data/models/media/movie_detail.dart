import 'media_detail.dart';
import 'download_link.dart';
import 'cast.dart';

class MovieDetail extends MediaDetail {
  MovieDetail({
    super.postId,
    required super.title,
    super.titleFa,
    super.posterUrl,
    super.backdropUrl,
    super.year,
    super.rating,
    super.votes,
    super.imdbId,
    super.genres,
    super.time,
    super.country,
    super.subtitle,
    super.doubled,
    required super.url,
    super.synopsis,
    super.trailerUrl,
    super.cast,
    super.comments,
    super.downloadLinks,
  }) : super(type: 'movie');

  factory MovieDetail.fromJson(Map<String, dynamic> json) {
    return MovieDetail(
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
      synopsis: json['synopsis'],
      trailerUrl: json['trailerUrl'],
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