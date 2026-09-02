/// Holds the active [AppThemeId] and lets the user switch at runtime.
///
/// The choice is persisted locally so it survives a restart — it used to be
/// in-memory only, so every relaunch silently reverted the user's theme.
///
/// Future enhancement: mirror this to `profiles.preferences` when Supabase is
/// configured, so
/// the choice follows the account across devices. The local value stays the
/// source of truth for offline mode.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../persistence/hive_boxes.dart';
import 'app_themes.dart';

class ThemeController extends Notifier<AppThemeId> {
  static const _key = 'ui.themeId';

  @override
  AppThemeId build() => AppThemeId.fromId(AppMetaStore.getString(_key));

  void select(AppThemeId id) {
    state = id;
    // Store `AppThemeId.id` (the kebab-case value), which is what
    // [AppThemeId.fromId] matches on — and an unknown value falls back to
    // Clean Blue, so a stale key can never leave the app themeless.
    AppMetaStore.setString(_key, id.id);
  }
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
///
/// Seeded from [sidebarCollapsedKey], so a user who prefers the rail is not
/// handed the full menu again on every launch. The shell writes the new value
/// back when the hamburger is tapped.
final sidebarCollapsedProvider = StateProvider<bool>(
  (ref) => AppMetaStore.getBool(sidebarCollapsedKey),
);

/// Storage key for [sidebarCollapsedProvider].
const sidebarCollapsedKey = 'ui.sidebarCollapsed';
