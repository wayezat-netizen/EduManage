/// Root widget — wires the router + active theme into `MaterialApp.router`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/school_identity.dart';
import '../core/theme/app_themes.dart';
import '../core/theme/theme_controller.dart';
import 'router/app_router.dart';

class EduManageApp extends ConsumerWidget {
  const EduManageApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeId = ref.watch(themeControllerProvider);

    return MaterialApp.router(
      title: SchoolIdentity.name,
      debugShowCheckedModeBanner: false,
      theme: AppThemes.themeFor(themeId),
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
