import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/services/activity_transfer_codec.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/navigation/main_shell.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  bool get _supportsCameraScanner {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> _openQrExport(BuildContext context) async {
    final provider = context.read<UserActivityProvider>();
    final bundle = await provider.exportActivityBundle();

    if (!context.mounted) return;

    if (bundle.isEmpty) {
      AppSnackBar.showWarning(
        context,
        'هیچ فعالیتی برای خروجی گرفتن وجود ندارد',
      );
      return;
    }

    final chunks = ActivityTransferCodec.encodeToQrChunks(bundle);
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final sheet = _QrExportSheet(
      bundle: bundle,
      chunks: chunks,
    );

    if (isDesktop) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: sheet,
            ),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => sheet,
      );
    }
  }

  Future<void> _openQrImport(BuildContext context) async {
    final provider = context.read<UserActivityProvider>();
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final sheet = _QrImportSheet(
      supportsCamera: _supportsCameraScanner,
    );

    final ActivityBundle? bundle;
    if (isDesktop) {
      bundle = await showDialog<ActivityBundle>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: sheet,
            ),
          ),
        ),
      );
    } else {
      bundle = await showModalBottomSheet<ActivityBundle>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => sheet,
      );
    }

    if (bundle == null || !context.mounted) return;

    final result = await provider.importActivityBundle(bundle);
    if (!context.mounted) return;

    final msg = result.totalAdded > 0
        ? '${result.totalAdded} مورد جدید اضافه شد (${result.skippedExisting} مورد تکراری حفظ شد)'
        : 'مورد جدیدی یافت نشد (${result.skippedExisting} مورد از قبل موجود بود)';
    AppSnackBar.showInfo(context, msg, duration: const Duration(seconds: 3));
  }

  Future<void> _confirmEraseAll(BuildContext context) async {
    final provider = context.read<UserActivityProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('پاک کردن تمام فعالیت‌ها'),
          content: const Text(
            'آیا مطمئن هستید؟ تمام فیلم‌ها و قسمت‌های دیده‌شده، لیست تماشا و علاقه‌مندی‌ها برای همیشه پاک می‌شوند و قابل بازگردانی نیستند.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.inkPrimary,
              ),
              child: const Text('پاک کردن همه'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      await provider.clearAllActivity();
      if (context.mounted) {
        AppSnackBar.showInfo(context, 'تمام تاریخچه و فعالیت‌ها پاک شد');
      }
    }
  }

  Future<void> _openPlayerPicker(
    BuildContext context,
    AppSettingsProvider settings,
  ) async {
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;

    Widget buildPickerBody(BuildContext pickerContext, {bool isDialog = false}) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: isDialog
                ? BorderRadius.circular(24)
                : const BorderRadius.vertical(top: Radius.circular(24)),
            border: isDialog
                ? Border.all(color: AppColors.border)
                : const Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isDialog) ...[
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'انتخاب پخش‌کننده پیش‌فرض',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final option in ExternalPlayerOption.values)
                    ListTile(
                      key: ValueKey('player_option_${option.storageValue}'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Text(
                        option.labelFa,
                        style: TextStyle(
                          color: settings.externalPlayer == option
                              ? AppColors.accent
                              : AppColors.inkPrimary,
                          fontWeight: settings.externalPlayer == option
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: settings.externalPlayer == option
                          ? const Icon(
                              Icons.check_rounded,
                              color: AppColors.accent,
                            )
                          : null,
                      onTap: () => Navigator.pop(pickerContext, option),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final ExternalPlayerOption? chosen;
    if (isDesktop) {
      chosen = await showDialog<ExternalPlayerOption>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: buildPickerBody(dialogContext, isDialog: true),
          ),
        ),
      );
    } else {
      chosen = await showModalBottomSheet<ExternalPlayerOption>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => buildPickerBody(sheetContext),
      );
    }
    if (chosen != null) {
      await settings.setExternalPlayer(chosen);
    }
  }

  Widget _buildPlaybackSection(
    BuildContext context,
    AppSettingsProvider settings,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'پخش و نمایش'),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SwitchListTile(
                key: const ValueKey('settings_auto_stream_trailer'),
                value: settings.autoStreamTrailer,
                onChanged: settings.setAutoStreamTrailer,
                activeThumbColor: AppColors.accent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: const Text(
                  'پخش خودکار تریلر',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                subtitle: const Text(
                  'پخش خودکار پیش‌نمایش در پس‌زمینه صفحه جزئیات فیلم و سریال',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              SwitchListTile(
                key: const ValueKey('settings_trailer_start_muted'),
                value: settings.trailerStartMuted,
                onChanged: settings.autoStreamTrailer
                    ? settings.setTrailerStartMuted
                    : null,
                activeThumbColor: AppColors.accent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: const Text(
                  'شروع بی‌صدا تریلر',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              _SettingsTile(
                key: const ValueKey('settings_external_player'),
                icon: Icons.play_circle_outline_rounded,
                iconColor: AppColors.accent,
                title: 'پخش‌کننده پیش‌فرض',
                subtitle: settings.externalPlayer.labelFa,
                onTap: () => _openPlayerPicker(context, settings),
              ),
              const Divider(height: 1, color: AppColors.border),
              _SettingsTile(
                key: const ValueKey('settings_downloads_page'),
                icon: Icons.download_rounded,
                iconColor: AppColors.watched,
                title: 'مدیریت دانلودها',
                subtitle: 'مشاهده فایل‌های در حال دانلود و تکمیل‌شده',
                onTap: () => context.push('/downloads'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQrTransferSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'انتقال فعالیت‌ها (کد QR)'),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _SettingsTile(
                key: const ValueKey('settings_export_qr'),
                icon: Icons.qr_code_2_rounded,
                iconColor: AppColors.accent,
                title: 'خروجی با کد QR',
                subtitle: 'ساخت کد QR برای انتقال تاریخچه به دستگاه دیگر',
                onTap: () => _openQrExport(context),
              ),
              const Divider(height: 1, color: AppColors.border),
              _SettingsTile(
                key: const ValueKey('settings_import_qr'),
                icon: Icons.qr_code_scanner_rounded,
                iconColor: AppColors.watched,
                title: 'ورود با کد QR',
                subtitle: 'افزودن موارد جدید بدون بازنویسی فعالیت‌های فعلی',
                onTap: () => _openQrImport(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDataManagementSection(BuildContext context, int totalTracked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'مدیریت داده‌ها'),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.danger.withValues(alpha: 0.35),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: _SettingsTile(
            key: const ValueKey('settings_erase_all'),
            icon: Icons.delete_forever_rounded,
            iconColor: AppColors.danger,
            title: 'پاک کردن تمام تاریخچه و فعالیت‌ها',
            titleColor: AppColors.danger,
            subtitle: totalTracked > 0
                ? 'حذف $totalTracked مورد ثبت‌شده (دیده شده‌ها، لیست تماشا، علاقه‌مندی‌ها)'
                : 'در حال حاضر موردی ثبت نشده است',
            onTap: () => _confirmEraseAll(context),
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacyNote() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        'تمامی داده‌های شما به صورت آفلاین روی دستگاه ذخیره می‌شوند. هنگام ورود با کد QR، موارد تکراری بازنویسی نمی‌شوند و فقط موارد جدید اضافه خواهند شد.',
        style: TextStyle(
          fontSize: 12.5,
          color: AppColors.inkSecondary,
          height: 1.6,
        ),
      ),
    );
  }

  Widget _buildVersionPill() {
    return Center(
      child: Container(
        key: const ValueKey('settings_version_label'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'فیلم آرا • نسخه V3',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final activity = context.watch<UserActivityProvider>();
    final settings = Provider.of<AppSettingsProvider?>(context);
    final totalTracked = activity.watchedHistory.length +
        activity.watchlist.length +
        activity.favorites.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title: const Text('تنظیمات'),
          centerTitle: !isDesktop,
        ),
        body: isDesktop
            ? SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(32, 20, 32, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: settings != null ? 1000 : 640,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (settings != null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: _buildPlaybackSection(context, settings),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildQrTransferSection(context),
                                    const SizedBox(height: 24),
                                    _buildDataManagementSection(
                                      context,
                                      totalTracked,
                                    ),
                                    const SizedBox(height: 18),
                                    _buildPrivacyNote(),
                                  ],
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildQrTransferSection(context),
                          const SizedBox(height: 24),
                          _buildDataManagementSection(context, totalTracked),
                          const SizedBox(height: 18),
                          _buildPrivacyNote(),
                        ],
                        const SizedBox(height: 32),
                        _buildVersionPill(),
                      ],
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  if (settings != null) ...[
                    _buildPlaybackSection(context, settings),
                    const SizedBox(height: 24),
                  ],
                  _buildQrTransferSection(context),
                  const SizedBox(height: 24),
                  _buildDataManagementSection(context, totalTracked),
                  const SizedBox(height: 20),
                  _buildPrivacyNote(),
                  const SizedBox(height: 28),
                  _buildVersionPill(),
                ],
              ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.inkPrimary,
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.titleColor,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          color: titleColor ?? AppColors.inkPrimary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.inkSecondary,
          ),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_left_rounded,
        color: AppColors.inkSecondary,
      ),
    );
  }
}

class _QrExportSheet extends StatefulWidget {
  final ActivityBundle bundle;
  final List<String> chunks;

  const _QrExportSheet({
    required this.bundle,
    required this.chunks,
  });

  @override
  State<_QrExportSheet> createState() => _QrExportSheetState();
}

class _QrExportSheetState extends State<_QrExportSheet> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final total = widget.chunks.length;
    final currentData = widget.chunks[_currentIndex];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'خروجی فعالیت‌ها با کد QR',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.bundle.watched.length} تماشا شده • ${widget.bundle.watchlist.length} لیست تماشا • ${widget.bundle.favorites.length} علاقه‌مندی',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // White QR frame for optimal scanning contrast
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: QrImageView(
                    data: currentData,
                    version: QrVersions.auto,
                    size: 240,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.L,
                  ),
                ),

                if (total > 1) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: _currentIndex > 0
                            ? () => setState(() => _currentIndex--)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'کد ${_currentIndex + 1} از $total',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _currentIndex < total - 1
                            ? () => setState(() => _currentIndex++)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: widget.chunks.join('\n')),
                      );
                      AppSnackBar.showInfo(
                        context,
                        'کد پشتیبان کپی شد',
                        duration: const Duration(seconds: 2),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('کپی کد پشتیبان'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QrImportSheet extends StatefulWidget {
  final bool supportsCamera;

  const _QrImportSheet({required this.supportsCamera});

  @override
  State<_QrImportSheet> createState() => _QrImportSheetState();
}

class _QrImportSheetState extends State<_QrImportSheet> {
  final Map<int, String> _scannedChunks = {};
  int? _expectedTotal;
  bool _completed = false;
  String? _statusMessage;

  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_completed) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;

      final parsed = ActivityTransferCodec.parseChunk(raw);
      if (parsed == null) continue;

      if (_expectedTotal != null && parsed.total != _expectedTotal) {
        setState(() {
          _scannedChunks.clear();
          _expectedTotal = parsed.total;
        });
      } else {
        _expectedTotal ??= parsed.total;
      }

      if (_scannedChunks.containsKey(parsed.index)) continue;

      setState(() {
        _scannedChunks[parsed.index] = parsed.data;
        _statusMessage =
            'اسکن شده: ${_scannedChunks.length} از $_expectedTotal';
      });

      if (_scannedChunks.length == _expectedTotal) {
        try {
          final bundle = ActivityTransferCodec.decodeFromChunks(
            _scannedChunks,
            _expectedTotal!,
          );
          _completed = true;
          if (mounted) Navigator.of(context).pop(bundle);
        } catch (e) {
          setState(() {
            _statusMessage = 'خطا در خواندن کد QR. دوباره تلاش کنید.';
            _scannedChunks.clear();
            _expectedTotal = null;
          });
        }
        return;
      }
    }
  }

  Future<void> _openManualPasteDialog() async {
    final controller = TextEditingController();
    final bundle = await showDialog<ActivityBundle>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('ورود دستی کد پشتیبان'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            style: const TextStyle(
              color: AppColors.inkPrimary,
              fontSize: 12.5,
            ),
            decoration: const InputDecoration(
              hintText: 'کد FMR1|1/1|... را اینجا جای‌گذاری کنید',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final decoded =
                      ActivityTransferCodec.decodeFromText(controller.text);
                  Navigator.pop(dialogContext, decoded);
                } catch (e) {
                  AppSnackBar.showError(
                    dialogContext,
                    'کد پشتیبان نامعتبر است',
                  );
                }
              },
              child: const Text('افزودن'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (bundle != null && mounted) {
      Navigator.of(context).pop(bundle);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'ورود فعالیت‌ها با کد QR',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _statusMessage ??
                      (widget.supportsCamera
                          ? 'دوربین را روی کد QR دستگاه مبدا بگیرید'
                          : 'اسکن دوربین روی ویندوز فعال نیست؛ از کد پشتیبان استفاده کنید'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                if (widget.supportsCamera)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.accent, width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: MobileScanner(
                        onDetect: _onBarcodeDetect,
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.qr_code_rounded,
                          size: 56,
                          color: AppColors.accent,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'برای ورود داده روی ویندوز، کد کپی‌شده را وارد کنید',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openManualPasteDialog,
                    icon: const Icon(Icons.paste_rounded, size: 18),
                    label: const Text('ورود دستی کد پشتیبان'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
