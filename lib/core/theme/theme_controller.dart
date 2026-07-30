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

/// The Students management screen uses the polished roster treatment by
/// default: compact search/filter pills, a rounded data card and clear row
/// actions matching the supplied Student/Teacher references.
final referenceUiProvider = StateProvider<bool>((ref) => true);

/// Whether the app shell's sidebar is collapsed to its icon rail. Toggled by
/// the hamburger at the top of the sidebar; the shell animates the width and
/// the nav swaps full rows for tooltipped icons (with pop-out submenus).
final sidebarCollapsedProvider = StateProvider<bool>((ref) => false);
