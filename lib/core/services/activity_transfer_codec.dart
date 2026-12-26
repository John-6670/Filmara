import 'dart:convert';

import 'package:archive/archive.dart';

import '../../data/models/user/user_activity.dart';
import '../constants/app_constants.dart';

class ActivityBundle {
  final List<WatchedItem> watched;
  final List<WatchlistItem> watchlist;
  final List<WatchlistItem> favorites;

  const ActivityBundle({
    this.watched = const [],
    this.watchlist = const [],
    this.favorites = const [],
  });

  bool get isEmpty =>
      watched.isEmpty && watchlist.isEmpty && favorites.isEmpty;

  int get totalCount => watched.length + watchlist.length + favorites.length;
}

class ActivityImportResult {
  final int addedWatched;
  final int addedWatchlist;
  final int addedFavorites;
  final int skippedExisting;

  const ActivityImportResult({
    this.addedWatched = 0,
    this.addedWatchlist = 0,
    this.addedFavorites = 0,
    this.skippedExisting = 0,
  });

  int get totalAdded => addedWatched + addedWatchlist + addedFavorites;
}

class ActivityTransferCodec {
  static const String _magic = 'FMR1';
  static const int _version = 1;

  static String _compactUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith(AppConstants.baseurl)) {
      return url.substring(AppConstants.baseurl.length);
    }
    return url;
  }

  static String _expandUrl(String raw) {
    if (raw.isEmpty) return raw;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '${AppConstants.baseurl}${raw.startsWith('/') ? raw : '/$raw'}';
  }

  static String _compactImg(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith(AppConstants.cdnUrl)) {
      return url.substring(AppConstants.cdnUrl.length);
    }
    return url;
  }

  static String? _expandImg(dynamic raw) {
    final s = raw?.toString() ?? '';
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    return '${AppConstants.cdnUrl}${s.startsWith('/') ? s : '/$s'}';
  }

  /// Compresses and splits an [ActivityBundle] into QR-friendly chunks:
  /// `FMR1|<index>/<total>|<base64url-zlib-json>`
  static List<String> encodeToQrChunks(
    ActivityBundle bundle, {
    int maxChunkDataLength = 900,
  }) {
    final movies = <List<dynamic>>[];
    final seriesGrouped = <String, Map<String, dynamic>>{};

    for (final item in bundle.watched) {
      if (!item.isWatched) continue;
      if (item.mediaType == 'series') {
        final key = item.mediaUrl;
        final group = seriesGrouped.putIfAbsent(
          key,
          () => {
            'u': _compactUrl(item.mediaUrl),
            if (item.postId != null) 'i': item.postId,
            't': item.mediaTitle,
            if (item.mediaPoster != null && item.mediaPoster!.isNotEmpty)
              'p': _compactImg(item.mediaPoster),
            if (item.totalEpisodes != null && item.totalEpisodes! > 0)
              'n': item.totalEpisodes,
            'e': <List<dynamic>>[],
          },
        );
        final prevTotal = (group['n'] as int?) ?? 0;
        if ((item.totalEpisodes ?? 0) > prevTotal) {
          group['n'] = item.totalEpisodes;
        }
        (group['e'] as List<List<dynamic>>).add([
          item.episodeId ?? '',
          item.watchedAt.millisecondsSinceEpoch,
          item.seasonLabel ?? '',
          item.episodeLabel ?? '',
        ]);
      } else {
        movies.add([
          _compactUrl(item.mediaUrl),
          item.postId,
          item.mediaTitle,
          _compactImg(item.mediaPoster),
          item.watchedAt.millisecondsSinceEpoch,
        ]);
      }
    }

    final watchlist = bundle.watchlist
        .map((w) => [
              _compactUrl(w.mediaUrl),
              w.postId,
              w.mediaTitle,
              _compactImg(w.mediaPoster),
              w.mediaType == 'series' ? 's' : 'm',
              w.addedAt.millisecondsSinceEpoch,
            ])
        .toList();

    final favorites = bundle.favorites
        .map((f) => [
              _compactUrl(f.mediaUrl),
              f.postId,
              f.mediaTitle,
              _compactImg(f.mediaPoster),
              f.mediaType == 'series' ? 's' : 'm',
              f.addedAt.millisecondsSinceEpoch,
            ])
        .toList();

    final payloadMap = <String, dynamic>{
      'v': _version,
      if (movies.isNotEmpty) 'm': movies,
      if (seriesGrouped.isNotEmpty) 's': seriesGrouped.values.toList(),
      if (watchlist.isNotEmpty) 'w': watchlist,
      if (favorites.isNotEmpty) 'f': favorites,
    };

    final jsonBytes = utf8.encode(jsonEncode(payloadMap));
    final compressed = const ZLibEncoder().encode(jsonBytes);
    final encoded = base64UrlEncode(compressed);

    if (encoded.isEmpty) {
      return ['$_magic|1/1|'];
    }

    final chunkLen = maxChunkDataLength > 0 ? maxChunkDataLength : 900;
    final total = (encoded.length / chunkLen).ceil();
    final chunks = <String>[];
    for (var i = 0; i < total; i++) {
      final start = i * chunkLen;
      final end = (start + chunkLen).clamp(0, encoded.length);
      chunks.add('$_magic|${i + 1}/$total|${encoded.substring(start, end)}');
    }
    return chunks;
  }

  /// Parses a single QR chunk string into `(index, total, data)`.
  /// Returns null if the QR code is not a valid Filmara backup chunk.
  static ({int index, int total, String data})? parseChunk(String raw) {
    final trimmed = raw.trim();
    final parts = trimmed.split('|');
    if (parts.length != 3 || parts[0] != _magic) return null;

    final ratio = parts[1].split('/');
    if (ratio.length != 2) return null;

    final index = int.tryParse(ratio[0]);
    final total = int.tryParse(ratio[1]);
    if (index == null || total == null || total < 1 || index < 1 || index > total) {
      return null;
    }

    return (index: index, total: total, data: parts[2]);
  }

  /// Reassembles chunks `1..total` and decodes them into an [ActivityBundle].
  static ActivityBundle decodeFromChunks(Map<int, String> chunks, int total) {
    final buffer = StringBuffer();
    for (var i = 1; i <= total; i++) {
      final part = chunks[i];
      if (part == null) {
        throw FormatException('کد QR ناقص است (بخش $i از $total یافت نشد)');
      }
      buffer.write(part);
    }

    final compressed = base64Url.decode(buffer.toString());
    final jsonBytes = const ZLibDecoder().decodeBytes(compressed);
    final decoded = jsonDecode(utf8.decode(jsonBytes));
    if (decoded is! Map) {
      throw const FormatException('فرمت داده پشتیبان نامعتبر است');
    }

    final watched = <WatchedItem>[];

    final rawMovies = decoded['m'];
    if (rawMovies is List) {
      for (final entry in rawMovies) {
        if (entry is! List || entry.length < 5) continue;
        final url = _expandUrl(entry[0]?.toString() ?? '');
        if (url.isEmpty) continue;
        final ts = entry[4] is int
            ? entry[4] as int
            : int.tryParse('${entry[4] ?? ''}');
        watched.add(
          WatchedItem(
            mediaUrl: url,
            postId: entry[1] is int
                ? entry[1] as int
                : int.tryParse('${entry[1] ?? ''}'),
            mediaTitle: entry[2]?.toString() ?? '',
            mediaPoster: _expandImg(entry[3]),
            mediaType: 'movie',
            watchedAt: ts != null
                ? DateTime.fromMillisecondsSinceEpoch(ts)
                : DateTime.now(),
            isWatched: true,
          ),
        );
      }
    }

    final rawSeries = decoded['s'];
    if (rawSeries is List) {
      for (final group in rawSeries) {
        if (group is! Map) continue;
        final url = _expandUrl(group['u']?.toString() ?? '');
        if (url.isEmpty) continue;
        final postId = group['i'] is int
            ? group['i'] as int
            : int.tryParse('${group['i'] ?? ''}');
        final title = group['t']?.toString() ?? '';
        final poster = _expandImg(group['p']);
        final totalEps = group['n'] is int
            ? group['n'] as int
            : int.tryParse('${group['n'] ?? ''}');

        final rawEps = group['e'];
        if (rawEps is List) {
          for (final ep in rawEps) {
            if (ep is! List || ep.length < 2) continue;
            final epId = ep[0]?.toString() ?? '';
            final ts = ep[1] is int
                ? ep[1] as int
                : int.tryParse('${ep[1] ?? ''}');
            final sLabel = ep.length > 2 ? ep[2]?.toString() : null;
            final epLabel = ep.length > 3 ? ep[3]?.toString() : null;

            watched.add(
              WatchedItem(
                mediaUrl: url,
                postId: postId,
                mediaTitle: title,
                mediaPoster: poster,
                mediaType: 'series',
                watchedAt: ts != null
                    ? DateTime.fromMillisecondsSinceEpoch(ts)
                    : DateTime.now(),
                episodeId: epId.isNotEmpty ? epId : null,
                seasonLabel:
                    (sLabel != null && sLabel.isNotEmpty) ? sLabel : null,
                episodeLabel:
                    (epLabel != null && epLabel.isNotEmpty) ? epLabel : null,
                totalEpisodes: totalEps,
                isWatched: true,
              ),
            );
          }
        }
      }
    }

    List<WatchlistItem> parseList(dynamic rawList, {required bool isFavorite}) {
      final out = <WatchlistItem>[];
      if (rawList is! List) return out;
      for (final entry in rawList) {
        if (entry is! List || entry.length < 6) continue;
        final url = _expandUrl(entry[0]?.toString() ?? '');
        if (url.isEmpty) continue;
        final ts = entry[5] is int
            ? entry[5] as int
            : int.tryParse('${entry[5] ?? ''}');
        out.add(
          WatchlistItem(
            mediaUrl: url,
            postId: entry[1] is int
                ? entry[1] as int
                : int.tryParse('${entry[1] ?? ''}'),
            mediaTitle: entry[2]?.toString() ?? '',
            mediaPoster: _expandImg(entry[3]),
            mediaType: entry[4]?.toString() == 's' ? 'series' : 'movie',
            addedAt: ts != null
                ? DateTime.fromMillisecondsSinceEpoch(ts)
                : DateTime.now(),
            isFavorite: isFavorite,
          ),
        );
      }
      return out;
    }

    return ActivityBundle(
      watched: watched,
      watchlist: parseList(decoded['w'], isFavorite: false),
      favorites: parseList(decoded['f'], isFavorite: true),
    );
  }

  /// Decodes a single chunk or newline-separated multi-chunk backup text.
  static ActivityBundle decodeFromText(String raw) {
    final lines = raw
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      throw const FormatException('کد پشتیبان خالی است');
    }

    final chunks = <int, String>{};
    int? expectedTotal;
    for (final line in lines) {
      final parsed = parseChunk(line);
      if (parsed == null) {
        throw const FormatException('فرمت کد پشتیبان نامعتبر است');
      }
      expectedTotal ??= parsed.total;
      if (parsed.total != expectedTotal) {
        throw const FormatException('بخش‌های کد پشتیبان با هم سازگار نیستند');
      }
      chunks[parsed.index] = parsed.data;
    }

    return decodeFromChunks(chunks, expectedTotal!);
  }
}
