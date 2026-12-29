import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String?> saveBackupFileImpl(Uint8List bytes, String fileName) async {
  try {
    final dir = await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> pickBackupFileImpl() async {
  if (Platform.isWindows) {
    try {
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        'Add-Type -AssemblyName System.Windows.Forms; '
            '\$f = New-Object System.Windows.Forms.OpenFileDialog; '
            '\$f.Filter = "Filmara Backup (*.filmara)|*.filmara|Text (*.txt)|*.txt|All (*.*)|*.*"; '
            'if (\$f.ShowDialog() -eq "OK") { Write-Output \$f.FileName }',
      ]);
      final path = result.stdout.toString().trim();
      if (path.isNotEmpty) {
        final file = File(path);
        if (file.existsSync()) {
          return await file.readAsBytes();
        }
      }
    } catch (_) {}
  }
  return null;
}
