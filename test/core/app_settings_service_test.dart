import 'dart:io';

import 'package:filmara/core/services/app_settings_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('filmara_settings_test_');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('returns expected defaults when box is empty', () {
    final service = AppSettingsService();
    expect(service.autoStreamTrailer, isTrue);
    expect(service.trailerStartMuted, isTrue);
    expect(service.externalPlayer, const PlayerChoice.ask());
    expect(service.defaultPlayMode, DefaultPlayMode.play);
    expect(service.autoDownloadUpdates, isTrue);
    expect(service.preferredAudioType, isNull);
    expect(service.preferredQuality, isNull);
    expect(service.backKeyBinding, isNull);
    expect(service.recentSearches, isEmpty);
  });

  test('persists settings round-trip in Hive box', () async {
    final box = await Hive.openBox('settings_test_${DateTime.now().microsecondsSinceEpoch}');

    final service = AppSettingsService(box: box);
    await service.setAutoStreamTrailer(false);
    await service.setTrailerStartMuted(false);
    await service.setExternalPlayer(
      const PlayerChoice.package('org.videolan.vlc', label: 'VLC'),
    );
    await service.setDefaultPlayMode(DefaultPlayMode.download);
    await service.setAutoDownloadUpdates(false);
    await service.setPreferredAudioType('دوبله');
    await service.setPreferredQuality('1080p');
    await service.setBackKeyBinding(
      BackKeyBinding(
        keyId: LogicalKeyboardKey.keyB.keyId,
        control: true,
        label: 'Ctrl+B',
      ),
    );

    final reloaded = AppSettingsService(box: box);
    expect(reloaded.autoStreamTrailer, isFalse);
    expect(reloaded.trailerStartMuted, isFalse);
    expect(reloaded.externalPlayer.id, 'org.videolan.vlc');
    expect(reloaded.defaultPlayMode, DefaultPlayMode.download);
    expect(reloaded.autoDownloadUpdates, isFalse);
    expect(reloaded.preferredAudioType, 'دوبله');
    expect(reloaded.preferredQuality, '1080p');
    expect(reloaded.backKeyBinding?.label, 'Ctrl+B');
  });

  test('migrates legacy external_player enum to external_player_v2', () async {
    final box = await Hive.openBox('settings_mig_${DateTime.now().microsecondsSinceEpoch}');

    await box.put(AppSettingsService.keyExternalPlayerLegacy, 'vlc');
    final service = AppSettingsService(box: box);
    expect(service.externalPlayer.isAsk, isFalse);
    expect(service.externalPlayer.id, 'org.videolan.vlc');
  });

  test('PlayerChoice maps storage values safely', () {
    expect(PlayerChoice.fromStorage('ask'), const PlayerChoice.ask());
    expect(PlayerChoice.fromStorage('system'), const PlayerChoice.ask());
    expect(PlayerChoice.fromStorage(null), const PlayerChoice.ask());
    expect(
      PlayerChoice.fromStorage('org.videolan.vlc').id,
      'org.videolan.vlc',
    );
  });

  test('recentSearches deduplicates, orders most-recent first, and caps at 10',
      () async {
    final service = AppSettingsService();
    for (var i = 1; i <= 12; i++) {
      await service.addRecentSearch('Query $i');
    }
    await service.addRecentSearch('query 5');

    final list = service.recentSearches;
    expect(list.length, 10);
    expect(list.first, 'query 5');
    expect(
      list.where((e) => e.toLowerCase() == 'query 5').length,
      1,
    );

    await service.removeRecentSearch('Query 12');
    expect(service.recentSearches.contains('Query 12'), isFalse);

    await service.clearRecentSearches();
    expect(service.recentSearches, isEmpty);
  });
}
