import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'activity_transfer_codec.dart';
import 'lan_transfer_stub.dart';
import 'lan_transfer_stub.dart'
    if (dart.library.io) 'lan_transfer_io.dart' as impl;

export 'lan_transfer_stub.dart' show LanTransferSession;

class LanTransferService {
  const LanTransferService._();

  static Future<LanTransferSession?> startServer(
    ActivityBundle bundle, {
    bool lite = false,
    Duration timeout = const Duration(minutes: 2),
  }) {
    final bytes = ActivityTransferCodec.encodeToFileBytes(bundle, lite: lite);
    return impl.startLanServerImpl(bytes, timeout: timeout);
  }

  static Future<ActivityBundle> downloadFromUrl(String url) async {
    final dio = Dio();
    final res = await dio.get<List<int>>(
      url.trim(),
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 15),
      ),
    );
    final data = res.data;
    if (data == null || data.isEmpty) {
      throw const FormatException('پاسخ سرور خالی است');
    }
    return ActivityTransferCodec.decodeFromFileBytes(Uint8List.fromList(data));
  }
}
