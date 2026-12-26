import 'dart:io';

import 'package:filmara/core/services/download_box_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses Breaking Bad series box fixture', () {
    final html = File('test/fixtures/series_breaking_bad.fdl.html').readAsStringSync();
    final box = parseSeriesBox(html);
    expect(box, isNotNull);
    expect(box!.seasonCount, 5);
    expect(box.postIdFromPlay, 637);
    expect(box.seasonLabels, ['فصل 1', 'فصل 2', 'فصل 3', 'فصل 4', 'فصل 5']);

    final links = box.toDownloadLinks();
    expect(links.length, 309);

    // Every URL starts with https:// and ends with ?v= + 12 digits (first digit 1-9)
    final urlPattern = RegExp(r'^https://.*\?v=[1-9]\d{11}$');
    for (final link in links) {
      expect(urlPattern.hasMatch(link.url), isTrue, reason: 'Bad URL: ${link.url}');
    }

    // S1 dub has 1080p and 720p, sub has 1080p, 720p, 480p
    final s1DubQuals = links
        .where((l) => l.seasonIndex == 0 && l.type == 'dubbed')
        .map((l) => l.quality.split(' ').first)
        .toSet();
    final s1SubQuals = links
        .where((l) => l.seasonIndex == 0 && l.type == 'subtitle')
        .map((l) => l.quality.split(' ').first)
        .toSet();
    expect(s1DubQuals, {'1080p', '720p'});
    expect(s1SubQuals, {'1080p', '720p', '480p'});

    // S2 dub 720p has 12 links starting at episode 2
    final s2Dub720 = links
        .where((l) => l.seasonIndex == 1 && l.type == 'dubbed' && l.quality.startsWith('720p'))
        .toList();
    expect(s2Dub720.length, 12);
    expect(s2Dub720.first.episode, '2');
  });

  test('parses The Boys series box with duplicate 4K qualities', () {
    final html = File('test/fixtures/series_the_boys.fdl.html').readAsStringSync();
    final box = parseSeriesBox(html);
    expect(box, isNotNull);

    final links = box!.toDownloadLinks();
    final s5Sub4k = links
        .where((l) => l.seasonIndex == 4 && l.type == 'subtitle' && l.quality.startsWith('4K'))
        .map((l) => l.quality)
        .toSet();
    expect(s5Sub4k.length, greaterThanOrEqualTo(2));
  });

  test('parses One Piece series box with absolute numbering in S2', () {
    final html = File('test/fixtures/series_one_piece.fdl.html').readAsStringSync();
    final box = parseSeriesBox(html);
    expect(box, isNotNull);
    expect(box!.seasonCount, greaterThanOrEqualTo(2));

    final links = box.toDownloadLinks();
    final s2Links = links.where((l) => l.seasonIndex == 1).toList();
    expect(s2Links, isNotEmpty);
    expect(s2Links.first.episode, '1156');
  });
}
