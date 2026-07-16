/// In-memory notification feed for the admin topbar bell. Mock-repository
/// style, matching how MockStudentRepository / MockAuthService work
/// elsewhere in the app — swap for a real repository once you have a
/// notifications table/endpoint.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String message;
  final String timeLabel;
  final IconData icon;
  final Color color;
}

class NotificationsController extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() => [
        AppNotification(
          id: '1',
          title: 'Fee reminder sent',
          message: 'Batch reminder sent to 12 overdue guardians.',
          timeLabel: '2 hours ago',
          icon: Icons.payments_rounded,
          color: const Color(0xFF1DA96C),
        ),
        AppNotification(
          id: '2',
          title: 'New admission received',
          message: 'A new application was submitted for review.',
          timeLabel: '5 hours ago',
          icon: Icons.school_rounded,
          color: const Color(0xFF134686),
        ),
        AppNotification(
          id: '3',
          title: 'Route 7 delayed',
          message: 'Running approx. 15 minutes late today.',
          timeLabel: 'Yesterday',
          icon: Icons.directions_bus_rounded,
          color: const Color(0xFFE5484D),
        ),
      ];

  void add({required String title, required String message}) {
    state = [
      AppNotification(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        message: message,
        timeLabel: 'Just now',
        icon: Icons.notifications_rounded,
        color: const Color(0xFF134686),
      ),
      ...state,
    ];
  }

  void dismiss(String id) {
    state = state.where((n) => n.id != id).toList();
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsController, List<AppNotification>>(NotificationsController.new);