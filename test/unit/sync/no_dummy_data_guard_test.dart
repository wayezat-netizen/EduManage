// Item 9 of the verification plan — "spot-check each module for leftover
// hardcoded/static data" — as a standing guard rather than a one-off read.
//
// The seeded roster (`seedClasses` / `seedRosters()`) is legitimate: it is what
// the app serves when there is no database to reach. What is NOT legitimate is
// a presentation-layer file reaching for it directly, because that path runs
// whether or not the school's database answered. Every occurrence the earlier
// audit found had the same consequence: the screen offered classes and pupils
// the live school does not have, and hid the ones it does.
//
// So the invariant is not "never mention the seed" — it is "presentation code
// may only fall back to the seed behind an explicit remote check". A file that
// reads the seed with no gate in it is the regression this catches.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The offline seed entry points. Referencing either from `presentation/`
/// without a gate is the bug shape.
const _seedSymbols = ['seedClasses', 'seedRosters'];

/// What a legitimate fallback looks like: the file decides remote-vs-offline
/// before it reads the seed.
const _remoteGates = [
  'studentsAreRemoteProvider',
  'supabaseIsReady',
  'isRemote',
];

/// Messaging is explicitly out of scope for this verification pass, so its
/// known seed read is recorded here rather than silently skipped — when
/// messaging is picked up, delete the entry and the guard covers it too.
const _outOfScope = {
  'lib/features/messaging/presentation/pages/sms_pages.dart':
      'Messaging is out of scope for the current verification plan.',
};

/// Strips `//` line comments and `///` doc comments.
///
/// Almost every remaining mention of the seed in `presentation/` is a comment
/// explaining what the code used to do and why it no longer does — exactly the
/// history worth keeping. Only real code counts against the guard.
String _codeOnly(String source) {
  final buffer = StringBuffer();
  var inBlockComment = false;
  for (final rawLine in source.split('\n')) {
    var line = rawLine;
    if (inBlockComment) {
      final end = line.indexOf('*/');
      if (end == -1) continue;
      line = line.substring(end + 2);
      inBlockComment = false;
    }
    final blockStart = line.indexOf('/*');
    if (blockStart != -1) {
      inBlockComment = !line.contains('*/', blockStart);
      line = line.substring(0, blockStart);
    }
    final lineComment = line.indexOf('//');
    if (lineComment != -1) line = line.substring(0, lineComment);
    buffer.writeln(line);
  }
  return buffer.toString();
}

Iterable<File> _dartFilesUnder(String path) => Directory(path)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  group('the seeded roster never reaches a live screen', () {
    test('no presentation file reads the seed without a remote gate', () {
      final offenders = <String>[];

      for (final file in _dartFilesUnder('lib')) {
        final relative = file.path.replaceAll(r'\', '/');
        if (!relative.contains('/presentation/')) continue;
        if (_outOfScope.keys.any(relative.endsWith)) continue;

        final code = _codeOnly(file.readAsStringSync());
        final reads = _seedSymbols.where(code.contains).toList();
        if (reads.isEmpty) continue;

        if (!_remoteGates.any(code.contains)) {
          offenders.add('$relative reads ${reads.join(', ')} with no gate');
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'These screens serve seeded demo classes/pupils on the live path.\n'
            'Read the real data instead — teacherClassesProvider for a\n'
            'role-scoped class list, cmrClassRosterProvider for a roster,\n'
            'classesListProvider for {id,name} options — or gate the fallback\n'
            'on studentsAreRemoteProvider.\n  ${offenders.join('\n  ')}',
      );
    });

    test('the seed itself still lives only in an offline store', () {
      // The definitions must stay inside `data/repositories/mock/`. A seed
      // hoisted into a shared or domain file is one import away from becoming
      // the default everywhere.
      final definitions = [
        for (final file in _dartFilesUnder('lib'))
          if (RegExp(
            r'^\s*(const|final|List<\w+>)\s+seed(Classes|Rosters)\b',
            multiLine: true,
          ).hasMatch(file.readAsStringSync()))
            file.path.replaceAll(r'\', '/'),
      ];

      expect(
        definitions,
        isNotEmpty,
        reason: 'The guard found no seed definition at all — has it moved?',
      );
      for (final path in definitions) {
        expect(
          path,
          contains('/data/repositories/mock/'),
          reason: 'The offline seed must not live outside a mock store.',
        );
      }
    });

    test('the out-of-scope list is real, not stale', () {
      // A skip that no longer corresponds to anything is worse than no skip:
      // it reads as coverage. If messaging stops reading the seed, this fails
      // and the entry gets deleted.
      for (final entry in _outOfScope.entries) {
        final file = File(entry.key);
        expect(
          file.existsSync(),
          isTrue,
          reason: '${entry.key} is listed out of scope but does not exist.',
        );
        final code = _codeOnly(file.readAsStringSync());
        expect(
          _seedSymbols.any(code.contains),
          isTrue,
          reason:
              '${entry.key} no longer reads the seed — remove it from '
              '_outOfScope so the guard covers it.',
        );
      }
    });
  });
}
