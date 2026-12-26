import 'dart:io';

import 'package:filmara/core/services/app_settings_service.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('filmara_settings_test_');
    Hive.init(tempDir.path);
    await Hive.openBox(CacheService.settingsBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('returns expected defaults when box is empty', () {
    final service = AppSettingsService();
    expect(service.autoStreamTrailer, isTrue);
    expect(service.trailerStartMuted, isTrue);
    expect(service.externalPlayer, ExternalPlayerOption.system);
    expect(service.preferredAudioType, isNull);
    expect(service.preferredQuality, isNull);
    expect(service.recentSearches, isEmpty);
  });

  test('persists settings round-trip in Hive box', () async {
    final service = AppSettingsService();
    await service.setAutoStreamTrailer(false);
    await service.setTrailerStartMuted(false);
    await service.setExternalPlayer(ExternalPlayerOption.vlc);
    await service.setPreferredAudioType('دوبله');
    await service.setPreferredQuality('1080p');

    final reloaded = AppSettingsService();
    expect(reloaded.autoStreamTrailer, isFalse);
    expect(reloaded.trailerStartMuted, isFalse);
    expect(reloaded.externalPlayer, ExternalPlayerOption.vlc);
    expect(reloaded.preferredAudioType, 'دوبله');
    expect(reloaded.preferredQuality, '1080p');
  });

  test('ExternalPlayerOption maps storage values safely', () {
    expect(
      ExternalPlayerOption.fromStorage('kmplayer'),
      ExternalPlayerOption.kmplayer,
    );
    expect(
      ExternalPlayerOption.fromStorage('vlc'),
      ExternalPlayerOption.vlc,
    );
    expect(
      ExternalPlayerOption.fromStorage('mxplayer'),
      ExternalPlayerOption.mxplayer,
    );
    expect(
      ExternalPlayerOption.fromStorage('unknown'),
      ExternalPlayerOption.system,
    );
    expect(
      ExternalPlayerOption.fromStorage(null),
      ExternalPlayerOption.system,
    );
  });

  test('recentSearches deduplicates, orders most-recent first, and caps at 10',
      () async {
    final service = AppSettingsService();
    for (var i = 1; i <= 12; i++) {
      await service.addRecentSearch('query $i');
    }

    expect(service.recentSearches.length, AppSettingsService.maxRecentSearches);
    expect(service.recentSearches.first, 'query 12');
    expect(service.recentSearches.last, 'query 3');

    await service.addRecentSearch('QUERY 5');
    expect(service.recentSearches.first, 'QUERY 5');
    expect(service.recentSearches.length, AppSettingsService.maxRecentSearches);

    await service.removeRecentSearch('query 5');
    expect(service.recentSearches, isNot(contains('QUERY 5')));

    await service.clearRecentSearches();
    expect(service.recentSearches, isEmpty);
  });
}
