import 'package:filmara/core/constants/app_constants.dart';
import 'package:filmara/core/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveImage', () {
    test('returns empty string for null or empty', () {
      expect(resolveImage(null), '');
      expect(resolveImage(''), '');
      expect(resolveImage('   '), '');
    });

    test('keeps absolute URLs unchanged', () {
      const abs = 'https://example.com/poster.jpg';
      expect(resolveImage(abs), abs);
      expect(resolveImage('http://example.com/a.png'), 'http://example.com/a.png');
    });

    test('rewrites f2mx.top wp-content URLs to cdnUrl', () {
      expect(
        resolveImage('https://www.f2mx.top/wp-content/uploads/2026/12/65.jpg'),
        '${AppConstants.cdnUrl}/wp-content/uploads/2026/12/65.jpg',
      );
      expect(
        resolveImage('https://f2mx.top/wp-content/uploads/a.webp'),
        '${AppConstants.cdnUrl}/wp-content/uploads/a.webp',
      );
    });

    test('prefixes relative paths with cdnUrl', () {
      expect(
        resolveImage('/wp-content/uploads/a.jpg'),
        '${AppConstants.cdnUrl}/wp-content/uploads/a.jpg',
      );
      expect(
        resolveImage('wp-content/uploads/a.jpg'),
        '${AppConstants.cdnUrl}/wp-content/uploads/a.jpg',
      );
    });
  });

  group('decodeEntities', () {
    test('decodes named and numeric entities', () {
      expect(
        decodeEntities('The Twilight Saga &#8211; Part 2 &amp; &#8217;Test&#8217;'),
        "The Twilight Saga – Part 2 & ’Test’",
      );
      expect(decodeEntities('a&#038;b&quot;c&lt;d&gt;e'), 'a&b"c<d>e');
      expect(decodeEntities('&#x2019;ok&#x2019;'), '’ok’');
    });
  });

  group('persianToLatinDigits', () {
    test('converts Persian and Arabic-Indic digits', () {
      expect(persianToLatinDigits('فصل ۱۲'), 'فصل 12');
      expect(persianToLatinDigits('۱۲۳۴۵۶۷۸۹۰'), '1234567890');
      expect(persianToLatinDigits('١٢٣'), '123');
    });
  });
}
