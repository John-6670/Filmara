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
  static const String _magicV3 = 'FMR3';
  static const String _fileMagic = 'FMR2F|';
  static const String _fileMagicV3 = 'FMR3F|';
  static const int _versionV2 = 2;
  static const int _versionV3 = 3;

  /// ISO/IEC 18004 QR Version 40 Level-L holds up to 4,296 Alphanumeric chars.
  /// Leaving headroom for the `FMR3:99/99:` header fits the most data per QR.
  static const int maxQrAlphaChunkDataLength = 4200;

  static const String _base45Alphabet =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ \$%*+-./:';
  static final RegExp _base45Regex = RegExp(r'^[0-9A-Z $%*+\-./:]+$');
  static final RegExp _leadingIdRegex = RegExp(r'^/(\d+)/');
  static final RegExp _fmr3ChunkRegex = RegExp(r'^FMR3:(\d+)/(\d+):(.*)$');

  static String _base45Encode(List<int> bytes) {
    final out = StringBuffer();
    for (var i = 0; i < bytes.length; i += 2) {
      if (i + 1 < bytes.length) {
        final x = (bytes[i] << 8) + bytes[i + 1];
        final e = x ~/ (45 * 45);
        final rem = x % (45 * 45);
        final d = rem ~/ 45;
        final c = rem % 45;
        out
          ..write(_base45Alphabet[c])
          ..write(_base45Alphabet[d])
          ..write(_base45Alphabet[e]);
      } else {
        final x = bytes[i];
        final d = x ~/ 45;
        final c = x % 45;
        out
          ..write(_base45Alphabet[c])
          ..write(_base45Alphabet[d]);
      }
    }
    return out.toString();
  }

  static Uint8List _base45Decode(String input) {
    final out = <int>[];
    for (var i = 0; i < input.length; i += 3) {
      final remaining = input.length - i;
      if (remaining < 2) {
        throw const FormatException('کد Base45 ناقص است');
      }
      final c = _base45Alphabet.indexOf(input[i]);
      final d = _base45Alphabet.indexOf(input[i + 1]);
      if (c < 0 || d < 0) {
        throw const FormatException('کاراکتر نامعتبر در کد Base45');
      }
      if (remaining >= 3) {
        final e = _base45Alphabet.indexOf(input[i + 2]);
        if (e < 0) {
          throw const FormatException('کاراکتر نامعتبر در کد Base45');
        }
        final x = c + d * 45 + e * 45 * 45;
        if (x > 0xFFFF) {
          throw const FormatException('مقدار نامعتبر در کد Base45');
        }
        out
          ..add(x >> 8)
          ..add(x & 0xFF);
      } else {
        final x = c + d * 45;
        if (x > 0xFF) {
          throw const FormatException('مقدار نامعتبر در کد Base45');
        }
        out.add(x);
      }
    }
    return Uint8List.fromList(out);
  }

  static int? _extractPostIdFromPath(String compactUrl) {
    final match = _leadingIdRegex.firstMatch(compactUrl);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  static String _titleFromUrl(String compactUrl) {
    final parts = compactUrl
        .split('/')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return compactUrl;
    var slug = parts.last;
    try {
      slug = Uri.decodeComponent(slug);
    } catch (_) {}
    final words = slug
        .replaceAll(RegExp(r'[-_]+'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + (w.length > 1 ? w.substring(1) : ''))
        .toList();
    return words.isEmpty ? compactUrl : words.join(' ');
  }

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

  /// Minimal V3 payload: never includes covers, titles, timestamps, or totals.
  /// Stores only media identifier (compact URL + optional postId), type,
  /// movie watched state or series episode-by-episode ranges, watchlist, and favorites.
  static Map<String, dynamic> _buildV3Payload(ActivityBundle bundle) {
    final accByUrl = <String, _V3MediaAcc>{};

    _V3MediaAcc getAcc(String url, int? postId, String mediaType) {
      final compact = _compactUrl(url);
      final acc = accByUrl.putIfAbsent(compact, () => _V3MediaAcc(compact));
      if (acc.postId == null && postId != null) {
        acc.postId = postId;
      }
      if (mediaType == 'series') {
        acc.isSeries = true;
      }
      return acc;
    }

    for (final item in bundle.watched) {
      if (!item.isWatched) continue;
      final acc = getAcc(item.mediaUrl, item.postId, item.mediaType);
      if (item.mediaType == 'series') {
        acc.isSeries = true;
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
        acc.movieWatched = true;
      }
    }

    for (final w in bundle.watchlist) {
      final acc = getAcc(w.mediaUrl, w.postId, w.mediaType);
      acc.inWatchlist = true;
    }

    for (final f in bundle.favorites) {
      final acc = getAcc(f.mediaUrl, f.postId, f.mediaType);
      acc.inFavorites = true;
    }

    final rows = <List<dynamic>>[];
    for (final acc in accByUrl.values) {
      var flags = 0;
      if (acc.isSeries) flags |= 1;
      if (!acc.isSeries && acc.movieWatched) flags |= 2;
      if (acc.inWatchlist) flags |= 4;
      if (acc.inFavorites) flags |= 8;

      final urlPostId = _extractPostIdFromPath(acc.compactUrl);
      final explicitPostId =
          (acc.postId != null && acc.postId != urlPostId) ? acc.postId : null;

      if (acc.isSeries) {
        final sortedSeasons = acc.seasons.keys.toList()..sort();
        final encodedSeasons = sortedSeasons
            .map((s) => '$s:${_encodeRanges(acc.seasons[s]!)}')
            .join(';');
        if (acc.extraIds.isNotEmpty) {
          rows.add([
            acc.compactUrl,
            flags,
            encodedSeasons,
            explicitPostId,
            acc.extraIds.toList(),
          ]);
        } else if (explicitPostId != null) {
          rows.add([
            acc.compactUrl,
            flags,
            encodedSeasons,
            explicitPostId,
          ]);
        } else {
          rows.add([
            acc.compactUrl,
            flags,
            encodedSeasons,
          ]);
        }
      } else {
        if (explicitPostId != null) {
          rows.add([acc.compactUrl, flags, explicitPostId]);
        } else {
          rows.add([acc.compactUrl, flags]);
        }
      }
    }

    return <String, dynamic>{
      'v': _versionV3,
      'd': rows,
    };
  }

  /// Compresses and splits an [ActivityBundle] into compact `FMR3` Base45 QR chunks
  /// using only the QR Alphanumeric character set (max 4,296 chars in Version 40-L).
  static List<String> encodeToQrChunks(
    ActivityBundle bundle, {
    int maxChunkDataLength = maxQrAlphaChunkDataLength,
    bool lite = true,
  }) {
    final payload = _buildV3Payload(bundle);
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = const ZLibEncoder().encode(jsonBytes, level: 9);
    final encoded = _base45Encode(compressed);

    if (encoded.isEmpty) {
      return ['$_magicV3:1/1:'];
    }

    final chunkLen =
        maxChunkDataLength > 0 ? maxChunkDataLength : maxQrAlphaChunkDataLength;
    final total = (encoded.length / chunkLen).ceil();
    final chunks = <String>[];
    for (var i = 0; i < total; i++) {
      final start = i * chunkLen;
      final end = (start + chunkLen).clamp(0, encoded.length);
      chunks.add('$_magicV3:${i + 1}/$total:${encoded.substring(start, end)}');
    }
    return chunks;
  }

  /// Encodes an [ActivityBundle] into `.filmara` file bytes (`FMR3F|` + zlib).
  static Uint8List encodeToFileBytes(
    ActivityBundle bundle, {
    bool lite = true,
  }) {
    final payload = _buildV3Payload(bundle);
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = const ZLibEncoder().encode(jsonBytes, level: 9);
    final header = utf8.encode(_fileMagicV3);
    final out = Uint8List(header.length + compressed.length);
    out.setRange(0, header.length, header);
    out.setRange(header.length, out.length, compressed);
    return out;
  }

  /// Decodes `.filmara` file bytes (`FMR3F|` or legacy `FMR2F|`) back into an [ActivityBundle].
  static ActivityBundle decodeFromFileBytes(Uint8List bytes) {
    for (final magic in [_fileMagicV3, _fileMagic]) {
      final header = utf8.encode(magic);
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
    }

    // Fallback: try decoding as text chunks.
    final text = utf8.decode(bytes, allowMalformed: true);
    return decodeFromText(text);
  }

  /// Parses a single QR chunk string (`FMR3:i/n:...`, or legacy `FMR1|...|...` / `FMR2|...|...`).
  static ({int index, int total, String data, String magic})? parseChunk(
    String raw,
  ) {
    final trimmed = raw.trim();

    final v3Match = _fmr3ChunkRegex.firstMatch(trimmed);
    if (v3Match != null) {
      final index = int.tryParse(v3Match.group(1)!);
      final total = int.tryParse(v3Match.group(2)!);
      if (index == null ||
          total == null ||
          total < 1 ||
          index < 1 ||
          index > total) {
        return null;
      }
      return (
        index: index,
        total: total,
        data: v3Match.group(3)!,
        magic: _magicV3,
      );
    }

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
  static ActivityBundle decodeFromChunks(
    Map<int, String> chunks,
    int total, {
    String? magic,
  }) {
    final buffer = StringBuffer();
    for (var i = 1; i <= total; i++) {
      final part = chunks[i];
      if (part == null) {
        throw FormatException('کد QR ناقص است (بخش $i از $total یافت نشد)');
      }
      buffer.write(part);
    }

    final combined = buffer.toString();
    List<int> compressed;
    if (magic == _magicV3) {
      compressed = _base45Decode(combined);
    } else if (magic == _magicV1 || magic == _magicV2) {
      compressed = base64Url.decode(combined);
    } else if (combined.isNotEmpty && _base45Regex.hasMatch(combined)) {
      try {
        final b45 = _base45Decode(combined);
        const ZLibDecoder().decodeBytes(b45);
        compressed = b45;
      } catch (_) {
        compressed = base64Url.decode(combined);
      }
    } else {
      compressed = base64Url.decode(combined);
    }

    final jsonBytes = const ZLibDecoder().decodeBytes(compressed);
    final decoded = jsonDecode(utf8.decode(jsonBytes));
    if (decoded is! Map) {
      throw const FormatException('فرمت داده پشتیبان نامعتبر است');
    }

    return _decodeMap(Map<String, dynamic>.from(decoded));
  }

  static ActivityBundle _decodeMap(Map<String, dynamic> decoded) {
    final version = decoded['v'];
    if (version == _versionV3) {
      return _decodeV3(decoded);
    }
    if (version == _versionV2) {
      return _decodeV2(decoded);
    }
    return _decodeV1(decoded);
  }

  static ActivityBundle _decodeV3(Map<String, dynamic> decoded) {
    final rawRows = decoded['d'];
    final watched = <WatchedItem>[];
    final watchlist = <WatchlistItem>[];
    final favorites = <WatchlistItem>[];
    final now = DateTime.now();

    if (rawRows is List) {
      for (final r in rawRows) {
        if (r is! List || r.length < 2) continue;
        final compactUrl = r[0]?.toString() ?? '';
        final url = _expandUrl(compactUrl);
        if (url.isEmpty) continue;

        final flags = r[1] is int ? r[1] as int : int.tryParse('${r[1] ?? ''}');
        if (flags == null) continue;

        final isSeries = (flags & 1) != 0;
        final isMovieWatched = (flags & 2) != 0;
        final inWatchlist = (flags & 4) != 0;
        final inFavorites = (flags & 8) != 0;

        int? explicitPostId;
        if (isSeries) {
          if (r.length > 3 && r[3] != null) {
            explicitPostId =
                r[3] is int ? r[3] as int : int.tryParse('${r[3]}');
          }
        } else {
          if (r.length > 2 && r[2] != null) {
            explicitPostId =
                r[2] is int ? r[2] as int : int.tryParse('${r[2]}');
          }
        }
        final postId = explicitPostId ?? _extractPostIdFromPath(compactUrl);
        final title = _titleFromUrl(compactUrl);
        final mediaType = isSeries ? 'series' : 'movie';

        if (!isSeries && isMovieWatched) {
          watched.add(
            WatchedItem(
              mediaUrl: url,
              postId: postId,
              mediaTitle: title,
              mediaPoster: null,
              mediaType: 'movie',
              watchedAt: now,
              isWatched: true,
            ),
          );
        } else if (isSeries) {
          final seasonStr = r.length > 2 ? (r[2]?.toString() ?? '') : '';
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
                    mediaUrl: url,
                    postId: postId,
                    mediaTitle: title,
                    mediaPoster: null,
                    mediaType: 'series',
                    watchedAt: now,
                    episodeId: 'S${sCode}E$eCode',
                    seasonLabel: 'فصل $sNum',
                    episodeLabel: 'فصل $sNum • قسمت $epNum',
                    isWatched: true,
                  ),
                );
              }
            }
          }
          if (r.length > 4 && r[4] is List) {
            for (final extra in r[4] as List) {
              final epId = extra?.toString() ?? '';
              if (epId.isEmpty) continue;
              watched.add(
                WatchedItem(
                  mediaUrl: url,
                  postId: postId,
                  mediaTitle: title,
                  mediaPoster: null,
                  mediaType: 'series',
                  watchedAt: now,
                  episodeId: epId,
                  isWatched: true,
                ),
              );
            }
          }
        }

        if (inWatchlist) {
          watchlist.add(
            WatchlistItem(
              mediaUrl: url,
              postId: postId,
              mediaTitle: title,
              mediaPoster: null,
              mediaType: mediaType,
              addedAt: now,
              isFavorite: false,
            ),
          );
        }
        if (inFavorites) {
          favorites.add(
            WatchlistItem(
              mediaUrl: url,
              postId: postId,
              mediaTitle: title,
              mediaPoster: null,
              mediaType: mediaType,
              addedAt: now,
              isFavorite: true,
            ),
          );
        }
      }
    }

    return ActivityBundle(
      watched: watched,
      watchlist: watchlist,
      favorites: favorites,
    );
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

    return decodeFromChunks(chunks, expectedTotal!, magic: expectedMagic);
  }
}

class _V3MediaAcc {
  final String compactUrl;
  int? postId;
  bool isSeries = false;
  bool movieWatched = false;
  bool inWatchlist = false;
  bool inFavorites = false;
  final Map<int, List<int>> seasons = {};
  final Set<String> extraIds = {};

  _V3MediaAcc(this.compactUrl);
}
