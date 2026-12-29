import 'package:filmara/core/utils/utils.dart';
import 'package:filmara/core/utils/share_utils.dart';
import 'package:filmara/data/models/media/movie_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodeEntities handles named and numeric entities', () {
    expect(decodeEntities('Tom &amp; Jerry'), 'Tom & Jerry');
    expect(decodeEntities('It&#8217;s &#x2019;fine&#x2019;'), "It’s ’fine’");
    expect(decodeEntities('&lt;tag&gt;'), '<tag>');
  });

  test('persianToLatinDigits converts Persian and Arabic-Indic digits', () {
    expect(persianToLatinDigits('۱۴۰۴-۰۹-۱۲'), '1404-09-12');
    expect(persianToLatinDigits('٢٠٢٥'), '2025');
  });

  test('buildShareMediaText formats Persian share card payload', () {
    final movie = MovieDetail(
      postId: 1,
      title: 'Inception',
      url: 'https://www.f2mx.top/inception/',
      year: '2010',
      rating: '8.8',
    );
    final text = buildShareMediaText(movie);
    expect(text, contains('Inception'));
    expect(text, contains('8.8'));
    expect(text, contains('2010'));
    expect(text, contains('https://www.f2mx.top/inception/'));
  });
}
