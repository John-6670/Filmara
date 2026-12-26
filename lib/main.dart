import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/routes/app_router.dart';
import 'core/services/cache_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'providers/home_provider.dart';
import 'providers/user_activity_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await CacheService().init();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    await windowManager.ensureInitialized();

    const WindowOptions windowOptions = WindowOptions(
      size: Size(1100, 760),
      minimumSize: Size(420, 720),
      center: true,
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.normal,
      skipTaskbar: false,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  runApp(const MyApp());
}

class _OpenSearchIntent extends Intent {
  const _OpenSearchIntent();
}

class _PopRouteIntent extends Intent {
  const _PopRouteIntent();
}

class _RefreshActiveIntent extends Intent {
  const _RefreshActiveIntent();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: appProviders,
      child: Builder(
        builder: (innerContext) => Shortcuts(
          shortcuts: <LogicalKeySet, Intent>{
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyK):
                const _OpenSearchIntent(),
            LogicalKeySet(LogicalKeyboardKey.slash): const _OpenSearchIntent(),
            LogicalKeySet(LogicalKeyboardKey.escape): const _PopRouteIntent(),
            LogicalKeySet(LogicalKeyboardKey.f5): const _RefreshActiveIntent(),
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyR):
                const _RefreshActiveIntent(),
          },
          child: Actions(
            actions: <Type, Action<Intent>>{
              _OpenSearchIntent: CallbackAction<_OpenSearchIntent>(
                onInvoke: (_) {
                  appRouter.push('/search');
                  return null;
                },
              ),
              _PopRouteIntent: CallbackAction<_PopRouteIntent>(
                onInvoke: (_) {
                  if (appRouter.canPop()) {
                    appRouter.pop();
                  }
                  return null;
                },
              ),
              _RefreshActiveIntent: CallbackAction<_RefreshActiveIntent>(
                onInvoke: (_) {
                  final loc = appRouter.routerDelegate.currentConfiguration.uri.path;
                  if (loc == '/') {
                    final activity = innerContext.read<UserActivityProvider>();
                    innerContext.read<HomeProvider>().refresh(
                          watched: activity.watchedHistory,
                          favorites: activity.favorites,
                        );
                  }
                  return null;
                },
              ),
            },
            child: MaterialApp.router(
              title: 'فیلم آرا',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              routerConfig: appRouter,
            ),
          ),
        ),
      ),
    );
  }
}
