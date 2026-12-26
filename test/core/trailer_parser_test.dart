import 'package:filmara/core/services/download_box_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseTrailerUrl', () {
    test('extracts video source inside trailer container', () {
      const html = '''
        <div class="trailer-box">
          <video controls>
            <source src="/wp-content/uploads/trailers/demo.mp4" type="video/mp4" />
          </video>
        </div>
      ''';
      expect(
        parseTrailerUrl(html),
        'https://intocdn.top/wp-content/uploads/trailers/demo.mp4',
      );
    });

    test('extracts data-trailer attribute and decodes entities', () {
      const html = '''
        <div class="hero" data-trailer="https://cdn.example.com/trailer.m3u8?a=1&amp;b=2"></div>
      ''';
      expect(
        parseTrailerUrl(html),
        'https://cdn.example.com/trailer.m3u8?a=1&b=2',
      );
    });

    test('extracts JSON-LD VideoObject contentUrl', () {
      const html = '''
        <html><head>
          <script type="application/ld+json">
            {"@context":"https://schema.org","@type":"VideoObject","contentUrl":"https://cdn.example.com/v/clip.mp4"}
          </script>
        </head></html>
      ''';
      expect(
        parseTrailerUrl(html),
        'https://cdn.example.com/v/clip.mp4',
      );
    });

    test('extracts inline script trailer variable', () {
      const html = '''
        <script>
          window.trailerUrl = "https://cdn.example.com/t/preview.mp4";
        </script>
      ''';
      expect(
        parseTrailerUrl(html),
        'https://cdn.example.com/t/preview.mp4',
      );
    });

    test('returns null when no trailer exists or html is malformed', () {
      expect(parseTrailerUrl(''), isNull);
      expect(parseTrailerUrl('<div><p>No video here</p></div>'), isNull);
      expect(parseTrailerUrl('<script type="application/ld+json">{bad json'), isNull);
    });
  });
}
