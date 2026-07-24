import 'package:flutter/material.dart';

/// Custom theme styles and configurations for the EduManage sidebar,
/// emulating the visual aesthetics from the design mockups.
class NavBarStyles {
  NavBarStyles._();

  // Dark slate-navy gradient for the sidebar container (Mockup 1 Leftmost)
  static const List<Color> sidebarGradient = [
    Color(0xFF0F1E4C), // Deep slate-blue/navy at the top
    Color(0xFF060B1F), // Deeper navy-black at the bottom
  ];

  // Colors for the profile info footer container
  static const Color profileBg = Color(0xFF132452); // Semi-transparent-like deep blue
  static const Color profileBorder = Color(0xFF1E356A);
  static const Color onlineIndicatorColor = Color(0xFF10B981); // Bright green dot

  // Active state colors
  static const Color activeBgColor = Color(0xFF2563EB); // Vibrant royal blue
  static const List<Color> activeGradient = [
    Color(0xFF2563EB),
    Color(0xFF3B82F6),
  ];

  // Inactive states
  static const Color inactiveHoverColor = Color(0xFF1E293B);
  static const Color sidebarTextColor = Color(0xFFCBD5E1);
  static const Color sidebarTextMutedColor = Color(0xFF94A3B8);

  // Smooth hover transition duration
  static const Duration hoverDuration = Duration(milliseconds: 200);
}

/// Custom painter to draw the decorative wavy lines at the bottom of the sidebar.
class SidebarWavePainter extends CustomPainter {
  const SidebarWavePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.25, size.height * 0.6,
      size.width * 0.5, size.height * 0.75,
    );
    path.quadraticBezierTo(
      size.width * 0.75, size.height * 0.9,
      size.width, size.height * 0.8,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);

    final paint2 = Paint()
      ..color = color.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;

    final path2 = Path();
    path2.moveTo(0, size.height * 0.8);
    path2.quadraticBezierTo(
      size.width * 0.35, size.height * 0.9,
      size.width * 0.7, size.height * 0.7,
    );
    path2.quadraticBezierTo(
      size.width * 0.85, size.height * 0.6,
      size.width, size.height * 0.7,
    );
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
