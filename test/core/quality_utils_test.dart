import 'package:filmara/core/utils/quality_utils.dart';
import 'package:filmara/data/models/media/download_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extractResolutionToken normalizes common resolutions', () {
    expect(extractResolutionToken('1080p WEB-DL x264'), '1080p');
    expect(extractResolutionToken('720p BluRay'), '720p');
    expect(extractResolutionToken('2160p HDR'), '2160p');
    expect(extractResolutionToken('4k Remux'), '4K');
    expect(extractResolutionToken('Unknown Quality'), isNull);
  });

  test('matchPreferredQuality follows exact -> lower fallback -> higher fallback ladder', () {
    final options = ['480p WEB-DL', '720p BluRay', '1080p WEB-DL x264'];

    expect(matchPreferredQuality(options, '720p BluRay'), '720p BluRay');
    expect(matchPreferredQuality(options, '1080p'), '1080p WEB-DL x264');
    // 4K (2160p) unavailable -> highest available lower is 1080p
    expect(matchPreferredQuality(options, '4K'), '1080p WEB-DL x264');
    // 360p unavailable -> lowest available higher is 480p
    expect(matchPreferredQuality(options, '360p'), '480p WEB-DL');
    expect(matchPreferredQuality(options, null), '480p WEB-DL');
    expect(matchPreferredQuality([], '1080p'), isNull);
  });

  test('pickBestLink honors audio type and quality preference', () {
    const links = [
      DownloadLink(
        label: 'sub 1080',
        quality: '1080p x265',
        url: 'https://example.com/sub1080.mkv',
        type: 'subtitle',
      ),
      DownloadLink(
        label: 'dub 720',
        quality: '720p WEB-DL',
        url: 'https://example.com/dub720.mkv',
        type: 'dubbed',
      ),
      DownloadLink(
        label: 'dub 480',
        quality: '480p',
        url: 'https://example.com/dub480.mkv',
        type: 'dubbed',
      ),
    ];

    final picked = pickBestLink(
      links,
      preferredAudioType: 'دوبله',
      preferredQuality: '1080p',
    );
    expect(picked?.url, 'https://example.com/dub720.mkv');
  });

  test('matchPreferredQuality silently prioritizes 10-bit format with normal fallback', () {
    final options = [
      '720p WEB-DL x264',
      '720p WEB-DL x265 10bit',
      '1080p WEB-DL x264',
      '1080p WEB-DL x265 10-bit',
    ];

    expect(matchPreferredQuality(options, '1080p'), '1080p WEB-DL x265 10-bit');
    expect(matchPreferredQuality(options, '720p'), '720p WEB-DL x265 10bit');
    // 4K unavailable -> highest lower height (1080p), preferring 10-bit
    expect(matchPreferredQuality(options, '4K'), '1080p WEB-DL x265 10-bit');
    // 360p unavailable -> lowest higher height (720p), preferring 10-bit
    expect(matchPreferredQuality(options, '360p'), '720p WEB-DL x265 10bit');
    // Falls back to normal when no 10-bit exists at that resolution
    expect(
      matchPreferredQuality(['1080p WEB-DL x264', '720p BluRay'], '1080p'),
      '1080p WEB-DL x264',
    );
  });
}
