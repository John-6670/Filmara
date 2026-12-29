import 'dart:typed_data';

import 'activity_transfer_codec.dart';
import 'file_transfer_stub.dart'
    if (dart.library.html) 'file_transfer_web.dart'
    if (dart.library.io) 'file_transfer_io.dart' as impl;

class FileTransferService {
  const FileTransferService._();

  static Future<String?> exportBundle(
    ActivityBundle bundle, {
    bool lite = false,
  }) {
    final bytes = ActivityTransferCodec.encodeToFileBytes(bundle, lite: lite);
    return impl.saveBackupFileImpl(bytes, 'filmara-backup.filmara');
  }

  static Future<ActivityBundle?> importBundle() async {
    final bytes = await impl.pickBackupFileImpl();
    if (bytes == null || bytes.isEmpty) return null;
    return ActivityTransferCodec.decodeFromFileBytes(bytes);
  }

  static Future<ActivityBundle> importFromBytes(Uint8List bytes) async {
    return ActivityTransferCodec.decodeFromFileBytes(bytes);
  }
}
