/// Central registry of Hive box names + one-shot initialisation.
///
/// The app runs in offline/mock mode by default (no Supabase). To satisfy the
/// hard requirement that data survives closing/reopening the app, every mock
/// repository is backed by a Hive box (IndexedDB on web, a local file on
/// native). Boxes are opened once during bootstrap so repositories — which
/// Riverpod builds synchronously — can read them without awaiting.
library;

import 'package:hive_flutter/hive_flutter.dart';

/// Box names. One box per persisted collection; each stores JSON strings keyed
/// by entity id (see [JsonBoxStore]).
class HiveBoxes {
  const HiveBoxes._();

  static const students = 'students';
  static const registrations = 'registrations';
  static const transfers = 'transfers';
  static const oldStudents = 'old_students';

  static const challans = 'challans';
  static const feePayments = 'fee_payments';
  static const feePlans = 'fee_plans';
  static const scholarships = 'scholarships';

  static const all = <String>[
    students,
    registrations,
    transfers,
    oldStudents,
    challans,
    feePayments,
    feePlans,
    scholarships,
  ];
}

/// Initialise Hive and open every box. Call once in `main()` before `runApp`.
Future<void> initHive() async {
  await Hive.initFlutter();
  for (final name in HiveBoxes.all) {
    if (!Hive.isBoxOpen(name)) {
      await Hive.openBox<String>(name);
    }
  }
}
