import 'package:filmara/core/services/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compareSemver orders versions and build numbers properly', () {
    expect(compareSemver('v3.1.0', '3.0.0'), greaterThan(0));
    expect(compareSemver('3.0.0', 'v3.1.0'), lessThan(0));
    expect(compareSemver('3.1.0+5', '3.1.0+4'), greaterThan(0));
    expect(compareSemver('v3.1.0+5', '3.1.0+5'), 0);
  });

  test('selectReleaseAsset picks ABI-matched APK and Windows assets', () {
    const assets = [
      ReleaseAsset(
        name: 'Filmara-v3.1.0-Universal.apk',
        downloadUrl: 'https://example.com/u.apk',
      ),
      ReleaseAsset(
        name: 'Filmara-v3.1.0-Armv8a.apk',
        downloadUrl: 'https://example.com/a.apk',
      ),
      ReleaseAsset(
        name: 'Filmara-v3.1.0-windows-x64-portable.zip',
        downloadUrl: 'https://example.com/w.zip',
      ),
    ];

    expect(
      selectReleaseAsset(
        assets,
        platform: TargetPlatform.android,
        isWeb: false,
        abis: const ['arm64-v8a'],
      )?.name,
      'Filmara-v3.1.0-Armv8a.apk',
    );
    expect(
      selectReleaseAsset(
        assets,
        platform: TargetPlatform.android,
        isWeb: false,
        abis: const ['armeabi-v7a'],
      )?.name,
      'Filmara-v3.1.0-Universal.apk',
    );
    expect(
      selectReleaseAsset(
        assets,
        platform: TargetPlatform.windows,
        isWeb: false,
      )?.name,
      'Filmara-v3.1.0-windows-x64-portable.zip',
    );
    expect(
      selectReleaseAsset(
        assets,
        platform: TargetPlatform.android,
        isWeb: true,
      ),
      isNull,
    );
  });
}
