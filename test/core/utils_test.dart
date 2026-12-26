import 'package:filmara/core/services/app_settings_service.dart';
import 'package:filmara/core/utils/share_utils.dart';
import 'package:filmara/core/utils/utils.dart';
import 'package:filmara/data/models/media/movie_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resolveImage returns empty string for null or empty', () {
    expect(resolveImage(null), '');
    expect(resolveImage(''), '');
    expect(resolveImage('   '), '');
  });

  test('decodeEntities decodes named and numeric entities', () {
    expect(decodeEntities('Tom &amp; Jerry &#8217;s'), "Tom & Jerry ’s");
    expect(decodeEntities('&#x41;'), 'A');
  });

  test('persianToLatinDigits converts Persian and Arabic-Indic digits', () {
    expect(persianToLatinDigits('۱۲۳۴۵۶۷۸۹۰'), '1234567890');
    expect(persianToLatinDigits('١٢٣٤٥٦٧٨٩٠'), '1234567890');
  });

  test('external player package mapping matches roadmap specs', () {
    expect(packageNameForExternalPlayer(ExternalPlayerOption.system), isNull);
    expect(
      packageNameForExternalPlayer(ExternalPlayerOption.kmplayer),
      'com.kmplayer',
    );
    expect(
      packageNameForExternalPlayer(ExternalPlayerOption.vlc),
      'org.videolan.vlc',
    );
    expect(
      candidatePackagesForExternalPlayer(ExternalPlayerOption.mxplayer),
      ['com.mxtech.videoplayer.pro', 'com.mxtech.videoplayer.ad'],
    );
  });

  test('buildShareMediaText formats Persian share card payload', () {
    final movie = MovieDetail(
      title: 'Inception',
      titleFa: 'تلقین',
      year: '2010',
      rating: '8.8',
      genres: ['Sci-Fi', 'Thriller'],
      synopsis: 'A thief who steals corporate secrets through dream-sharing.',
      url: 'https://www.f2mx.top/100/inception/',
    );
    final text = buildShareMediaText(movie);
    expect(text, contains('Inception'));
    expect(text, contains('تلقین'));
    expect(text, contains('سال: 2010'));
    expect(text, contains('امتیاز IMDb: 8.8'));
    expect(text, contains('https://www.f2mx.top/100/inception/'));
  });
}
