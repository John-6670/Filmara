import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'lan_transfer_stub.dart';

Future<String?> _findLocalIpv4() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        final ip = addr.address;
        if (ip.startsWith('192.168.') ||
            ip.startsWith('10.') ||
            ip.startsWith('172.')) {
          return ip;
        }
      }
    }
    for (final iface in interfaces) {
      if (iface.addresses.isNotEmpty) {
        return iface.addresses.first.address;
      }
    }
  } catch (_) {}
  return null;
}

String _randomToken() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(8, (_) => rnd.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

Future<LanTransferSession?> startLanServerImpl(
  Uint8List payload, {
  Duration timeout = const Duration(minutes: 2),
}) async {
  final ip = await _findLocalIpv4();
  if (ip == null) return null;

  final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
  final token = _randomToken();
  final url = 'http://$ip:${server.port}/t/$token';
  final completer = Completer<void>();
  bool closed = false;

  Future<void> stop() async {
    if (closed) return;
    closed = true;
    await server.close(force: true);
    if (!completer.isCompleted) completer.complete();
  }

  final timer = Timer(timeout, stop);

  server.listen(
    (req) async {
      req.response.headers.set('Access-Control-Allow-Origin', '*');
      if (req.uri.path == '/t/$token') {
        req.response.headers.contentType = ContentType.binary;
        req.response.headers.set(
          'Content-Disposition',
          'attachment; filename="filmara-backup.filmara"',
        );
        req.response.add(payload);
        await req.response.close();
        timer.cancel();
        await stop();
      } else {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      }
    },
    onDone: () {
      timer.cancel();
      if (!completer.isCompleted) completer.complete();
    },
  );

  return LanTransferSession(url: url, done: completer.future, stop: stop);
}
