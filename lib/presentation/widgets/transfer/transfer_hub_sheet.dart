import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/services/activity_transfer_codec.dart';
import '../../../core/services/file_transfer_service.dart';
import '../../../core/services/lan_transfer_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/device_profile_provider.dart';
import '../app_snackbar.dart';
import 'windows_qr_scanner.dart';

class TransferHubSheet extends StatefulWidget {
  final ActivityBundle? exportBundle;
  final bool isImport;
  final bool isDialog;

  const TransferHubSheet({
    super.key,
    this.exportBundle,
    required this.isImport,
    this.isDialog = false,
  });

  @override
  State<TransferHubSheet> createState() => _TransferHubSheetState();
}

class _TransferHubSheetState extends State<TransferHubSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deviceProfile = Provider.of<DeviceProfileProvider?>(context);
    final isLeanback = deviceProfile?.isLeanback ?? false;
    final supportsCamera = !isLeanback &&
        (kIsWeb ||
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: widget.isDialog
              ? BorderRadius.circular(24)
              : const BorderRadius.vertical(top: Radius.circular(24)),
          border: widget.isDialog
              ? Border.all(color: AppColors.border)
              : const Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.isDialog) ...[
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Row(
                  children: [
                    Icon(
                      widget.isImport
                          ? Icons.download_rounded
                          : Icons.upload_rounded,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isImport ? 'دریافت فعالیت‌ها' : 'ارسال فعالیت‌ها',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              TabBar(
                controller: _tabController,
                indicatorColor: AppColors.accent,
                labelColor: AppColors.accent,
                unselectedLabelColor: AppColors.inkSecondary,
                tabs: const [
                  Tab(icon: Icon(Icons.qr_code_2_rounded), text: 'QR خودکار'),
                  Tab(icon: Icon(Icons.wifi_rounded), text: 'Wi-Fi'),
                  Tab(icon: Icon(Icons.insert_drive_file_outlined), text: 'فایل / متن'),
                ],
              ),
              Flexible(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    widget.isImport
                        ? _QrAutoImportTab(supportsCamera: supportsCamera)
                        : _QrAutoExportTab(bundle: widget.exportBundle!),
                    widget.isImport
                        ? const _WifiImportTab()
                        : _WifiExportTab(bundle: widget.exportBundle!),
                    widget.isImport
                        ? const _FileTextImportTab()
                        : _FileTextExportTab(bundle: widget.exportBundle!),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrAutoExportTab extends StatefulWidget {
  final ActivityBundle bundle;
  const _QrAutoExportTab({required this.bundle});

  @override
  State<_QrAutoExportTab> createState() => _QrAutoExportTabState();
}

class _QrAutoExportTabState extends State<_QrAutoExportTab> {
  static const List<int> _alphaLevelLCapacities = [
    25, 47, 77, 114, 154, 195, 224, 279, 335, 395,
    468, 535, 619, 667, 758, 854, 938, 1046, 1153, 1249,
    1352, 1460, 1588, 1704, 1853, 1990, 2132, 2223, 2369, 2520,
    2677, 2840, 3009, 3183, 3351, 3537, 3729, 3927, 4087, 4296,
  ];
  static final RegExp _alphaNumericRegex = RegExp(r'^[0-9A-Z $%*+\-./:]+$');

  bool _isPlaying = true;
  double _fps = 5;
  int _index = 0;
  late List<String> _chunks;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _rebuildChunks();
    _restartTimer();
  }

  void _rebuildChunks() {
    _chunks = ActivityTransferCodec.encodeToQrChunks(widget.bundle);
    if (_index >= _chunks.length) _index = 0;
  }

  Widget _buildOptimalQrView(String data) {
    if (_alphaNumericRegex.hasMatch(data) &&
        data.length <= _alphaLevelLCapacities.last) {
      var typeNumber = 40;
      for (var i = 0; i < _alphaLevelLCapacities.length; i++) {
        if (data.length <= _alphaLevelLCapacities[i]) {
          typeNumber = i + 1;
          break;
        }
      }
      final qrCode = QrCode(typeNumber, QrErrorCorrectLevel.L)
        ..addAlphaNumeric(data);
      return QrImageView.withQr(
        qr: qrCode,
        size: 280,
        backgroundColor: Colors.white,
        gapless: true,
      );
    }
    return QrImageView(
      data: data,
      size: 280,
      backgroundColor: Colors.white,
      errorCorrectionLevel: QrErrorCorrectLevel.L,
      gapless: true,
    );
  }

  void _restartTimer() {
    _timer?.cancel();
    if (!_isPlaying || _chunks.length <= 1) return;
    final ms = (1000 / _fps).round().clamp(100, 2000);
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % _chunks.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _chunks.length;
    final current = _chunks[_index];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: _buildOptimalQrView(current),
          ),
          const SizedBox(height: 12),
          Text(
            'فریم ${_index + 1} از $total (${widget.bundle.totalCount} مورد)',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (total > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'قبلی',
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: () {
                    setState(() {
                      _index = (_index - 1 + total) % total;
                    });
                  },
                ),
                FilledButton.icon(
                  onPressed: () {
                    setState(() => _isPlaying = !_isPlaying);
                    _restartTimer();
                  },
                  icon: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(_isPlaying ? 'توقف' : 'پخش خودکار'),
                ),
                IconButton(
                  tooltip: 'بعدی',
                  icon: const Icon(Icons.skip_previous_rounded),
                  onPressed: () {
                    setState(() {
                      _index = (_index + 1) % total;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text(
                  'سرعت:',
                  style: TextStyle(fontSize: 12, color: AppColors.inkSecondary),
                ),
                Expanded(
                  child: Slider(
                    value: _fps,
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '${_fps.round()} فریم/ثانیه',
                    activeColor: AppColors.accent,
                    onChanged: (v) {
                      setState(() => _fps = v);
                      _restartTimer();
                    },
                  ),
                ),
                Text(
                  '${_fps.round()} fps',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ],
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'بدون پوستر • استاندارد QR نسخه 40 سطح L (بیشترین ظرفیت)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.inkSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrAutoImportTab extends StatefulWidget {
  final bool supportsCamera;
  const _QrAutoImportTab({required this.supportsCamera});

  @override
  State<_QrAutoImportTab> createState() => _QrAutoImportTabState();
}

class _QrAutoImportTabState extends State<_QrAutoImportTab> {
  final Map<int, String> _received = {};
  int? _expectedTotal;
  String? _expectedMagic;
  String? _error;
  bool _completed = false;

  void _handleRawQr(String raw) {
    if (_completed || raw.isEmpty) return;
    final parsed = ActivityTransferCodec.parseChunk(raw);
    if (parsed == null) return;

    if (_expectedTotal != null &&
        (_expectedTotal != parsed.total || _expectedMagic != parsed.magic)) {
      _received.clear();
    }
    _expectedTotal = parsed.total;
    _expectedMagic = parsed.magic;

    if (!_received.containsKey(parsed.index)) {
      setState(() {
        _received[parsed.index] = parsed.data;
        _error = null;
      });
    }

    if (_received.length == _expectedTotal) {
      try {
        final bundle = ActivityTransferCodec.decodeFromChunks(
          _received,
          _expectedTotal!,
          magic: _expectedMagic,
        );
        _completed = true;
        if (mounted) Navigator.of(context).pop(bundle);
      } catch (e) {
        setState(() => _error = 'خطا در رمزگشایی: $e');
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_completed) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      _handleRawQr(raw);
      if (_completed) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.supportsCamera) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'اسکن دوربین در این دستگاه در دسترس نیست.\nلطفاً از تب Wi-Fi یا فایل/متن استفاده کنید.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkSecondary, fontSize: 14),
          ),
        ),
      );
    }

    final total = _expectedTotal ?? 0;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows)
            WindowsQrScanner(onQrDetected: _handleRawQr)
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 260,
                child: MobileScanner(onDetect: _onDetect),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            total > 0
                ? 'دریافت‌شده: ${_received.length} از $total'
                : 'دوربین را روی کد QR متحرک دستگاه مبدأ نگه دارید',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
            ),
          ),
          if (total > 1) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 1; i <= total; i++)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: _received.containsKey(i)
                          ? AppColors.watched
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.border),
                    ),
                  ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}

class _WifiExportTab extends StatefulWidget {
  final ActivityBundle bundle;
  const _WifiExportTab({required this.bundle});

  @override
  State<_WifiExportTab> createState() => _WifiExportTabState();
}

class _WifiExportTabState extends State<_WifiExportTab> {
  LanTransferSession? _session;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (kIsWeb) {
      setState(() {
        _error = 'ارسال مستقیم Wi-Fi در نسخه وب پشتیبانی نمی‌شود؛ از QR یا فایل استفاده کنید.';
      });
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final session = await LanTransferService.startServer(widget.bundle);
      if (!mounted) {
        await session?.stop();
        return;
      }
      if (session == null) {
        setState(() => _error = 'آدرس شبکه محلی (Wi-Fi) یافت نشد.');
      } else {
        setState(() => _session = session);
        session.done.then((_) {
          if (mounted) {
            setState(() => _session = null);
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'خطا در راه‌اندازی سرور: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  void dispose() {
    _session?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_starting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSecondary),
          ),
        ),
      );
    }
    final session = _session;
    if (session == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('انتقال پایان یافت یا زمان تمام شد.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('شروع دوباره'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: QrImageView(
              data: session.url,
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            session.url,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: session.url));
              AppSnackBar.showInfo(context, 'آدرس کپی شد');
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('کپی آدرس'),
          ),
          const SizedBox(height: 10),
          const Text(
            'هر دو دستگاه باید به یک شبکه Wi-Fi متصل باشند. سرور پس از یک دانلود یا ۲ دقیقه بسته می‌شود.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _WifiImportTab extends StatefulWidget {
  const _WifiImportTab();

  @override
  State<_WifiImportTab> createState() => _WifiImportTabState();
}

class _WifiImportTabState extends State<_WifiImportTab> {
  final TextEditingController _urlController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bundle = await LanTransferService.downloadFromUrl(url);
      if (mounted) Navigator.of(context).pop(bundle);
    } catch (e) {
      if (mounted) setState(() => _error = 'دریافت ناموفق: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'آدرس نمایش‌داده‌شده در دستگاه مبدأ را وارد کنید:',
            style: TextStyle(color: AppColors.inkPrimary, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              hintText: 'http://192.168.1.x:PORT/t/...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _fetch,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
            label: const Text('دریافت'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}

class _FileTextExportTab extends StatelessWidget {
  final ActivityBundle bundle;
  const _FileTextExportTab({required this.bundle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () async {
              final saved = await FileTransferService.exportBundle(bundle);
              if (!context.mounted) return;
              if (saved != null) {
                AppSnackBar.showInfo(context, 'فایل ذخیره شد: $saved');
              } else {
                AppSnackBar.showWarning(context, 'ذخیره فایل ناموفق بود');
              }
            },
            icon: const Icon(Icons.save_alt_rounded),
            label: const Text('ذخیره فایل .filmara'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              final chunks = ActivityTransferCodec.encodeToQrChunks(bundle);
              Clipboard.setData(ClipboardData(text: chunks.join('\n')));
              AppSnackBar.showInfo(context, 'متن پشتیبان کپی شد');
            },
            icon: const Icon(Icons.copy_all_rounded),
            label: const Text('کپی به صورت متن'),
          ),
        ],
      ),
    );
  }
}

class _FileTextImportTab extends StatefulWidget {
  const _FileTextImportTab();

  @override
  State<_FileTextImportTab> createState() => _FileTextImportTabState();
}

class _FileTextImportTabState extends State<_FileTextImportTab> {
  final TextEditingController _textController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _importFile() async {
    try {
      final bundle = await FileTransferService.importBundle();
      if (bundle != null && mounted) {
        Navigator.of(context).pop(bundle);
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'خطا در خواندن فایل: $e');
    }
  }

  void _importText() {
    try {
      final bundle =
          ActivityTransferCodec.decodeFromText(_textController.text);
      Navigator.of(context).pop(bundle);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _importFile,
            icon: const Icon(Icons.folder_open_rounded),
            label: const Text('انتخاب فایل .filmara'),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            textDirection: TextDirection.ltr,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'FMR3:1/1:...',
              labelText: 'یا متن پشتیبان را اینجا جای‌گذاری کنید',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _importText,
            icon: const Icon(Icons.check_rounded),
            label: const Text('وارد کردن از متن'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}
