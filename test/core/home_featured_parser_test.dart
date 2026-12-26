import 'package:filmara/core/services/download_box_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseHomeFeatured parses curated #cover-suggested-movies slides', () {
    const html = '''
      <section id="suggested-movies">
        <div id="cover-suggested-movies" class="splide">
          <div class="splide__list">
            <div class="splide__slide">
              <div class="cover">
                <img fetchpriority="high" src="https://intocdn.top/wp-content/uploads/2026/12/ray-gunn.jpg" alt="Ray Gunn">
              </div>
              <div class="container-fluid content">
                <span class="year">2026</span>
                <a href="https://www.f2mx.top/92033/ray-gunn-2026/" class="stretched-link">
                  <h2 class="fsz-30 fw-900 m-0">Ray Gunn 2026</h2>
                </a>
                <span class="rate"><span><strong>7.4</strong>/10</span></span>
              </div>
            </div>
            <div class="splide__slide">
              <div class="cover">
                <img src="data:image/gif;base64,R0lGODlhAQABAAAAACH5BAEKAAEALAAAAAABAAEAAAICTAEAOw==" data-splide-lazy="https://intocdn.top/wp-content/uploads/2026/12/harry-potter.jpg" alt="Harry Potter">
              </div>
              <div class="container-fluid content">
                <span class="year">2026</span>
                <a href="https://www.f2mx.top/series/harry-potter/" class="stretched-link">
                  <h2 class="fsz-30 fw-900 m-0">Harry Potter</h2>
                </a>
              </div>
            </div>
          </div>
        </div>
      </section>
    ''';

    final featured = parseHomeFeatured(html);
    expect(featured, hasLength(2));

    expect(featured[0].postId, 92033);
    expect(featured[0].title, 'Ray Gunn 2026');
    expect(featured[0].type, 'movie');
    expect(featured[0].year, '2026');
    expect(featured[0].rating, '7.4');
    expect(
      featured[0].backdropUrl,
      'https://intocdn.top/wp-content/uploads/2026/12/ray-gunn.jpg',
    );

    expect(featured[1].postId, isNull);
    expect(featured[1].title, 'Harry Potter');
    expect(featured[1].type, 'series');
    expect(featured[1].year, '2026');
    expect(featured[1].rating, isNull);
    expect(
      featured[1].backdropUrl,
      'https://intocdn.top/wp-content/uploads/2026/12/harry-potter.jpg',
    );
  });

  test('parseHomeFeatured returns empty list when container is missing', () {
    expect(parseHomeFeatured(''), isEmpty);
    expect(parseHomeFeatured('<div>no slider</div>'), isEmpty);
  });
}
