import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:edumanage/core/config/app_config.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Query real database for diagnostics', () async {
    print('Initializing Supabase with url: ${AppConfig.supabaseUrl}');
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    final client = Supabase.instance.client;
    print('Supabase client initialized.');

    final credentials = [
      {'email': 'admin@edumanage.pk', 'pass': 'admin123'},
      {'email': 'teacher@edumanage.pk', 'pass': 'teacher123'},
      {'email': 'ayesha@edumanage.pk', 'pass': 'ayesha123'},
      {'email': 'wayez@edumanage.pk', 'pass': 'wayez123'},
      {'email': 'hafsa@edumanage.pk', 'pass': 'hafsa123'},
    ];

    User? loggedInUser;
    for (final cred in credentials) {
      final email = cred['email']!;
      final pass = cred['pass']!;
      try {
        print('Attempting login: $email ...');
        final response = await client.auth.signInWithPassword(email: email, password: pass);
        print('SUCCESS login: $email. User ID: ${response.user?.id}');
        loggedInUser = response.user;
        break;
      } catch (e) {
        print('FAILED login: $email -> $e');
      }
    }

    if (loggedInUser == null) {
      print('Could not log in with any credential. Trying to query anonymously...');
    }

    try {
      // Let's query profiles table
      final profiles = await client.from('profiles').select();
      print('Profiles fetched: ${profiles.length}');
      if (profiles.isNotEmpty) {
        print('First profile: ${profiles.first}');
      }

      // Let's query staff table
      final staff = await client.from('staff').select();
      print('Staff fetched: ${staff.length}');
      if (staff.isNotEmpty) {
        print('First staff: ${staff.first}');
      }

      // Let's query teacher assignments
      final assignments = await client.from('teacher_subject_assignments').select();
      print('Teacher subject assignments fetched: ${assignments.length}');
      for (final ass in assignments) {
        print('Assignment: $ass');
      }

      // Let's query sections
      final sections = await client.from('sections').select();
      print('Sections fetched: ${sections.length}');
      for (final sec in sections) {
        print('Section: $sec');
      }

      // Let's query subjects
      final subjects = await client.from('subjects').select();
      print('Subjects fetched: ${subjects.length}');
      for (final sub in subjects) {
        print('Subject: $sub');
      }

      // Let's query homework
      final homework = await client.from('homework').select();
      print('Homework fetched: ${homework.length}');
      for (final hw in homework) {
        print('Homework: $hw');
      }

    } catch (e, st) {
      print('Error querying database: $e\n$st');
    }
  });
}


