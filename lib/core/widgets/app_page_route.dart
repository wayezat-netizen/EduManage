import 'package:flutter/material.dart';

/// The app's one push transition: a cross-fade with a short upward glide.
///
/// In-shell navigation cross-fades (see the router's page builder), but pushed
/// routes — detail screens, full-page forms — used the platform default, so
/// moving *within* the app and moving *into* a form felt like two different
/// products. Every `Navigator.push` in the app should use this.
Route<T> appPageRoute<T>(WidgetBuilder builder, {String? name}) {
  return PageRouteBuilder<T>(
    settings: RouteSettings(name: name),
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondary, child) {
      // Reduce-motion gets the destination with no movement at all.
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.012),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
