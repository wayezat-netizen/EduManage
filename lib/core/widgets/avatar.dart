import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The single avatar shape for the whole app — a photo if [photoUrl] is set,
/// otherwise a colored initials circle. Use [Avatar.forName] for the common
/// "person row in a table/list" case: it derives initials and a deterministic
/// per-name color from [AppTokens.avatarPalette] so the same person always
/// gets the same color.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.initials,
    this.color,
    this.size = 34,
    this.photoUrl,
  }) : _colorSeed = null;

  Avatar.forName(String fullName, {super.key, this.size = 34, this.photoUrl})
    : initials = _initialsOf(fullName),
      color = null,
      _colorSeed = fullName;

  final String initials;
  final Color? color;
  final double size;
  final String? photoUrl;
  final String? _colorSeed;

  static String _initialsOf(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (photoUrl != null) {
      return CircleAvatar(
        radius: size / 2,
        backgroundImage: NetworkImage(photoUrl!),
      );
    }

    final t = Theme.of(context).extension<AppTokens>()!;
    final palette = t.avatarPalette;
    final resolvedColor =
        color ??
        (_colorSeed != null
            ? palette[_colorSeed.hashCode.abs() % palette.length]
            : t.royal);

    // A gentle top-left highlight gives the token dimension without any shadow
    // bleeding into dense table rows — flat-to-base reads as a plastic disc.
    final light = Color.lerp(resolvedColor, Colors.white, 0.18)!;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, resolvedColor],
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}
