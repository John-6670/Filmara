import 'package:filmara/core/constants/f2m_taxonomy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resolveGenreId resolves slugs, titles, numeric IDs, and aliases', () {
    expect(resolveGenreId('Sci Fi'), '49162');
    expect(resolveGenreId('Science Fiction'), '220319');
    expect(resolveGenreId('Mystery'), '49161');
    expect(resolveGenreId('49166'), '49166');
    expect(resolveGenreId('reality-tv'), '49343');
    expect(resolveGenreId('nonexistent-genre'), isNull);
  });

  test('resolveCountryId resolves slugs, numeric IDs, and aliases', () {
    expect(resolveCountryId('United States'), '74924');
    expect(resolveCountryId('Japan'), '74928');
    expect(resolveCountryId('74923'), '74923');
    expect(resolveCountryId('usa'), '74924');
    expect(resolveCountryId('uk'), '74923');
    expect(resolveCountryId('atlantis'), isNull);
  });

  test('label helpers map IDs and slugs to Persian labels', () {
    expect(genreLabelFa('49162'), 'علمی تخیلی');
    expect(genreLabelFa('mystery'), 'معمایی');
    expect(countryLabelFa('74924'), 'آمریکا');
    expect(countryLabelFa('japan'), 'ژاپن');
  });
}
