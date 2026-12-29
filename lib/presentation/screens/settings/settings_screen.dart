import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/activity_transfer_codec.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/quality_utils.dart';
import '../../../core/utils/trailer_diagnostics.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/player_scan_provider.dart';
import '../../../providers/update_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/navigation/main_shell.dart';
import '../../widgets/transfer/transfer_hub_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openTransferExport(BuildContext context) async {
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

    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final sheet = TransferHubSheet(
      exportBundle: bundle,
      isImport: false,
      isDialog: isDesktop,
    );

    if (isDesktop) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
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

  Future<void> _openTransferImport(BuildContext context) async {
    final provider = context.read<UserActivityProvider>();
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final sheet = TransferHubSheet(
      isImport: true,
      isDialog: isDesktop,
    );

    final ActivityBundle? bundle;
    if (isDesktop) {
      bundle = await showDialog<ActivityBundle>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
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
    final scanProvider =
        Provider.of<PlayerScanProvider?>(context, listen: false);
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;

    Widget buildPickerBody(BuildContext pickerContext, {bool isDialog = false}) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setModalState) {
            final players = scanProvider?.players ?? const [];
            final isScanning = scanProvider?.isScanning ?? false;
            final current = settings.externalPlayer;
            return Container(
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
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'انتخاب پخش‌کننده پیش‌فرض',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                          ),
                          if (scanProvider != null)
                            IconButton(
                              tooltip: 'اسکن مجدد',
                              onPressed: isScanning
                                  ? null
                                  : () async {
                                      setModalState(() {});
                                      await scanProvider.scan();
                                      if (ctx.mounted) setModalState(() {});
                                    },
                              icon: isScanning
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.accent,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.refresh_rounded,
                                      color: AppColors.accent,
                                    ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ListTile(
                        key: const ValueKey('player_option_ask'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: const Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.inkSecondary,
                        ),
                        title: Text(
                          const PlayerChoice.ask().label,
                          style: TextStyle(
                            color: current.isAsk
                                ? AppColors.accent
                                : AppColors.inkPrimary,
                            fontWeight: current.isAsk
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        trailing: current.isAsk
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.accent,
                              )
                            : null,
                        onTap: () => Navigator.pop(
                          pickerContext,
                          const PlayerChoice.ask(),
                        ),
                      ),
                      for (final p in players)
                        ListTile(
                          key: ValueKey('player_option_${p.id}'),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: _PlayerIcon(iconBase64: p.iconBase64),
                          title: Text(
                            p.label,
                            style: TextStyle(
                              color: current.id == p.id
                                  ? AppColors.accent
                                  : AppColors.inkPrimary,
                              fontWeight: current.id == p.id
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          trailing: current.id == p.id
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.accent,
                                )
                              : null,
                          onTap: () => Navigator.pop(
                            pickerContext,
                            PlayerChoice.package(p.id, label: p.label),
                          ),
                        ),
                      if (players.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'پخش‌کننده ویدیویی در این دستگاه شناسایی نشد.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    final PlayerChoice? chosen;
    if (isDesktop) {
      chosen = await showDialog<PlayerChoice>(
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
      chosen = await showModalBottomSheet<PlayerChoice>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => buildPickerBody(sheetContext),
      );
    }
    if (chosen != null) {
      await settings.setExternalPlayer(chosen);
    }
  }

  Future<void> _openQualityPicker(
    BuildContext context,
    AppSettingsProvider settings,
  ) async {
    final options = <String?>[null, ...knownQualities];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'کیفیت ترجیحی',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final q in options)
                  ListTile(
                    key: ValueKey('quality_option_${q ?? 'auto'}'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: Text(q ?? 'خودکار (اولین گزینه)'),
                    trailing: settings.preferredQuality == q
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.accent,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetContext, q ?? '__clear__'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (chosen != null) {
      await settings.setPreferredQuality(chosen == '__clear__' ? null : chosen);
    }
  }

  Future<void> _openBackKeyCaptureDialog(
    BuildContext context,
    AppSettingsProvider settings,
  ) async {
    final focusNode = FocusNode();
    BackKeyBinding? captured;

    final result = await showDialog<BackKeyBinding?>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setStateDialog) => KeyboardListener(
            focusNode: focusNode,
            autofocus: true,
            onKeyEvent: (event) {
              if (event is! KeyDownEvent) return;
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.controlLeft ||
                  key == LogicalKeyboardKey.controlRight ||
                  key == LogicalKeyboardKey.shiftLeft ||
                  key == LogicalKeyboardKey.shiftRight ||
                  key == LogicalKeyboardKey.altLeft ||
                  key == LogicalKeyboardKey.altRight ||
                  key == LogicalKeyboardKey.metaLeft ||
                  key == LogicalKeyboardKey.metaRight) {
                return;
              }
              final ctrl = HardwareKeyboard.instance.isControlPressed;
              final alt = HardwareKeyboard.instance.isAltPressed;
              final shift = HardwareKeyboard.instance.isShiftPressed;
              final meta = HardwareKeyboard.instance.isMetaPressed;
              setStateDialog(() {
                captured = BackKeyBinding(
                  keyId: key.keyId,
                  control: ctrl,
                  alt: alt,
                  shift: shift,
                  meta: meta,
                  label: BackKeyBinding.formatLabel(
                    key,
                    control: ctrl,
                    alt: alt,
                    shift: shift,
                    meta: meta,
                  ),
                );
              });
            },
            child: AlertDialog(
              backgroundColor: AppColors.surfaceElevated,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.border),
              ),
              title: const Text('کلید بازگشت سفارشی'),
              content: Text(
                captured != null
                    ? 'کلید انتخاب‌شده: ${captured!.label}'
                    : 'کلید یا ترکیب کلید دلخواه خود را فشار دهید...',
                textAlign: TextAlign.center,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, null),
                  child: const Text('انصراف'),
                ),
                FilledButton(
                  onPressed: captured == null
                      ? null
                      : () => Navigator.pop(dialogContext, captured),
                  child: const Text('ذخیره'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    focusNode.dispose();
    if (result != null) {
      await settings.setBackKeyBinding(result);
    }
  }

  Widget _buildPlaybackSection(
    BuildContext context,
    AppSettingsProvider settings,
  ) {
    final isWindows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'پخش و دانلود'),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'حالت پیش‌فرض ادامه تماشا',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<DefaultPlayMode>(
                      key: const ValueKey('settings_default_play_mode'),
                      segments: const [
                        ButtonSegment(
                          value: DefaultPlayMode.play,
                          icon: Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text('پخش'),
                        ),
                        ButtonSegment(
                          value: DefaultPlayMode.download,
                          icon: Icon(Icons.download_rounded, size: 18),
                          label: Text('دانلود'),
                        ),
                      ],
                      selected: {settings.defaultPlayMode},
                      onSelectionChanged: (set) =>
                          settings.setDefaultPlayMode(set.first),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                key: const ValueKey('settings_preferred_quality'),
                leading: const Icon(
                  Icons.high_quality_rounded,
                  color: AppColors.accent,
                ),
                title: const Text(
                  'کیفیت ترجیحی',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                subtitle: Text(
                  settings.preferredQuality ?? 'خودکار',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.inkSecondary,
                ),
                onTap: () => _openQualityPicker(context, settings),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                key: const ValueKey('settings_external_player'),
                leading: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.accent,
                ),
                title: const Text(
                  'پخش‌کننده پیش‌فرض',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                subtitle: Text(
                  settings.externalPlayer.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.inkSecondary,
                ),
                onTap: () => _openPlayerPicker(context, settings),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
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
                  'در صفحه جزئیات، تریلر به صورت خودکار پخش شود',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              SwitchListTile(
                key: const ValueKey('settings_trailer_start_muted'),
                value: settings.trailerStartMuted,
                onChanged: settings.setTrailerStartMuted,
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
                subtitle: const Text(
                  'تریلرها ابتدا بدون صدا پخش شوند',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              if (isWindows) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  key: const ValueKey('settings_back_key_binding'),
                  leading: const Icon(
                    Icons.keyboard_return_rounded,
                    color: AppColors.accent,
                  ),
                  title: const Text(
                    'کلید بازگشت سفارشی',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  subtitle: Text(
                    settings.backKeyBinding?.label ?? 'تنظیم نشده (Esc / Ctrl+←)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  trailing: settings.backKeyBinding != null
                      ? IconButton(
                          tooltip: 'بازنشانی',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => settings.setBackKeyBinding(null),
                        )
                      : const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.inkSecondary,
                        ),
                  onTap: () => _openBackKeyCaptureDialog(context, settings),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUpdateSection(
    BuildContext context,
    AppSettingsProvider settings,
  ) {
    final updateProvider = Provider.of<UpdateProvider?>(context);
    final rel = updateProvider?.latestRelease;
    final hasUpdate = updateProvider?.hasUpdate ?? false;
    final ready = updateProvider?.isReadyToInstall ?? false;
    final downloading = updateProvider?.isDownloading ?? false;
    final checking = updateProvider?.isChecking ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'به‌روزرسانی'),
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
                key: const ValueKey('settings_auto_download_updates'),
                value: settings.autoDownloadUpdates,
                onChanged: settings.setAutoDownloadUpdates,
                activeThumbColor: AppColors.accent,
                title: const Text(
                  'دانلود خودکار نسخه جدید',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                subtitle: const Text(
                  'در صورت انتشار نسخه جدید، خودکار دانلود شود',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              if (updateProvider != null) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (downloading) ...[
                        LinearProgressIndicator(
                          value: updateProvider.downloadProgress,
                          color: AppColors.accent,
                          backgroundColor: AppColors.surfaceElevated,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (updateProvider.statusMessage != null) ...[
                        Text(
                          updateProvider.statusMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (hasUpdate && rel != null && rel.body.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            rel.body,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      FilledButton.icon(
                        key: const ValueKey('settings_check_update_button'),
                        onPressed: checking || downloading
                            ? null
                            : ready
                                ? updateProvider.installUpdate
                                : hasUpdate
                                    ? updateProvider.downloadUpdate
                                    : () => updateProvider.checkForUpdates(
                                          force: true,
                                        ),
                        icon: checking
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                ready
                                    ? Icons.install_mobile_rounded
                                    : hasUpdate
                                        ? Icons.download_rounded
                                        : Icons.refresh_rounded,
                              ),
                        label: Text(
                          ready
                              ? 'نصب نسخه ${rel?.version ?? ''}'
                              : hasUpdate
                                  ? 'دانلود نسخه ${rel?.version ?? ''}'
                                  : 'بررسی نسخه جدید',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTransferSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'انتقال اطلاعات'),
        const SizedBox(height: 10),
        _SettingsTile(
          key: const ValueKey('settings_export_qr'),
          icon: Icons.upload_rounded,
          iconColor: AppColors.accent,
          title: 'ارسال فعالیت‌ها (QR / Wi-Fi / فایل)',
          subtitle: 'انتقال فیلم‌ها، قسمت‌های دیده‌شده، لیست تماشا و علاقه‌مندی‌ها',
          onTap: () => _openTransferExport(context),
        ),
        const SizedBox(height: 10),
        _SettingsTile(
          key: const ValueKey('settings_import_qr'),
          icon: Icons.download_rounded,
          iconColor: AppColors.watched,
          title: 'دریافت فعالیت‌ها (QR / Wi-Fi / فایل)',
          subtitle: 'دریافت از دستگاه دیگر و ادغام خودکار بدون حذف موارد قبلی',
          onTap: () => _openTransferImport(context),
        ),
        const SizedBox(height: 10),
        _SettingsTile(
          key: const ValueKey('settings_downloads_tile'),
          icon: Icons.download_for_offline_outlined,
          iconColor: AppColors.accent,
          title: 'مدیریت دانلودها',
          subtitle: 'مشاهده، توقف و پخش فایل‌های دانلودشده درون برنامه',
          onTap: () => context.push('/downloads'),
        ),
      ],
    );
  }

  Widget _buildDangerSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(title: 'حریم خصوصی و داده‌ها'),
        const SizedBox(height: 10),
        _SettingsTile(
          key: const ValueKey('settings_erase_all'),
          icon: Icons.delete_forever_rounded,
          iconColor: AppColors.danger,
          title: 'پاک کردن تمام فعالیت‌ها',
          titleColor: AppColors.danger,
          subtitle: 'حذف دائمی تاریخچه تماشا، لیست تماشا و علاقه‌مندی‌ها',
          onTap: () => _confirmEraseAll(context),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final settings = Provider.of<AppSettingsProvider?>(context);
    final trailerError = TrailerDiagnostics.lastError;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title: const Text('تنظیمات'),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isDesktop ? 880 : 680),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 28 : 16,
                16,
                isDesktop ? 28 : 16,
                32,
              ),
              children: [
                if (isDesktop && settings != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildPlaybackSection(context, settings),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTransferSection(context),
                            const SizedBox(height: 24),
                            _buildUpdateSection(context, settings),
                            const SizedBox(height: 24),
                            _buildDangerSection(context),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (settings != null) ...[
                    _buildPlaybackSection(context, settings),
                    const SizedBox(height: 24),
                    _buildUpdateSection(context, settings),
                    const SizedBox(height: 24),
                  ],
                  _buildTransferSection(context),
                  const SizedBox(height: 24),
                  _buildDangerSection(context),
                ],
                if (trailerError != null) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'عیب‌یابی تریلر: $trailerError',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'Filmara V${AppConstants.appVersion}+${AppConstants.appBuildNumber}',
                    key: ValueKey('settings_version_label'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
                      letterSpacing: 0.4,
                    ),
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

class _PlayerIcon extends StatelessWidget {
  final String? iconBase64;
  const _PlayerIcon({this.iconBase64});

  @override
  Widget build(BuildContext context) {
    if (iconBase64 != null && iconBase64!.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(iconBase64!),
            width: 28,
            height: 28,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }
    return const Icon(
      Icons.play_circle_outline_rounded,
      color: AppColors.accent,
      size: 26,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSecondary,
        ),
      ),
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
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        focusColor: AppColors.accent.withValues(alpha: 0.2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
