import 'dart:convert';
import 'dart:typed_data';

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
  static const String _magicV1 = 'FMR1';
  static const String _magicV2 = 'FMR2';
  static const String _fileMagic = 'FMR2F|';
  static const int _versionV2 = 2;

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

  static String _encodeRanges(List<int> nums) {
    if (nums.isEmpty) return '';
    final sorted = nums.toSet().toList()..sort();
    final parts = <String>[];
    int start = sorted.first;
    int end = start;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] == end + 1) {
        end = sorted[i];
      } else {
        parts.add(start == end ? '$start' : '$start-$end');
        start = sorted[i];
        end = start;
      }
    }
    parts.add(start == end ? '$start' : '$start-$end');
    return parts.join(',');
  }

  static List<int> _decodeRanges(String raw) {
    final out = <int>[];
    if (raw.isEmpty) return out;
    for (final part in raw.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.contains('-')) {
        final bounds = trimmed.split('-');
        if (bounds.length == 2) {
          final a = int.tryParse(bounds[0]);
          final b = int.tryParse(bounds[1]);
          if (a != null && b != null && b >= a) {
            for (var i = a; i <= b; i++) {
              out.add(i);
            }
          }
        }
      } else {
        final n = int.tryParse(trimmed);
        if (n != null) out.add(n);
      }
    }
    return out;
  }

  static Map<String, dynamic> _buildV2Payload(
    ActivityBundle bundle, {
    bool lite = false,
  }) {
    final mediaTable = <List<dynamic>>[];
    final mediaIdxByUrl = <String, int>{};

    int internMedia({
      required String url,
      int? postId,
      required String title,
      String? poster,
      required String mediaType,
    }) {
      final existing = mediaIdxByUrl[url];
      if (existing != null) {
        final row = mediaTable[existing];
        if (row[1] == null && postId != null) row[1] = postId;
        if ((row[2] as String).isEmpty && title.isNotEmpty) row[2] = title;
        if (!lite && (row[3] as String).isEmpty && poster != null && poster.isNotEmpty) {
          row[3] = _compactImg(poster);
        }
        return existing;
      }
      final idx = mediaTable.length;
      mediaTable.add([
        _compactUrl(url),
        postId,
        title,
        lite ? '' : _compactImg(poster),
        mediaType == 'series' ? 's' : 'm',
      ]);
      mediaIdxByUrl[url] = idx;
      return idx;
    }

    final movies = <List<dynamic>>[];
    final seriesMap = <int, _V2SeriesAcc>{};

    for (final item in bundle.watched) {
      if (!item.isWatched) continue;
      final idx = internMedia(
        url: item.mediaUrl,
        postId: item.postId,
        title: item.mediaTitle,
        poster: item.mediaPoster,
        mediaType: item.mediaType,
      );
      final epochSec = item.watchedAt.millisecondsSinceEpoch ~/ 1000;
      if (item.mediaType == 'series') {
        final acc = seriesMap.putIfAbsent(idx, () => _V2SeriesAcc());
        if ((item.totalEpisodes ?? 0) > acc.totalEpisodes) {
          acc.totalEpisodes = item.totalEpisodes!;
        }
        if (epochSec > acc.lastEpochSec) {
          acc.lastEpochSec = epochSec;
        }
        final epId = item.episodeId?.trim() ?? '';
        final m = RegExp(r'^S(\d+)E(\d+)$', caseSensitive: false).firstMatch(epId);
        if (m != null) {
          final s = int.tryParse(m.group(1)!);
          final e = int.tryParse(m.group(2)!);
          if (s != null && e != null) {
            acc.seasons.putIfAbsent(s, () => []).add(e);
            continue;
          }
        }
        if (epId.isNotEmpty) {
          acc.extraIds.add(epId);
        }
      } else {
        movies.add([idx, epochSec]);
      }
    }

    final seriesRows = <List<dynamic>>[];
    seriesMap.forEach((idx, acc) {
      final sortedSeasons = acc.seasons.keys.toList()..sort();
      final encodedSeasons = sortedSeasons
          .map((s) => '$s:${_encodeRanges(acc.seasons[s]!)}')
          .join(';');
      seriesRows.add([
        idx,
        acc.totalEpisodes,
        acc.lastEpochSec,
        encodedSeasons,
        if (acc.extraIds.isNotEmpty) acc.extraIds.toList(),
      ]);
    });

    final watchlist = bundle.watchlist
        .map((w) => [
              internMedia(
                url: w.mediaUrl,
                postId: w.postId,
                title: w.mediaTitle,
                poster: w.mediaPoster,
                mediaType: w.mediaType,
              ),
              w.addedAt.millisecondsSinceEpoch ~/ 1000,
            ])
        .toList();

    final favorites = bundle.favorites
        .map((f) => [
              internMedia(
                url: f.mediaUrl,
                postId: f.postId,
                title: f.mediaTitle,
                poster: f.mediaPoster,
                mediaType: f.mediaType,
              ),
              f.addedAt.millisecondsSinceEpoch ~/ 1000,
            ])
        .toList();

    return <String, dynamic>{
      'v': _versionV2,
      'm': mediaTable,
      if (movies.isNotEmpty) 'wm': movies,
      if (seriesRows.isNotEmpty) 'ws': seriesRows,
      if (watchlist.isNotEmpty) 'w': watchlist,
      if (favorites.isNotEmpty) 'f': favorites,
    };
  }

  /// Compresses and splits an [ActivityBundle] into compact `FMR2` QR chunks.
  static List<String> encodeToQrChunks(
    ActivityBundle bundle, {
    int maxChunkDataLength = 900,
    bool lite = false,
  }) {
    final payload = _buildV2Payload(bundle, lite: lite);
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = const ZLibEncoder().encode(jsonBytes);
    final encoded = base64UrlEncode(compressed);

    if (encoded.isEmpty) {
      return ['$_magicV2|1/1|'];
    }

    final chunkLen = maxChunkDataLength > 0 ? maxChunkDataLength : 900;
    final total = (encoded.length / chunkLen).ceil();
    final chunks = <String>[];
    for (var i = 0; i < total; i++) {
      final start = i * chunkLen;
      final end = (start + chunkLen).clamp(0, encoded.length);
      chunks.add('$_magicV2|${i + 1}/$total|${encoded.substring(start, end)}');
    }
    return chunks;
  }

  /// Encodes an [ActivityBundle] into `.filmara` file bytes (`FMR2F|` + zlib).
  static Uint8List encodeToFileBytes(
    ActivityBundle bundle, {
    bool lite = false,
  }) {
    final payload = _buildV2Payload(bundle, lite: lite);
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = const ZLibEncoder().encode(jsonBytes);
    final header = utf8.encode(_fileMagic);
    final out = Uint8List(header.length + compressed.length);
    out.setRange(0, header.length, header);
    out.setRange(header.length, out.length, compressed);
    return out;
  }

  /// Decodes `.filmara` file bytes back into an [ActivityBundle].
  static ActivityBundle decodeFromFileBytes(Uint8List bytes) {
    final header = utf8.encode(_fileMagic);
    if (bytes.length > header.length) {
      var matches = true;
      for (var i = 0; i < header.length; i++) {
        if (bytes[i] != header[i]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        final compressed = bytes.sublist(header.length);
        final jsonBytes = const ZLibDecoder().decodeBytes(compressed);
        final decoded = jsonDecode(utf8.decode(jsonBytes));
        if (decoded is Map) {
          return _decodeMap(Map<String, dynamic>.from(decoded));
        }
      }
    }

    // Fallback: try decoding as text chunks.
    final text = utf8.decode(bytes, allowMalformed: true);
    return decodeFromText(text);
  }

  /// Parses a single QR chunk string (`FMR1` or `FMR2`).
  static ({int index, int total, String data, String magic})? parseChunk(
    String raw,
  ) {
    final trimmed = raw.trim();
    final parts = trimmed.split('|');
    if (parts.length != 3) return null;
    final magic = parts[0];
    if (magic != _magicV1 && magic != _magicV2) return null;

    final ratio = parts[1].split('/');
    if (ratio.length != 2) return null;

    final index = int.tryParse(ratio[0]);
    final total = int.tryParse(ratio[1]);
    if (index == null || total == null || total < 1 || index < 1 || index > total) {
      return null;
    }

    return (index: index, total: total, data: parts[2], magic: magic);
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

    return _decodeMap(Map<String, dynamic>.from(decoded));
  }

  static ActivityBundle _decodeMap(Map<String, dynamic> decoded) {
    final version = decoded['v'];
    if (version == _versionV2) {
      return _decodeV2(decoded);
    }
    return _decodeV1(decoded);
  }

  static ActivityBundle _decodeV2(Map<String, dynamic> decoded) {
    final rawTable = decoded['m'];
    final mediaRows = <List<dynamic>>[];
    if (rawTable is List) {
      for (final r in rawTable) {
        if (r is List && r.length >= 5) {
          mediaRows.add(r);
        }
      }
    }

    ({String url, int? postId, String title, String? poster, String type})?
        lookup(dynamic rawIdx) {
      final idx = rawIdx is int ? rawIdx : int.tryParse('$rawIdx');
      if (idx == null || idx < 0 || idx >= mediaRows.length) return null;
      final row = mediaRows[idx];
      final url = _expandUrl(row[0]?.toString() ?? '');
      if (url.isEmpty) return null;
      return (
        url: url,
        postId: row[1] is int ? row[1] as int : int.tryParse('${row[1] ?? ''}'),
        title: row[2]?.toString() ?? '',
        poster: _expandImg(row[3]),
        type: row[4]?.toString() == 's' ? 'series' : 'movie',
      );
    }

    final watched = <WatchedItem>[];

    final rawMovies = decoded['wm'];
    if (rawMovies is List) {
      for (final entry in rawMovies) {
        if (entry is! List || entry.length < 2) continue;
        final m = lookup(entry[0]);
        if (m == null) continue;
        final sec = entry[1] is int
            ? entry[1] as int
            : int.tryParse('${entry[1] ?? ''}');
        watched.add(
          WatchedItem(
            mediaUrl: m.url,
            postId: m.postId,
            mediaTitle: m.title,
            mediaPoster: m.poster,
            mediaType: 'movie',
            watchedAt: sec != null
                ? DateTime.fromMillisecondsSinceEpoch(sec * 1000)
                : DateTime.now(),
            isWatched: true,
          ),
        );
      }
    }

    final rawSeries = decoded['ws'];
    if (rawSeries is List) {
      for (final entry in rawSeries) {
        if (entry is! List || entry.length < 4) continue;
        final m = lookup(entry[0]);
        if (m == null) continue;
        final totalEps = entry[1] is int
            ? entry[1] as int
            : int.tryParse('${entry[1] ?? ''}');
        final sec = entry[2] is int
            ? entry[2] as int
            : int.tryParse('${entry[2] ?? ''}');
        final watchedAt = sec != null
            ? DateTime.fromMillisecondsSinceEpoch(sec * 1000)
            : DateTime.now();
        final seasonStr = entry[3]?.toString() ?? '';
        if (seasonStr.isNotEmpty) {
          for (final seg in seasonStr.split(';')) {
            final kv = seg.split(':');
            if (kv.length != 2) continue;
            final sNum = int.tryParse(kv[0]);
            if (sNum == null) continue;
            final sCode = sNum.toString().padLeft(2, '0');
            for (final epNum in _decodeRanges(kv[1])) {
              final eCode = epNum.toString().padLeft(2, '0');
              watched.add(
                WatchedItem(
                  mediaUrl: m.url,
                  postId: m.postId,
                  mediaTitle: m.title,
                  mediaPoster: m.poster,
                  mediaType: 'series',
                  watchedAt: watchedAt,
                  episodeId: 'S${sCode}E$eCode',
                  seasonLabel: 'فصل $sNum',
                  episodeLabel: 'فصل $sNum • قسمت $epNum',
                  totalEpisodes: (totalEps != null && totalEps > 0) ? totalEps : null,
                  isWatched: true,
                ),
              );
            }
          }
        }
        if (entry.length > 4 && entry[4] is List) {
          for (final extra in entry[4] as List) {
            final epId = extra?.toString() ?? '';
            if (epId.isEmpty) continue;
            watched.add(
              WatchedItem(
                mediaUrl: m.url,
                postId: m.postId,
                mediaTitle: m.title,
                mediaPoster: m.poster,
                mediaType: 'series',
                watchedAt: watchedAt,
                episodeId: epId,
                totalEpisodes: (totalEps != null && totalEps > 0) ? totalEps : null,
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
        if (entry is! List || entry.length < 2) continue;
        final m = lookup(entry[0]);
        if (m == null) continue;
        final sec = entry[1] is int
            ? entry[1] as int
            : int.tryParse('${entry[1] ?? ''}');
        out.add(
          WatchlistItem(
            mediaUrl: m.url,
            postId: m.postId,
            mediaTitle: m.title,
            mediaPoster: m.poster,
            mediaType: m.type,
            addedAt: sec != null
                ? DateTime.fromMillisecondsSinceEpoch(sec * 1000)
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

  static ActivityBundle _decodeV1(Map<String, dynamic> decoded) {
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
    String? expectedMagic;
    for (final line in lines) {
      final parsed = parseChunk(line);
      if (parsed == null) {
        throw const FormatException('فرمت کد پشتیبان نامعتبر است');
      }
      expectedTotal ??= parsed.total;
      expectedMagic ??= parsed.magic;
      if (parsed.total != expectedTotal || parsed.magic != expectedMagic) {
        throw const FormatException('بخش‌های کد پشتیبان با هم سازگار نیستند');
      }
      chunks[parsed.index] = parsed.data;
    }

    return decodeFromChunks(chunks, expectedTotal!);
  }
}

class _V2SeriesAcc {
  int totalEpisodes = 0;
  int lastEpochSec = 0;
  final Map<int, List<int>> seasons = {};
  final Set<String> extraIds = {};
}
