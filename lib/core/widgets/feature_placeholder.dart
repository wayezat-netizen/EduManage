import 'package:flutter/material.dart';

import 'empty_state.dart';

/// Stand-in page for routes that are wired but not yet built. Every nav entry
/// resolves to a real screen from day one, so the team fills these in per the
/// roadmap without touching routing.
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: title,
      message: 'This module is scaffolded and ready to build.',
      icon: Icons.construction_rounded,
    );
  }
}
