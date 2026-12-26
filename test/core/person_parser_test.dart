import 'package:filmara/core/services/person_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parsePersonPage extracts header, bio, movies, series, and roles', () {
    const html = '''
<main id="siteBody">
  <header class="fmp-head">
    <img class="fmp-photo" src="/wp-content/uploads/2024/11/daniel.jpg" alt="دنیل ردکلیف">
    <div class="fmp-text">
      <div class="fmp-title">
        <div>
          <h1 class="page-title">دنیل ردکلیف</h1>
          <p class="fmp-en" dir="ltr">Daniel Radcliffe</p>
        </div>
      </div>
      <p class="fmp-facts">بازیگر</p>
      <p class="fmp-facts">متولد 1989 (37 ساله)</p>
      <details class="fmp-bio">
        <summary>زندگی‌نامه</summary>
        <div><p>Daniel Jacob Radcliffe is an English actor.</p></div>
      </details>
    </div>
  </header>
  <div class="posts">
    <div class="fmp-item">
      <article class="entry">
        <figure class="entry-cover">
          <img src="https://intocdn.top/wp-content/uploads/2026/11/steps.jpg">
          <div class="entry-meta">
            <strong>6.7</strong>/10
            <span>2026</span>
          </div>
          <div class="entry-icons">
            <i title="دوبله فارسی"></i>
            <i title="زیرنویس چسبیده"></i>
          </div>
          <div class="entry-ganers">
            <a href="/genres/animation/">انیمیشن</a>
            <a href="/genres/comedy/">کمدی</a>
          </div>
        </figure>
        <a href="https://www.f2mx.top/90310/steps-2026/" class="stretched-link">
          <h2 class="entry-title">Steps 2026</h2>
        </a>
      </article>
      <p class="fmp-did">Prince</p>
    </div>
    <div class="fmp-item">
      <article class="entry">
        <figure class="entry-cover">
          <img src="/wp-content/uploads/2025/01/miracle.jpg">
          <div class="entry-meta">
            <strong>7.1</strong>/10
            <span>2019</span>
          </div>
        </figure>
        <a href="/series/miracle-workers/" class="stretched-link">
          <h2 class="entry-title">Miracle Workers</h2>
        </a>
      </article>
      <p class="fmp-did">Craig</p>
    </div>
  </div>
</main>
''';

    final person = parsePersonPage(
      html,
      'https://www.f2mx.top/person/daniel-radcliffe/',
    );

    expect(person.name, 'دنیل ردکلیف');
    expect(person.englishName, 'Daniel Radcliffe');
    expect(person.photoUrl, 'https://intocdn.top/wp-content/uploads/2024/11/daniel.jpg');
    expect(person.facts, hasLength(2));
    expect(person.bio, contains('English actor'));
    expect(person.credits, hasLength(2));

    final movie = person.credits[0];
    expect(movie.media.title, 'Steps 2026');
    expect(movie.media.type, 'movie');
    expect(movie.media.postId, 90310);
    expect(movie.media.rating, '6.7');
    expect(movie.media.year, '2026');
    expect(movie.media.doubled, isTrue);
    expect(movie.media.subtitle, isTrue);
    expect(movie.media.genres, ['انیمیشن', 'کمدی']);
    expect(movie.role, 'Prince');

    final series = person.credits[1];
    expect(series.media.title, 'Miracle Workers');
    expect(series.media.type, 'series');
    expect(series.media.postId, isNull);
    expect(series.media.url, 'https://www.f2mx.top/series/miracle-workers/');
    expect(series.media.posterUrl, 'https://intocdn.top/wp-content/uploads/2025/01/miracle.jpg');
    expect(series.role, 'Craig');
  });
}
