import 'package:flutter/material.dart';

class WindowsQrScanner extends StatelessWidget {
  final ValueChanged<String> onQrDetected;

  const WindowsQrScanner({
    super.key,
    required this.onQrDetected,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
