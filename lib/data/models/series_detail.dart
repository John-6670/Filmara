import 'media_detail.dart';

class SeriesDetail extends MediaDetail {
  final int? seasons;
  final int? episodes;
  final String? status;

  SeriesDetail({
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
    this.seasons,
    this.episodes,
    this.status,
    super.synopsis,
    super.cast,
    super.comments,
    super.downloadLinks,
  }) : super(type: 'series');
}