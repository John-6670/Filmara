import 'movie.dart';

class MovieDetail extends Movie {
  final String? synopsis;
  final List<String> cast;
  final List<String> comments;
  final List<DownloadLink> downloadLinks;

  MovieDetail({
    required super.title,
    super.posterUrl,
    super.backdropUrl,
    super.year,
    super.rating,
    super.genres,
    super.country,
    super.time,
    super.subtitle,
    super.doubled,
    required super.url,
    this.synopsis,
    this.cast = const [],
    this.comments = const [],
    this.downloadLinks = const [],
  });
}

class DownloadLink {
  final String type;
  final String quality;
  final String url;
  final String? size;

  DownloadLink({required this.type, required this.quality, required this.url, this.size});
}