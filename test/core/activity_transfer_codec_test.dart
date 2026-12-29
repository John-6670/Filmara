import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encodes and decodes full ActivityBundle round-trip using compact FMR2',
      () {
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    final bundle = ActivityBundle(
      watched: [
        WatchedItem(
          mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
          postId: 4492,
          mediaTitle: 'El Camino',
          mediaPoster: 'https://intocdn.top/wp-content/uploads/el-camino.jpg',
          mediaType: 'movie',
          watchedAt: now,
        ),
        WatchedItem(
          mediaUrl: 'https://www.f2mx.top/series/breaking-bad/',
          postId: 637,
          mediaTitle: 'Breaking Bad',
          mediaPoster: 'https://intocdn.top/wp-content/uploads/bb.jpg',
          mediaType: 'series',
          watchedAt: now,
          episodeId: 'S01E01',
          seasonLabel: 'فصل 1',
          episodeLabel: 'فصل 1 • قسمت 1',
          totalEpisodes: 62,
        ),
        WatchedItem(
          mediaUrl: 'https://www.f2mx.top/series/breaking-bad/',
          postId: 637,
          mediaTitle: 'Breaking Bad',
          mediaPoster: 'https://intocdn.top/wp-content/uploads/bb.jpg',
          mediaType: 'series',
          watchedAt: now.add(const Duration(minutes: 45)),
          episodeId: 'S01E02',
          seasonLabel: 'فصل 1',
          episodeLabel: 'فصل 1 • قسمت 2',
          totalEpisodes: 62,
        ),
      ],
      watchlist: [
        WatchlistItem(
          mediaUrl: 'https://www.f2mx.top/100/dune/',
          postId: 100,
          mediaTitle: 'Dune',
          mediaPoster: 'https://intocdn.top/wp-content/uploads/dune.jpg',
          mediaType: 'movie',
          addedAt: now,
          isFavorite: false,
        ),
      ],
      favorites: [
        WatchlistItem(
          mediaUrl: 'https://www.f2mx.top/series/better-call-saul/',
          postId: 200,
          mediaTitle: 'Better Call Saul',
          mediaPoster: 'https://intocdn.top/wp-content/uploads/bcs.jpg',
          mediaType: 'series',
          addedAt: now,
          isFavorite: true,
        ),
      ],
    );

    final chunks = ActivityTransferCodec.encodeToQrChunks(bundle);
    expect(chunks, isNotEmpty);
    expect(chunks.first, startsWith('FMR2|1/${chunks.length}|'));

    final decoded = ActivityTransferCodec.decodeFromText(chunks.join('\n'));
    expect(decoded.watched, hasLength(3));
    expect(decoded.watchlist, hasLength(1));
    expect(decoded.favorites, hasLength(1));

    final movie = decoded.watched.firstWhere((w) => w.mediaType == 'movie');
    expect(movie.mediaUrl, 'https://www.f2mx.top/4492/el-camino/');
    expect(
      movie.mediaPoster,
      'https://intocdn.top/wp-content/uploads/el-camino.jpg',
    );
    expect(movie.postId, 4492);

    final ep2 = decoded.watched.firstWhere((w) => w.episodeId == 'S01E02');
    expect(ep2.mediaUrl, 'https://www.f2mx.top/series/breaking-bad/');
    expect(ep2.totalEpisodes, 62);
    expect(ep2.seasonLabel, 'فصل 1');
    expect(ep2.episodeLabel, 'فصل 1 • قسمت 2');

    expect(decoded.favorites.first.mediaType, 'series');
    expect(decoded.favorites.first.isFavorite, isTrue);

    // File bytes round-trip
    final fileBytes = ActivityTransferCodec.encodeToFileBytes(bundle);
    final fileDecoded = ActivityTransferCodec.decodeFromFileBytes(fileBytes);
    expect(fileDecoded.watched, hasLength(3));
  });

  test('large 2000-episode bundle compresses into very few FMR2 QR chunks', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    final watched = <WatchedItem>[];
    for (var s = 1; s <= 20; s++) {
      for (var e = 1; e <= 100; e++) {
        watched.add(
          WatchedItem(
            mediaUrl: 'https://www.f2mx.top/series/big-show-$s/',
            postId: 500 + s,
            mediaTitle: 'Big Show $s',
            mediaPoster: 'https://intocdn.top/wp-content/uploads/s$s.jpg',
            mediaType: 'series',
            watchedAt: now,
            episodeId:
                'S${s.toString().padLeft(2, '0')}E${e.toString().padLeft(2, '0')}',
            totalEpisodes: 100,
          ),
        );
      }
    }

    final chunks = ActivityTransferCodec.encodeToQrChunks(
      ActivityBundle(watched: watched),
    );
    // 2,000 episodes encoded with range compression fit in just a handful of QR frames!
    expect(chunks.length, lessThanOrEqualTo(3));

    final decoded = ActivityTransferCodec.decodeFromText(chunks.join('\n'));
    expect(decoded.watched, hasLength(2000));
  });

  test('splits large bundles across multiple QR chunks and reassembles them',
      () {
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    final items = List.generate(
      40,
      (i) => WatchedItem(
        mediaUrl: 'https://www.f2mx.top/${1000 + i}/movie-number-$i/',
        postId: 1000 + i,
        mediaTitle: 'Long Movie Title Example Number $i',
        mediaPoster: 'https://intocdn.top/wp-content/uploads/poster_$i.jpg',
        mediaType: 'movie',
        watchedAt: now.add(Duration(minutes: i)),
      ),
    );

    final chunks = ActivityTransferCodec.encodeToQrChunks(
      ActivityBundle(watched: items),
      maxChunkDataLength: 180,
    );

    expect(chunks.length, greaterThan(1));

    final parsedMap = <int, String>{};
    int total = 0;
    for (final c in chunks) {
      final p = ActivityTransferCodec.parseChunk(c);
      expect(p, isNotNull);
      total = p!.total;
      parsedMap[p.index] = p.data;
    }

    final decoded = ActivityTransferCodec.decodeFromChunks(parsedMap, total);
    expect(decoded.watched, hasLength(40));
  });

  test('parseChunk rejects invalid strings', () {
    expect(ActivityTransferCodec.parseChunk('https://example.com'), isNull);
    expect(ActivityTransferCodec.parseChunk('FMR1|0/1|abc'), isNull);
    expect(ActivityTransferCodec.parseChunk('FMR2|3/2|abc'), isNull);
  });
}
