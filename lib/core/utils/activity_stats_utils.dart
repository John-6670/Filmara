import '../../../data/models/media/media_detail.dart';
import '../../../data/models/user/user_activity.dart';

const int defaultMovieMinutes = 110;
const int defaultEpisodeMinutes = 45;

int totalEstimatedWatchMinutes(
  List<WatchedItem> watched,
  Map<String, MediaDetail> cachedDetails,
) {
  int total = 0;
  for (final item in watched) {
    if (!item.isWatched) continue;
    final detail = cachedDetails[item.mediaUrl];
    if (detail?.time != null && detail!.time! > 0) {
      total += detail.time!;
    } else if (item.mediaType == 'series') {
      total += defaultEpisodeMinutes;
    } else {
      total += defaultMovieMinutes;
    }
  }
  return total;
}

List<MapEntry<String, int>> topGenres(
  List<WatchedItem> watched,
  Map<String, MediaDetail> cachedDetails, {
  int limit = 5,
}) {
  final counts = <String, int>{};
  final seenMedia = <String>{};

  for (final item in watched) {
    if (!item.isWatched) continue;
    if (!seenMedia.add(item.mediaUrl)) continue;
    final detail = cachedDetails[item.mediaUrl];
    if (detail == null) continue;
    for (final g in detail.genres) {
      final clean = g.trim();
      if (clean.isNotEmpty) {
        counts[clean] = (counts[clean] ?? 0) + 1;
      }
    }
  }

  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return sorted.take(limit).toList();
}

const List<String> _persianMonths = [
  'ژانویه',
  'فوریه',
  'مارس',
  'آوریل',
  'می',
  'ژوئن',
  'جولای',
  'اوت',
  'سپتامبر',
  'اکتبر',
  'نوامبر',
  'دسامبر',
];

List<({String label, int count})> monthlyActivity(
  List<WatchedItem> watched, {
  DateTime? now,
  int months = 6,
}) {
  final ref = now ?? DateTime.now();
  final buckets = <String, int>{};
  final orderedKeys = <({String key, String label})>[];

  for (var i = months - 1; i >= 0; i--) {
    final dt = DateTime(ref.year, ref.month - i, 1);
    final key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
    orderedKeys.add((key: key, label: _persianMonths[dt.month - 1]));
    buckets[key] = 0;
  }

  for (final item in watched) {
    if (!item.isWatched) continue;
    final key =
        '${item.watchedAt.year}-${item.watchedAt.month.toString().padLeft(2, '0')}';
    if (buckets.containsKey(key)) {
      buckets[key] = buckets[key]! + 1;
    }
  }

  return orderedKeys
      .map((e) => (label: e.label, count: buckets[e.key] ?? 0))
      .toList();
}

double averageSeriesCompletionRate(List<SeriesProgress> seriesList) {
  if (seriesList.isEmpty) return 0.0;
  final sum = seriesList.fold<double>(0.0, (acc, s) => acc + s.progress);
  return (sum / seriesList.length).clamp(0.0, 1.0);
}

String formatWatchDurationFa(int totalMinutes) {
  if (totalMinutes <= 0) return '۰ دقیقه';
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;
  if (hours == 0) return '$mins دقیقه';
  if (mins == 0) return '$hours ساعت';
  return '$hours ساعت و $mins دقیقه';
}
