import 'dart:io';

import 'package:filmara/core/services/download_box_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses Breaking Bad credits fixture', () {
    final html = File('test/fixtures/credits_637.html').readAsStringSync();
    final cast = parseCredits(html);

    expect(cast, isNotEmpty);
    expect(cast.first.name, 'برایان کرانستون');
    expect(cast.first.role, 'ستاره');
    expect(cast.first.imageUrl, startsWith('https://intocdn.top/'));
    expect(cast.first.url, contains('/person/'));
    expect(cast.first.slug, isNotEmpty);
  });
}
