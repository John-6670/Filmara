import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/routes/app_router.dart';
import 'core/services/cache_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'providers/app_settings_provider.dart';
import 'providers/home_provider.dart';
import 'providers/player_scan_provider.dart';
import 'providers/update_provider.dart';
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

class _BackIntent extends Intent {
  const _BackIntent();
}

class _RefreshActiveIntent extends Intent {
  const _RefreshActiveIntent();
}

bool _isEditingText() {
  final focusContext = FocusManager.instance.primaryFocus?.context;
  if (focusContext == null) return false;
  if (focusContext.widget is EditableText) return true;
  return focusContext.findAncestorWidgetOfExactType<EditableText>() != null;
}

void _handleBack() {
  final nav = rootNavigatorKey.currentState;
  if (nav != null && nav.canPop()) {
    nav.maybePop();
    return;
  }
  if (appRouter.canPop()) {
    appRouter.pop();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: appProviders,
      child: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PlayerScanProvider>().scan();
      context.read<UpdateProvider>().checkForUpdates();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<PlayerScanProvider>().scan();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWindows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
    final settings = context.watch<AppSettingsProvider>();
    final customBack = settings.backKeyBinding;

    final shortcuts = <ShortcutActivator, Intent>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true):
          const _OpenSearchIntent(),
      const SingleActivator(LogicalKeyboardKey.slash): const _OpenSearchIntent(),
      const SingleActivator(LogicalKeyboardKey.escape): const _BackIntent(),
      const SingleActivator(LogicalKeyboardKey.f5): const _RefreshActiveIntent(),
      const SingleActivator(LogicalKeyboardKey.keyR, control: true):
          const _RefreshActiveIntent(),
      if (isWindows) ...{
        const SingleActivator(LogicalKeyboardKey.browserBack):
            const _BackIntent(),
        const SingleActivator(LogicalKeyboardKey.goBack): const _BackIntent(),
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
            const _BackIntent(),
        if (!_isEditingText())
          const SingleActivator(LogicalKeyboardKey.arrowLeft, control: true):
              const _BackIntent(),
        if (customBack != null)
          customBack.toSingleActivator(): const _BackIntent(),
      },
    };

    Widget app = MaterialApp.router(
      title: 'فیلم آرا',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );

    if (isWindows) {
      app = Listener(
        onPointerDown: (event) {
          if ((event.buttons & kBackMouseButton) != 0) {
            _handleBack();
          }
        },
        child: app,
      );
    }

    return Shortcuts(
      shortcuts: shortcuts,
      child: Actions(
        actions: <Type, Action<Intent>>{
          _OpenSearchIntent: CallbackAction<_OpenSearchIntent>(
            onInvoke: (_) {
              appRouter.push('/search');
              return null;
            },
          ),
          _BackIntent: CallbackAction<_BackIntent>(
            onInvoke: (_) {
              _handleBack();
              return null;
            },
          ),
          _RefreshActiveIntent: CallbackAction<_RefreshActiveIntent>(
            onInvoke: (_) {
              final loc = appRouter.routerDelegate.currentConfiguration.uri.path;
              if (loc == '/') {
                final activity = context.read<UserActivityProvider>();
                context.read<HomeProvider>().refresh(
                      watched: activity.watchedHistory,
                      favorites: activity.favorites,
                    );
              }
              return null;
            },
          ),
        },
        child: app,
      ),
    );
  }
}
