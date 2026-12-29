import 'package:flutter/foundation.dart';

import '../core/platform/platform_bridge.dart';

class DeviceProfileProvider extends ChangeNotifier {
  DeviceProfile _profile = const DeviceProfile();
  bool _loaded = false;

  DeviceProfileProvider({bool autoLoad = true}) {
    if (autoLoad) {
      load();
    }
  }

  DeviceProfile get profile => _profile;
  bool get isLoaded => _loaded;
  bool get isTv => _profile.isTv;
  bool get isQuest => _profile.isQuest;
  bool get isLeanback => _profile.isLeanback;
  List<String> get abis => _profile.abis;

  Future<void> load() async {
    _profile = await PlatformBridge.deviceProfile();
    _loaded = true;
    notifyListeners();
  }

  @visibleForTesting
  void setProfileForTest(DeviceProfile profile) {
    _profile = profile;
    _loaded = true;
    notifyListeners();
  }
}
