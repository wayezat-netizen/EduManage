/// Small presentation helpers local to the Finance module. If a shared money/
/// date formatter later lands in `core/utils`, migrate these to it.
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
