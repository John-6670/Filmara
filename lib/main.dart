import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/services/cache_service.dart';
import 'providers/app_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await CacheService().init();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    await windowManager.ensureInitialized();

    const WindowOptions windowOptions = WindowOptions(
      size: Size(450, 900),           // Same aspect ratio as mobile
      minimumSize: Size(450, 900),    // Same as size → prevents resizing
      maximumSize: Size(450, 900),    // Prevents resizing
      center: true,
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.normal,   // Show standard Windows title bar
      skipTaskbar: false,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();

      // Disable maximize button
      await windowManager.setMaximizable(false);
      await windowManager.setResizable(false);   // Extra safety
    });
  }

  runApp(const MyApp());
}

void _setupAspectRatioListener() {
  const double targetAspectRatio = 9 / 16.0; // Portrait ratio

  windowManager.addListener(_AspectRatioWindowListener(targetAspectRatio));
}

// Separate class to avoid name conflict
class _AspectRatioWindowListener extends WindowListener {
  final double aspectRatio;

  _AspectRatioWindowListener(this.aspectRatio);

  @override
  void onWindowResize() async {
    final size = await windowManager.getSize();
    final newHeight = size.width / aspectRatio;

    await windowManager.setSize(
      Size(size.width, newHeight.clamp(640, 1200)), // min/max height
      animate: false,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: appProviders,
      child: MaterialApp.router(
        title: 'فیلم آرا',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: appRouter,
      ),
    );
  }
}