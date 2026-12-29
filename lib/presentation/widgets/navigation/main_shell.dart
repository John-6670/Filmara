import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/device_profile_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/update_provider.dart';
import '../app_snackbar.dart';

class MainShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  static const double desktopBreakpoint = 840;

  const MainShell({
    super.key,
    required this.navigationShell,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  DateTime? _lastBackAt;

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final deviceProfile = Provider.of<DeviceProfileProvider?>(context);
    final isTv = deviceProfile?.isTv ?? false;
    final isLeanback = deviceProfile?.isLeanback ?? false;
    final isWide =
        isLeanback || MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final isWindows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
    final downloadProvider = Provider.of<DownloadProvider?>(context);
    final updateProvider = Provider.of<UpdateProvider?>(context);
    final activeDownloads = downloadProvider?.activeCount ?? 0;

    final showUpdateBanner = updateProvider != null &&
        updateProvider.hasUpdate &&
        !updateProvider.isDismissed;

    Widget wrapShell(Widget child) {
      if (isTv) {
        child = MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: MediaQuery.textScalerOf(context).clamp(
              minScaleFactor: 1.15,
              maxScaleFactor: 1.35,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: child,
          ),
        );
      }
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        child = PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final now = DateTime.now();
            if (_lastBackAt == null ||
                now.difference(_lastBackAt!) > const Duration(seconds: 2)) {
              _lastBackAt = now;
              AppSnackBar.showInfo(
                context,
                'برای خروج دوباره بازگشت را بزنید',
                duration: const Duration(seconds: 2),
              );
            }
          },
          child: child,
        );
      }
      return child;
    }

    Widget buildUpdateBanner() {
      if (!showUpdateBanner) return const SizedBox.shrink();
      final rel = updateProvider.latestRelease!;
      final ready = updateProvider.isReadyToInstall;
      final downloading = updateProvider.isDownloading;
      return Material(
        color: AppColors.surfaceElevated,
        child: Container(
          key: const ValueKey('update_banner'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Icon(
                ready ? Icons.system_update_rounded : Icons.new_releases_rounded,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ready
                      ? 'نسخه ${rel.version} آماده نصب است'
                      : downloading
                          ? 'در حال دانلود نسخه ${rel.version} (${(updateProvider.downloadProgress * 100).round()}%)'
                          : 'نسخه جدید ${rel.version} در دسترس است',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.inkPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!downloading)
                TextButton(
                  onPressed: ready
                      ? updateProvider.installUpdate
                      : updateProvider.downloadUpdate,
                  child: Text(ready ? 'نصب' : 'دانلود'),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: updateProvider.dismissBanner,
              ),
            ],
          ),
        ),
      );
    }

    if (isWide) {
      return wrapShell(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.canvas,
            body: Row(
              children: [
                NavigationRail(
                key: const ValueKey('desktop_nav_rail'),
                backgroundColor: AppColors.surface,
                selectedIndex: navigationShell.currentIndex == 0 ? 0 : 3,
                labelType: NavigationRailLabelType.all,
                indicatorColor: AppColors.accentSoft,
                selectedIconTheme: const IconThemeData(color: AppColors.accent),
                unselectedIconTheme:
                    const IconThemeData(color: AppColors.inkSecondary),
                selectedLabelTextStyle: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                unselectedLabelTextStyle: const TextStyle(
                  color: AppColors.inkSecondary,
                  fontSize: 12,
                ),
                onDestinationSelected: (index) {
                  switch (index) {
                    case 0:
                      navigationShell.goBranch(
                        0,
                        initialLocation: navigationShell.currentIndex == 0,
                      );
                      break;
                    case 1:
                      context.push('/search');
                      break;
                    case 2:
                      context.push('/downloads');
                      break;
                    case 3:
                      navigationShell.goBranch(
                        1,
                        initialLocation: navigationShell.currentIndex == 1,
                      );
                      break;
                    case 4:
                      context.push('/settings');
                      break;
                  }
                },
                leading: Padding(
                  padding: EdgeInsets.symmetric(vertical: isWindows ? 14 : 16),
                  child: isWindows
                      ? Container(
                          key: const ValueKey('windows_nav_rail_brand_icon'),
                          width: 42,
                          height: 42,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Image.asset(
                            'assets/icon/icon.png',
                            fit: BoxFit.contain,
                          ),
                        )
                      : const Icon(
                          Icons.movie_filter_rounded,
                          color: AppColors.accent,
                          size: 28,
                        ),
                ),
                destinations: [
                  const NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: Text('خانه'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.search_rounded),
                    label: Text('جستجو'),
                  ),
                  NavigationRailDestination(
                    icon: Badge.count(
                      count: activeDownloads,
                      isLabelVisible: activeDownloads > 0,
                      backgroundColor: AppColors.accent,
                      textColor: AppColors.canvas,
                      child: const Icon(Icons.download_outlined),
                    ),
                    selectedIcon: Badge.count(
                      count: activeDownloads,
                      isLabelVisible: activeDownloads > 0,
                      backgroundColor: AppColors.accent,
                      textColor: AppColors.canvas,
                      child: const Icon(Icons.download_rounded),
                    ),
                    label: const Text('دانلودها'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: Text('پروفایل'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: Text('تنظیمات'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1, color: AppColors.border),
              Expanded(
                child: Column(
                  children: [
                    buildUpdateBanner(),
                    Expanded(child: navigationShell),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      );
    }

    return wrapShell(
      Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            Column(
              children: [
                if (showUpdateBanner)
                  SafeArea(
                    bottom: false,
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: buildUpdateBanner(),
                    ),
                  ),
                Expanded(child: navigationShell),
              ],
            ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activeDownloads > 0) ...[
                      _ActiveDownloadsFloatingPill(
                        count: activeDownloads,
                        progress: downloadProvider?.aggregateProgress ?? 0.0,
                        onTap: () => context.push('/downloads'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    FloatingBottomDock(
                      currentIndex: navigationShell.currentIndex,
                      onSelectTab: (index) {
                        navigationShell.goBranch(
                          index,
                          initialLocation: index == navigationShell.currentIndex,
                        );
                      },
                      onSearchTap: () => context.push('/search'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

/// Reusable floating pill bottom nav bar (Home & Profile) paired with a
/// circular Search button anchored at physical bottom-right.
class FloatingBottomDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onSearchTap;

  const FloatingBottomDock({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    // Force LTR so the circular search button always sits at physical bottom-right.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Frosted pill bottom nav bar containing Home & Profile
          Flexible(
            child: Container(
              key: const ValueKey('floating_pill_nav'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.48),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.9),
                        width: 1,
                      ),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _NavPillItem(
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: 'خانه',
                            selected: currentIndex == 0,
                            onTap: () => onSelectTab(0),
                          ),
                          const SizedBox(width: 4),
                          _NavPillItem(
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            label: 'پروفایل',
                            selected: currentIndex == 1,
                            onTap: () => onSelectTab(1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Floating circular Search button at physical bottom-right
          Container(
            key: const ValueKey('floating_search_button'),
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.34),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: AppColors.accent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSearchTap,
                child: const Center(
                  child: Icon(
                    Icons.search_rounded,
                    color: AppColors.canvas,
                    size: 27,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveDownloadsFloatingPill extends StatelessWidget {
  final int count;
  final double progress;
  final VoidCallback onTap;

  const _ActiveDownloadsFloatingPill({
    required this.count,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    final label = percent > 0
        ? 'در حال دانلود ($count) • $percent%'
        : 'در حال دانلود ($count)';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('active_downloads_floating_pill'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.downloading_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.inkPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        focusColor: AppColors.accent.withValues(alpha: 0.28),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 21,
                color: selected ? AppColors.canvas : AppColors.inkSecondary,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.canvas : AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
