import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:url_launcher/url_launcher.dart';
import 'package:zxing2/qrcode.dart';

import '../../../core/theme/app_theme.dart';

String? _decodeQrFromImageBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  final rgba = decoded.numChannels == 4
      ? decoded
      : decoded.convert(numChannels: 4);
  final raw = rgba.getBytes(order: img.ChannelOrder.rgba);
  final width = rgba.width;
  final height = rgba.height;
  final pixels = Int32List(width * height);
  for (var i = 0; i < pixels.length; i++) {
    final o = i * 4;
    final r = raw[o];
    final g = raw[o + 1];
    final b = raw[o + 2];
    pixels[i] = (0xFF << 24) | (r << 16) | (g << 8) | b;
  }

  final source = RGBLuminanceSource(width, height, pixels);
  final hints = DecodeHints()..put(DecodeHintType.tryHarder);
  final reader = QRCodeReader();

  for (final binarizer in [
    HybridBinarizer(source),
    GlobalHistogramBinarizer(source),
  ]) {
    try {
      final result = reader.decode(BinaryBitmap(binarizer), hints: hints);
      if (result.text.isNotEmpty) return result.text;
    } catch (_) {
      // No QR found with this binarizer; try next.
    }
  }
  return null;
}

class WindowsQrScanner extends StatefulWidget {
  final ValueChanged<String> onQrDetected;

  const WindowsQrScanner({
    super.key,
    required this.onQrDetected,
  });

  @override
  State<WindowsQrScanner> createState() => _WindowsQrScannerState();
}

enum _ScannerPhase {
  discovering,
  noCamera,
  needsPermission,
  permissionDenied,
  initializing,
  scanning,
  error,
}

class _WindowsQrScannerState extends State<WindowsQrScanner> {
  _ScannerPhase _phase = _ScannerPhase.discovering;
  List<CameraDescription> _cameras = const [];
  List<String> _cameraLabels = const [];
  int _selectedIndex = 0;
  int? _cameraId;
  bool _permissionGranted = false;
  bool _isCapturing = false;
  String? _errorMessage;
  Timer? _scanTimer;

  @override
  void initState() {
    super.initState();
    _discoverCameras();
  }

  @override
  void dispose() {
    _stopAndDisposeCamera();
    super.dispose();
  }

  List<String> _buildFriendlyLabels(List<CameraDescription> cameras) {
    final cleaned = cameras.map((c) {
      var name = c.name.trim();
      final angleIdx = name.indexOf('<');
      if (angleIdx > 0) {
        name = name.substring(0, angleIdx).trim();
      }
      if (name.isEmpty) name = 'وب‌کم';
      return name;
    }).toList();

    final counts = <String, int>{};
    for (final n in cleaned) {
      counts[n] = (counts[n] ?? 0) + 1;
    }
    final seen = <String, int>{};
    return cleaned.map((n) {
      if ((counts[n] ?? 0) <= 1) return n;
      final idx = (seen[n] ?? 0) + 1;
      seen[n] = idx;
      return '$n #$idx';
    }).toList();
  }

  Future<void> _discoverCameras({bool preserveSelection = false}) async {
    await _stopAndDisposeCamera();
    if (!mounted) return;
    setState(() {
      _phase = _ScannerPhase.discovering;
      _errorMessage = null;
    });

    try {
      final previousName =
          (preserveSelection && _selectedIndex < _cameras.length)
              ? _cameras[_selectedIndex].name
              : null;
      final cameras = await CameraPlatform.instance.availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() {
          _cameras = const [];
          _cameraLabels = const [];
          _phase = _ScannerPhase.noCamera;
        });
        return;
      }

      var nextIndex = 0;
      if (previousName != null) {
        final found = cameras.indexWhere((c) => c.name == previousName);
        if (found >= 0) nextIndex = found;
      }

      setState(() {
        _cameras = cameras;
        _cameraLabels = _buildFriendlyLabels(cameras);
        _selectedIndex = nextIndex;
      });

      if (_permissionGranted) {
        await _openCamera(nextIndex);
      } else {
        setState(() => _phase = _ScannerPhase.needsPermission);
      }
    } catch (e) {
      if (!mounted) return;
      final lower = e.toString().toLowerCase();
      if (lower.contains('access') || lower.contains('denied') || lower.contains('permission')) {
        setState(() {
          _phase = _ScannerPhase.permissionDenied;
          _errorMessage = 'دسترسی به وب‌کم مسدود است.';
        });
      } else if (lower.contains('no camera') || lower.contains('not found')) {
        setState(() {
          _cameras = const [];
          _cameraLabels = const [];
          _phase = _ScannerPhase.noCamera;
        });
      } else {
        setState(() {
          _phase = _ScannerPhase.error;
          _errorMessage = 'خطا در شناسایی وب‌کم: $e';
        });
      }
    }
  }

  Future<void> _stopAndDisposeCamera() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    final id = _cameraId;
    _cameraId = null;
    if (id != null) {
      try {
        await CameraPlatform.instance.dispose(id);
      } catch (_) {}
    }
  }

  Future<void> _openCamera(int index) async {
    if (index < 0 || index >= _cameras.length) return;
    await _stopAndDisposeCamera();
    if (!mounted) return;

    setState(() {
      _selectedIndex = index;
      _phase = _ScannerPhase.initializing;
      _errorMessage = null;
    });

    int? createdId;
    try {
      final cam = _cameras[index];
      createdId = await CameraPlatform.instance.createCameraWithSettings(
        cam,
        const MediaSettings(
          resolutionPreset: ResolutionPreset.medium,
          enableAudio: false,
        ),
      );
      await CameraPlatform.instance.initializeCamera(createdId);
      if (!mounted) {
        await CameraPlatform.instance.dispose(createdId);
        return;
      }

      setState(() {
        _cameraId = createdId;
        _permissionGranted = true;
        _phase = _ScannerPhase.scanning;
      });
      _startScanLoop();
    } on CameraException catch (e) {
      if (createdId != null) {
        try {
          await CameraPlatform.instance.dispose(createdId);
        } catch (_) {}
      }
      if (!mounted) return;
      final lower = '${e.code} ${e.description}'.toLowerCase();
      if (lower.contains('access') ||
          lower.contains('denied') ||
          lower.contains('permission')) {
        setState(() {
          _phase = _ScannerPhase.permissionDenied;
          _errorMessage = 'دسترسی به وب‌کم توسط ویندوز مسدود شده است.';
        });
      } else {
        setState(() {
          _phase = _ScannerPhase.error;
          _errorMessage = 'خطا در باز کردن وب‌کم: ${e.description ?? e.code}';
        });
      }
    } on PlatformException catch (e) {
      if (createdId != null) {
        try {
          await CameraPlatform.instance.dispose(createdId);
        } catch (_) {}
      }
      if (!mounted) return;
      final lower = '${e.code} ${e.message}'.toLowerCase();
      if (lower.contains('access') ||
          lower.contains('denied') ||
          lower.contains('permission')) {
        setState(() {
          _phase = _ScannerPhase.permissionDenied;
          _errorMessage = 'دسترسی به وب‌کم توسط ویندوز مسدود شده است.';
        });
      } else {
        setState(() {
          _phase = _ScannerPhase.error;
          _errorMessage = 'خطا در باز کردن وب‌کم: ${e.message ?? e.code}';
        });
      }
    } catch (e) {
      if (createdId != null) {
        try {
          await CameraPlatform.instance.dispose(createdId);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _phase = _ScannerPhase.error;
        _errorMessage = 'خطا در باز کردن وب‌کم: $e';
      });
    }
  }

  void _startScanLoop() {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _captureAndDecode();
    });
  }

  Future<void> _captureAndDecode() async {
    if (_isCapturing || !mounted) return;
    final id = _cameraId;
    if (id == null || _phase != _ScannerPhase.scanning) return;

    _isCapturing = true;
    String? tempPath;
    try {
      final xfile = await CameraPlatform.instance.takePicture(id);
      tempPath = xfile.path;
      final bytes = await xfile.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      final text = await compute(_decodeQrFromImageBytes, bytes);
      if (text != null && text.isNotEmpty && mounted) {
        widget.onQrDetected(text);
      }
    } catch (_) {
      // Ignore transient frame capture errors while scanning.
    } finally {
      if (tempPath != null && tempPath.isNotEmpty) {
        try {
          final f = File(tempPath);
          if (f.existsSync()) {
            await f.delete();
          }
        } catch (_) {}
      }
      _isCapturing = false;
    }
  }

  Future<void> _openWindowsPrivacySettings() async {
    final uri = Uri.parse('ms-settings:privacy-webcam');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildCameraSelector() {
    if (_cameras.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        if (_cameras.length > 1)
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: _selectedIndex.clamp(0, _cameras.length - 1),
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'انتخاب وب‌کم',
                isDense: true,
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                for (var i = 0; i < _cameras.length; i++)
                  DropdownMenuItem<int>(
                    value: i,
                    child: Text(
                      _cameraLabels[i],
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (idx) {
                if (idx == null || idx == _selectedIndex) return;
                if (_permissionGranted || _phase == _ScannerPhase.scanning) {
                  _openCamera(idx);
                } else {
                  setState(() => _selectedIndex = idx);
                }
              },
            ),
          )
        else
          Expanded(
            child: Row(
              children: [
                const Icon(
                  Icons.videocam_outlined,
                  size: 18,
                  color: AppColors.inkSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _cameraLabels.first,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'بررسی مجدد وب‌کم‌ها',
          icon: const Icon(Icons.refresh_rounded, size: 20),
          onPressed: () => _discoverCameras(preserveSelection: true),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _ScannerPhase.discovering:
        return const SizedBox(
          height: 220,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.accent),
                SizedBox(height: 12),
                Text(
                  'در حال بررسی وب‌کم‌های سازگار...',
                  style: TextStyle(color: AppColors.inkSecondary),
                ),
              ],
            ),
          ),
        );

      case _ScannerPhase.noCamera:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_outlined,
                size: 44,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(height: 12),
              const Text(
                'وب‌کم سازگاری روی این دستگاه یافت نشد.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'وب‌کم را متصل کنید و دوباره بررسی کنید، یا از تب Wi-Fi / فایل استفاده کنید.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _discoverCameras,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('بررسی مجدد'),
              ),
            ],
          ),
        );

      case _ScannerPhase.needsPermission:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 40,
                color: AppColors.accent,
              ),
              const SizedBox(height: 10),
              const Text(
                'دسترسی به وب‌کم برای اسکن کد QR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _cameras.length > 1
                    ? '${_cameras.length} وب‌کم سازگار شناسایی شد. وب‌کم مورد نظر را انتخاب کنید و اجازه دسترسی بدهید.'
                    : 'برای اسکن کد QR متحرک دستگاه مبدأ، برنامه نیاز به دسترسی به وب‌کم دارد.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _buildCameraSelector(),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _openCamera(_selectedIndex),
                icon: const Icon(Icons.check_rounded),
                label: const Text('اجازه دسترسی به وب‌کم'),
              ),
            ],
          ),
        );

      case _ScannerPhase.permissionDenied:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 40,
                color: AppColors.danger,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? 'دسترسی به وب‌کم مسدود است.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'لطفاً در تنظیمات حریم خصوصی ویندوز اجازه دسترسی به دوربین را برای برنامه‌های دسکتاپ فعال کنید.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _openWindowsPrivacySettings,
                icon: const Icon(Icons.settings_outlined),
                label: const Text('باز کردن تنظیمات دوربین ویندوز'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openCamera(_selectedIndex),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        );

      case _ScannerPhase.initializing:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCameraSelector(),
            const SizedBox(height: 12),
            const SizedBox(
              height: 220,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.accent),
                    SizedBox(height: 12),
                    Text(
                      'در حال راه‌اندازی وب‌کم...',
                      style: TextStyle(color: AppColors.inkSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case _ScannerPhase.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCameraSelector(),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 36,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage ?? 'خطا در راه‌اندازی وب‌کم',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _openCamera(_selectedIndex),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('تلاش مجدد'),
                  ),
                ],
              ),
            ),
          ],
        );

      case _ScannerPhase.scanning:
        final id = _cameraId;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCameraSelector(),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 260,
                width: double.infinity,
                child: id != null
                    ? CameraPlatform.instance.buildPreview(id)
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        );
    }
  }
}
