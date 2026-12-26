import 'package:filmara/core/utils/quality_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extractResolutionToken normalizes common resolutions', () {
    expect(extractResolutionToken('1080p WEB-DL x264'), '1080p');
    expect(extractResolutionToken('720p BluRay'), '720p');
    expect(extractResolutionToken('2160p HDR'), '2160p');
    expect(extractResolutionToken('4k Remux'), '4K');
    expect(extractResolutionToken('Unknown Quality'), isNull);
  });

  test('matchPreferredQuality prefers exact match, then token, then first', () {
    final options = ['480p WEB-DL', '720p BluRay', '1080p WEB-DL x264'];

    expect(matchPreferredQuality(options, '720p BluRay'), '720p BluRay');
    expect(matchPreferredQuality(options, '1080p'), '1080p WEB-DL x264');
    expect(matchPreferredQuality(options, '4K'), '480p WEB-DL');
    expect(matchPreferredQuality(options, null), '480p WEB-DL');
    expect(matchPreferredQuality([], '1080p'), isNull);
  });
}
