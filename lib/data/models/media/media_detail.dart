import 'media.dart';
import 'cast.dart';
import 'download_link.dart';

class MediaDetail extends Media {
  final String? synopsis;
  final List<Cast> cast;
  final List<String> comments;
  final List<DownloadLink> downloadLinks;

  MediaDetail({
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
    this.synopsis,
    this.cast = const [],
    this.comments = const [],
    this.downloadLinks = const [],
    super.type = 'unknown'
  });

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'synopsis': synopsis,
    'cast': cast.map((e) => e.toJson()).toList(),
    'comments': comments,
    'downloadLinks': downloadLinks.map((e) => e.toJson()).toList(),
  };
}