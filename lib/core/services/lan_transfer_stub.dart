import 'dart:typed_data';

class LanTransferSession {
  final String url;
  final Future<void> done;
  final Future<void> Function() stop;

  const LanTransferSession({
    required this.url,
    required this.done,
    required this.stop,
  });
}

Future<LanTransferSession?> startLanServerImpl(
  Uint8List payload, {
  Duration timeout = const Duration(minutes: 2),
}) async =>
    null;
