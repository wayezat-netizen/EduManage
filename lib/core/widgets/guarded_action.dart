/// Runs a user-triggered action that can fail, and reports the failure.
library;

import 'package:flutter/material.dart';

import 'app_snackbar.dart';

/// Awaits [action] and shows an error snackbar if it throws.
///
/// Exists because an exception thrown inside an `onPressed: () async { ... }`
/// callback becomes an *uncaught* async error: it reaches the console and
/// nothing else, so from the user's side the button simply did nothing. Print
/// and export actions are the common case — a missing print service or a
/// failed PDF build must say so rather than look like a dead button.
///
/// Returns true when [action] completed without throwing.
Future<bool> guardedAction(
  BuildContext context,
  Future<void> Function() action, {
  required String failureMessage,
}) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) AppSnackbar.error(context, '$failureMessage: $e');
    return false;
  }
}
