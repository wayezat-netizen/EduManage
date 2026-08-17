/// The stretch of the calendar a performance report covers.
///
/// There is deliberately only one period model: a report is always *about a
/// term*, and a monthly report is that term narrowed to one of its months. So
/// the term report and the monthly report share their exam selection and their
/// attendance window, and "Absent Days of Term" means the same thing on both.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'academic_calendar.dart';

class ReportPeriod {
  /// The whole term.
  const ReportPeriod.term(this.term) : month = null;

  /// One month of [term]. [month] is normalised to the first of the month.
  ReportPeriod.month(this.term, DateTime month)
    : month = DateTime(month.year, month.month);

  final Term term;

  /// Null for a term report; the first of the month for a monthly one.
  final DateTime? month;

  bool get isMonthly => month != null;

  /// First day covered. A monthly report never reaches outside its term.
  DateTime get start {
    final m = month;
    if (m == null) return _dateOnly(term.startDate);
    final termStart = _dateOnly(term.startDate);
    return m.isAfter(termStart) ? m : termStart;
  }

  /// Last day covered, inclusive.
  DateTime get end {
    final m = month;
    final termEnd = _dateOnly(term.endDate);
    if (m == null) return termEnd;
    final monthEnd = DateTime(m.year, m.month + 1, 0);
    return monthEnd.isBefore(termEnd) ? monthEnd : termEnd;
  }

  /// The term's own window, which the "of Term" attendance column always uses
  /// even on a monthly report.
  DateTime get termStart => _dateOnly(term.startDate);
  DateTime get termEnd => _dateOnly(term.endDate);

  /// The months of this term, oldest first — the monthly report's picker.
  List<DateTime> get monthsInTerm {
    final out = <DateTime>[];
    var cursor = DateTime(term.startDate.year, term.startDate.month);
    final last = DateTime(term.endDate.year, term.endDate.month);
    while (!cursor.isAfter(last)) {
      out.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return out;
  }

  static const monthNames = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String monthName(DateTime month) => monthNames[month.month - 1];

  /// What the report's title says it covers.
  String get label {
    final m = month;
    return m == null ? term.name : monthName(m);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
