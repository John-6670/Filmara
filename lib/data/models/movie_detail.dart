import 'media_detail.dart';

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
}