/// The app's money and date formatters.
///
/// These started as `finance/presentation/finance_format.dart`, whose own note
/// asked for exactly this move once a shared formatter was needed. It was:
/// Teacher Pay was formatting salaries with its own
/// `NumberFormat.simpleCurrency`, the admin dashboard with a hand-rolled
/// digit-grouping loop, and the student dashboard with `'Rs ${x.round()}'` and
/// no separators at all — so the same rupee amount could render three
/// different ways on three screens.
library;

import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(
  locale: 'en_PK',
  symbol: 'Rs ',
  decimalDigits: 0,
);
final _date = DateFormat('d MMM yyyy');

/// Formats an amount as `Rs 8,500`.
String formatPkr(double amount) => _currency.format(amount);

/// Formats a date as `5 Jul 2026`.
String formatDate(DateTime date) => _date.format(date);
