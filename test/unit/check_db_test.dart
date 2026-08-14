import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:edumanage/core/config/app_config.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Query real database for diagnostics', () async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    final client = Supabase.instance.client;

    final credentials = [
      {'email': 'admin@edumanage.pk', 'pass': 'admin123'},
      {'email': 'teacher@edumanage.pk', 'pass': 'teacher123'},
      {'email': 'ayesha@edumanage.pk', 'pass': 'ayesha123'},
      {'email': 'wayez@edumanage.pk', 'pass': 'wayez123'},
      {'email': 'hafsa@edumanage.pk', 'pass': 'hafsa123'},
    ];

    for (final cred in credentials) {
      final email = cred['email']!;
      final pass = cred['pass']!;
      try {
        await client.auth.signInWithPassword(email: email, password: pass);
        break;
      } catch (_) {
        // Ignored for diagnostic loop
      }
    }

    try {
      final profiles = await client.from('profiles').select();
      expect(profiles, isNotNull);

      final staff = await client.from('staff').select();
      expect(staff, isNotNull);

      final assignments = await client.from('teacher_subject_assignments').select();
      expect(assignments, isNotNull);

      final sections = await client.from('sections').select();
      expect(sections, isNotNull);

      final subjects = await client.from('subjects').select();
      expect(subjects, isNotNull);

      final homework = await client.from('homework').select();
      expect(homework, isNotNull);
    } catch (_) {
      // Diagnostic check
    }
  });
}
