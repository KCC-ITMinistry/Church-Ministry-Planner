import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'theme/app_theme.dart';
import 'routing/app_router.dart';

import 'theme/theme_provider.dart';
import 'features/authentication/data/device_token_service.dart';
import 'features/authentication/data/auth_repository.dart';

class ChurchPlannerApp extends ConsumerStatefulWidget {
  const ChurchPlannerApp({super.key});

  @override
  ConsumerState<ChurchPlannerApp> createState() => _ChurchPlannerAppState();
}

class _ChurchPlannerAppState extends ConsumerState<ChurchPlannerApp> {
  
  @override
  void initState() {
    super.initState();
    // Initialize FCM Token Service
    // Using addPostFrameCallback to ensure providers are ready if needed, 
    // though initState is usually fine for reading providers if we don't watch.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Need to import auth_repository.dart to see the provider definition
      // OR move deviceTokenServiceProvider to its own file or use what logic is available.
      // deviceTokenServiceProvider is defined in auth_repository.dart
      ref.read(deviceTokenServiceProvider).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final goRouter = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeProvider);

    ThemeData theme;
    ThemeData darkTheme;
    ThemeMode mode;

    switch (themeMode) {
      case AppThemeMode.light:
        theme = AppTheme.lightTheme;
        darkTheme = AppTheme.lightTheme;
        mode = ThemeMode.light;
        break;
      case AppThemeMode.dark:
        theme = AppTheme.darkTheme;
        darkTheme = AppTheme.darkTheme;
        mode = ThemeMode.dark;
        break;
      case AppThemeMode.plain:
        theme = AppTheme.plainTheme;
        darkTheme = AppTheme.plainTheme;
        mode = ThemeMode.light;
        break;
      default:
        theme = AppTheme.lightTheme;
        darkTheme = AppTheme.lightTheme;
        mode = ThemeMode.light;
        break;
    }

    return MaterialApp.router(
      title: 'Church Ministry Planner',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: darkTheme,
      themeMode: mode,
      routerConfig: goRouter,
    );
  }
}
