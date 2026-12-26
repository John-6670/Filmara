import 'media.dart';
import 'cast.dart';
import 'download_link.dart';

class MediaDetail extends Media {
  final String? synopsis;
  final String? trailerUrl;
  final List<Cast> cast;
  final List<String> comments;
  final List<DownloadLink> downloadLinks;

  MediaDetail({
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
    this.synopsis,
    this.trailerUrl,
    this.cast = const [],
    this.comments = const [],
    this.downloadLinks = const [],
    super.type = 'unknown'
  });

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'synopsis': synopsis,
    'trailerUrl': trailerUrl,
    'cast': cast.map((e) => e.toJson()).toList(),
    'comments': comments,
    'downloadLinks': downloadLinks.map((e) => e.toJson()).toList(),
  };
}