import 'media.dart';

class Movie extends Media {
  Movie({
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
  }) : super(type: 'movie');
}