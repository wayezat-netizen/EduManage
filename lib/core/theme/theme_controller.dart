/// Holds the active [AppThemeId] and lets the user switch at runtime.
///
/// TODO(team): persist the selection to `profiles.preferences` on change and
/// hydrate it on login. For now it defaults to Clean Blue in memory.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_themes.dart';

class ThemeController extends Notifier<AppThemeId> {
  @override
  AppThemeId build() => AppThemeId.cleanBlue;

  void select(AppThemeId id) => state = id;
}

final themeControllerProvider = NotifierProvider<ThemeController, AppThemeId>(
  ThemeController.new,
);

final referenceUiProvider = StateProvider<bool>((ref) => false);

