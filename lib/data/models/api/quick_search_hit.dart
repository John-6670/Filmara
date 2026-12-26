import '../../../core/constants/app_constants.dart';
import '../../../core/utils/utils.dart';
import '../media/media.dart';

class QuickSearchHit {
  final String kind; // 'post' | 'term'
  final String? type; // 'post' (movie) | 'series'
  final int? postId;
  final String title;
  final String? titleFa;
  final String url;
  final String? image;
  final double? rating;
  final int? votes;
  final int? year;
  final String? imdbId;
  final bool? isDubbled;
  final bool? isHardsub;
  final int? releaseDate;
  final int? modifiedAt;
  final List<int> genresIds;
  final List<int> countryIds;
  final List<int> categoryIds;

  const QuickSearchHit({
    required this.kind,
    this.type,
    this.postId,
    required this.title,
    this.titleFa,
    required this.url,
    this.image,
    this.rating,
    this.votes,
    this.year,
    this.imdbId,
    this.isDubbled,
    this.isHardsub,
    this.releaseDate,
    this.modifiedAt,
    this.genresIds = const [],
    this.countryIds = const [],
    this.categoryIds = const [],
  });

  bool get isPost => kind == 'post';

  factory QuickSearchHit.fromJson(Map<String, dynamic> json) {
    return QuickSearchHit(
      kind: (json['_kind'] ?? 'post').toString(),
      type: json['type']?.toString(),
      postId: _toInt(json['post_id']),
      title: (json['title'] ?? '').toString(),
      titleFa: json['title_fa']?.toString(),
      url: (json['url'] ?? '').toString(),
      image: json['image']?.toString(),
      rating: _toDouble(json['rating']),
      votes: _toInt(json['votes']),
      year: _toInt(json['year']),
      imdbId: json['imdb_id']?.toString(),
      isDubbled: _toBool(json['is_dubbled']),
      isHardsub: _toBool(json['is_hardsub']),
      releaseDate: _toInt(json['release_date']),
      modifiedAt: _toInt(json['modified_at']),
      genresIds: _toIntList(json['genres_ids']),
      countryIds: _toIntList(json['country_ids']),
      categoryIds: _toIntList(json['category_ids']),
    );
  }

  Media toMedia() {
    final fullUrl = url.startsWith('http://') || url.startsWith('https://')
        ? url
        : '${AppConstants.baseurl}${url.startsWith('/') ? url : '/$url'}';

    final cleanTitleFa = titleFa != null && titleFa!.trim().isNotEmpty
        ? decodeEntities(titleFa!).trim()
        : null;

    final poster = image != null && image!.trim().isNotEmpty
        ? resolveImage(image)
        : null;

    final formattedRating = rating != null && rating! > 0
        ? rating!.toStringAsFixed(1)
        : null;

    return Media(
      postId: postId,
      title: decodeEntities(title).trim(),
      titleFa: cleanTitleFa,
      posterUrl: poster != null && poster.isNotEmpty ? poster : null,
      url: fullUrl,
      type: type == 'series' ? 'series' : 'movie',
      subtitle: isHardsub,
      doubled: isDubbled,
      year: year != null && year! > 0 ? year.toString() : null,
      rating: formattedRating,
      votes: votes,
      imdbId: imdbId != null && imdbId!.trim().isNotEmpty ? imdbId!.trim() : null,
    );
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) {
      final s = v.trim();
      if (s.isEmpty) return null;
      return int.tryParse(s) ?? double.tryParse(s)?.toInt();
    }
    return null;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) {
      final s = v.trim();
      if (s.isEmpty) return null;
      return double.tryParse(s);
    }
    return null;
  }

  static bool? _toBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      if (s == 'true' || s == '1') return true;
      if (s == 'false' || s == '0') return false;
    }
    return null;
  }

  static List<int> _toIntList(dynamic v) {
    if (v is! List) return const [];
    final out = <int>[];
    for (final item in v) {
      final parsed = _toInt(item);
      if (parsed != null) out.add(parsed);
    }
    return out;
  }
}
