import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:crypto/crypto.dart';

import '../platform/platform_bridge.dart';

Future<String> installUpdateImpl(String path, {required String htmlUrl}) async {
  if (Platform.isAndroid) {
    return PlatformBridge.installApk(path);
  }
  if (Platform.isWindows) {
    final file = File(path);
    if (!file.existsSync()) return 'error';
    final lower = path.toLowerCase();
    if (lower.endsWith('.exe')) {
      try {
        await Process.start(
          path,
          ['/SILENT', '/CLOSEAPPLICATIONS'],
          mode: ProcessStartMode.detached,
        );
        exit(0);
      } catch (_) {
        return 'error';
      }
    }
    if (lower.endsWith('.zip')) {
      try {
        final appDir = File(Platform.resolvedExecutable).parent.path;
        final exePath = Platform.resolvedExecutable;
        final tempDir = Directory.systemTemp.path;
        final scriptFile = File(
          '$tempDir${Platform.pathSeparator}filmara_update_${DateTime.now().millisecondsSinceEpoch}.ps1',
        );
        final script = '''
Start-Sleep -Seconds 2
Expand-Archive -Path "$path" -DestinationPath "$appDir" -Force
Start-Process -FilePath "$exePath"
Remove-Item -LiteralPath "${scriptFile.path}" -Force -ErrorAction SilentlyContinue
''';
        await scriptFile.writeAsString(script, flush: true);
        await Process.start(
          'powershell',
          [
            '-NoProfile',
            '-ExecutionPolicy',
            'Bypass',
            '-WindowStyle',
            'Hidden',
            '-File',
            scriptFile.path,
          ],
          mode: ProcessStartMode.detached,
        );
        exit(0);
      } catch (_) {
        return 'error';
      }
    }
    return 'openUrl';
  }
  return 'openUrl';
}

Future<bool> verifyFileSha256Impl(String path, String expectedHex) async {
  try {
    final file = File(path);
    if (!file.existsSync()) return false;
    final digest = await sha256.bind(file.openRead()).first;
    final cleanExpected = expectedHex
        .replaceFirst(RegExp(r'^sha256:', caseSensitive: false), '')
        .trim()
        .toLowerCase();
    return digest.toString().toLowerCase() == cleanExpected;
  } catch (_) {
    return false;
  }
}
