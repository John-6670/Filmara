import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/services/update_service.dart';
import '../data/models/download/download_task.dart';
import 'app_settings_provider.dart';
import 'device_profile_provider.dart';
import 'download_provider.dart';

class UpdateProvider extends ChangeNotifier {
  final UpdateService _service;
  final AppSettingsProvider _settings;
  final DownloadProvider _downloads;
  final DeviceProfileProvider _deviceProfile;

  ReleaseInfo? _latestRelease;
  ReleaseAsset? _selectedAsset;
  DownloadTask? _updateTask;
  bool _isChecking = false;
  bool _dismissed = false;
  String? _statusMessage;

  UpdateProvider(
    this._service,
    this._settings,
    this._downloads,
    this._deviceProfile,
  ) {
    _downloads.addListener(_syncDownloadTask);
  }

  ReleaseInfo? get latestRelease => _latestRelease;
  ReleaseAsset? get selectedAsset => _selectedAsset;
  DownloadTask? get updateTask => _updateTask;
  bool get isChecking => _isChecking;
  bool get isDismissed => _dismissed;
  String? get statusMessage => _statusMessage;

  bool get hasUpdate {
    final rel = _latestRelease;
    if (rel == null) return false;
    final skipped = _settings.skippedUpdateVersion;
    if (skipped != null && skipped == rel.version) return false;
    return compareSemver(rel.version, AppConstants.appVersion) > 0;
  }

  bool get isReadyToInstall =>
      !kIsWeb &&
      _updateTask != null &&
      _updateTask!.status == DownloadStatus.completed &&
      _selectedAsset != null;

  bool get isDownloading =>
      _updateTask != null &&
      (_updateTask!.status == DownloadStatus.downloading ||
          _updateTask!.status == DownloadStatus.queued);

  double get downloadProgress => _updateTask?.progress ?? 0.0;

  void dismissBanner() {
    _dismissed = true;
    notifyListeners();
  }

  void _syncDownloadTask() {
    final asset = _selectedAsset;
    if (asset == null) return;
    final task = _downloads.updateTasks
        .where((t) => t.url == asset.downloadUrl)
        .firstOrNull;
    if (task != null && task != _updateTask) {
      _updateTask = task;
      notifyListeners();
    }
  }

  Future<void> checkForUpdates({bool force = false}) async {
    if (_isChecking) return;

    if (!force) {
      final last = _settings.lastUpdateCheckAt;
      if (last != null) {
        final elapsed = DateTime.now().millisecondsSinceEpoch - last;
        if (elapsed < UpdateService.checkThrottle.inMilliseconds) {
          return;
        }
      }
    }

    _isChecking = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final release = await _service.fetchLatestRelease();
      await _settings.setLastUpdateCheckAt(
        DateTime.now().millisecondsSinceEpoch,
      );
      _latestRelease = release;
      if (release == null) {
        _statusMessage = force ? 'بررسی نسخه جدید ناموفق بود' : null;
      } else if (compareSemver(release.version, AppConstants.appVersion) > 0) {
        _dismissed = false;
        _selectedAsset = selectReleaseAsset(
          release.assets,
          platform: defaultTargetPlatform,
          isWeb: kIsWeb,
          abis: _deviceProfile.abis,
        );
        _statusMessage = 'نسخه ${release.version} در دسترس است';
        if (_settings.autoDownloadUpdates &&
            !kIsWeb &&
            _selectedAsset != null &&
            !isDownloading &&
            !isReadyToInstall) {
          await downloadUpdate();
        }
      } else if (force) {
        _statusMessage = 'شما از آخرین نسخه (${AppConstants.appVersion}) استفاده می‌کنید';
      }
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  Future<void> downloadUpdate() async {
    final asset = _selectedAsset;
    final rel = _latestRelease;
    if (rel == null) return;
    if (asset == null || kIsWeb) {
      await UpdateService.openReleasePage(rel.htmlUrl);
      return;
    }
    _updateTask = await _downloads.enqueue(
      mediaUrl: rel.htmlUrl,
      title: 'Filmara_${rel.version}',
      quality: asset.name,
      url: asset.downloadUrl,
      kind: DownloadKind.update,
    );
    notifyListeners();
  }

  Future<String> installUpdate() async {
    final rel = _latestRelease;
    final task = _updateTask;
    if (rel == null) return 'error';
    if (task == null || kIsWeb) {
      await UpdateService.openReleasePage(rel.htmlUrl);
      return 'opened';
    }
    if (_selectedAsset?.digest != null) {
      final valid = await UpdateService.verifyDigest(
        task.savePath,
        _selectedAsset!.digest,
      );
      if (!valid) {
        _statusMessage = 'بررسی یکپارچگی فایل ناموفق بود؛ لطفاً دوباره دانلود کنید.';
        notifyListeners();
        return 'hashMismatch';
      }
    }
    return UpdateService.install(task.savePath, htmlUrl: rel.htmlUrl);
  }

  @override
  void dispose() {
    _downloads.removeListener(_syncDownloadTask);
    super.dispose();
  }
}
