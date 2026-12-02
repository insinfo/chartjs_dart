// PORT NOTE: Dart-only helper (no moment.js counterpart).
//
// moment's last-resort parser (`createFromInputFallback`) is `new Date(string)`.
// On the web the real `Date.parse` is used (see `date_parse_web.dart`); this
// file is only compiled where `dart:js_interop` does not exist (Dart VM, used
// by the unit tests). It emulates V8's `Date.parse`: first the ES5 ISO format
// (date-only forms are UTC, date-time forms without offset are local), then a
// simplified version of V8's legacy parser (`src/date/dateparser.cc`): numbers,
// `/ - . ,` separators, month names, `am`/`pm`, `UTC`/`GMT`/`Z` and `+hhmm`
// offsets, parenthesised comments; unknown words after the first number make
// the result `NaN`. Exotic legacy inputs may differ from the browser.

final RegExp _es5Iso = RegExp(r'^([+-]\d{6}|\d{4})(?:-(\d\d)(?:-(\d\d))?)?'
    r'(?:T(\d\d):(\d\d)(?::(\d\d)(?:\.(\d+))?)?(Z|[+-]\d\d:\d\d)?)?$');

const List<String> _monthNames = <String>[
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];

const List<String> _dayNames = <String>[
  'sun',
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
];

const double _maxTime = 8.64e15;

double _clip(int ms) => ms.abs() > _maxTime ? double.nan : ms.toDouble();

double _make(bool utc, int y, int mo, int d, int h, int mi, int s, int ms) {
  try {
    final dt = utc
        ? DateTime.utc(y, mo + 1, d, h, mi, s, ms)
        : DateTime(y, mo + 1, d, h, mi, s, ms);
    return _clip(dt.millisecondsSinceEpoch);
  } catch (_) {
    return double.nan;
  }
}

/// JS `Date.parse(s)` (time value in ms, `NaN` when not parseable).
double jsDateParse(String s) {
  final iso = _parseIso(s);
  if (iso != null) return iso;
  return _parseLegacy(s);
}

double? _parseIso(String s) {
  final m = _es5Iso.firstMatch(s);
  if (m == null) return null;
  final year = int.parse(m[1]!);
  if (m[1] == '-000000') return double.nan;
  final month = m[2] == null ? 1 : int.parse(m[2]!);
  final day = m[3] == null ? 1 : int.parse(m[3]!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return double.nan;
  if (m[4] == null) {
    return _make(true, year, month - 1, day, 0, 0, 0, 0);
  }
  final hour = int.parse(m[4]!);
  final minute = int.parse(m[5]!);
  final second = m[6] == null ? 0 : int.parse(m[6]!);
  var ms = 0;
  if (m[7] != null) {
    final frac = '${m[7]!}00';
    ms = int.parse(frac.substring(0, 3));
  }
  if (minute > 59 || second > 59) return double.nan;
  if (hour > 24 || (hour == 24 && (minute != 0 || second != 0 || ms != 0))) {
    return double.nan;
  }
  final tz = m[8];
  if (tz == null) {
    return _make(false, year, month - 1, day, hour, minute, second, ms);
  }
  var offset = 0;
  if (tz != 'Z') {
    final sign = tz[0] == '-' ? -1 : 1;
    final oh = int.parse(tz.substring(1, 3));
    final om = int.parse(tz.substring(4, 6));
    if (oh > 23 || om > 59) return double.nan;
    offset = sign * (oh * 60 + om);
  }
  final t = _make(true, year, month - 1, day, hour, minute, second, ms);
  return t.isNaN ? t : t - offset * 60000;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

bool _isAlpha(int c) => (c | 0x20) >= 0x61 && (c | 0x20) <= 0x7a;

double _parseLegacy(String str) {
  final n = str.length;
  var i = 0;
  final day = <int>[];
  int? namedMonth;
  final time = <int>[];
  var timeExpecting = false;
  int? hourOffset;
  int? tz; // minutes east of UTC
  var hasNumber = false;
  int? pendingSign;

  while (i < n) {
    final c = str.codeUnitAt(i);
    if (_isDigit(c)) {
      final start = i;
      while (i < n && _isDigit(str.codeUnitAt(i))) {
        i++;
      }
      final digits = str.substring(start, i);
      final value =
          int.parse(digits.length > 15 ? digits.substring(0, 15) : digits);
      if (pendingSign != null) {
        int hh;
        var mm = 0;
        if (i < n && str.codeUnitAt(i) == 0x3a) {
          hh = value;
          i++;
          final ms = i;
          while (i < n && _isDigit(str.codeUnitAt(i))) {
            i++;
          }
          if (i > ms) mm = int.parse(str.substring(ms, i));
        } else if (digits.length > 2) {
          hh = value ~/ 100;
          mm = value % 100;
        } else {
          hh = value;
        }
        tz = (tz ?? 0) + pendingSign * (hh * 60 + mm);
        pendingSign = null;
        continue;
      }
      if (i < n && str.codeUnitAt(i) == 0x3a) {
        // number followed by ':' -> time component
        if (time.length >= 3) return double.nan;
        time.add(value);
        timeExpecting = true;
        i++;
        continue;
      }
      if (timeExpecting) {
        time.add(value);
        timeExpecting = false;
        if (time.length == 3 &&
            i + 1 < n &&
            str.codeUnitAt(i) == 0x2e &&
            _isDigit(str.codeUnitAt(i + 1))) {
          i++;
          final ms = i;
          while (i < n && _isDigit(str.codeUnitAt(i))) {
            i++;
          }
          final frac = '${str.substring(ms, i)}00';
          time.add(int.parse(frac.substring(0, 3)));
        }
        continue;
      }
      if (day.length >= 3) return double.nan;
      day.add(value);
      hasNumber = true;
      continue;
    }
    if (_isAlpha(c)) {
      final start = i;
      while (i < n && _isAlpha(str.codeUnitAt(i))) {
        i++;
      }
      final word = str.substring(start, i).toLowerCase();
      if (word == 'am' || word == 'pm') {
        hourOffset = word == 'am' ? 0 : 12;
      } else if (word == 'utc' ||
          word == 'ut' ||
          word == 'gmt' ||
          word == 'z') {
        tz = 0;
      } else if (word == 't') {
        // date/time separator
      } else if (word.length >= 3 &&
          _monthNames.contains(word.substring(0, 3))) {
        namedMonth = _monthNames.indexOf(word.substring(0, 3)) + 1;
      } else if (word.length >= 3 && _dayNames.contains(word.substring(0, 3))) {
        // day names are ignored
      } else if (hasNumber) {
        return double.nan;
      }
      continue;
    }
    if ((c == 0x2b || c == 0x2d) &&
        (tz != null || time.isNotEmpty) &&
        i + 1 < n &&
        _isDigit(str.codeUnitAt(i + 1))) {
      pendingSign = c == 0x2d ? -1 : 1;
      i++;
      continue;
    }
    if (c == 0x28) {
      // parenthesised comment
      var depth = 0;
      while (i < n) {
        final cc = str.codeUnitAt(i);
        if (cc == 0x28) depth++;
        if (cc == 0x29) {
          depth--;
          if (depth == 0) {
            i++;
            break;
          }
        }
        i++;
      }
      continue;
    }
    i++;
  }

  // DayComposer::Write
  if (day.isEmpty) return double.nan;
  final comp = <int>[...day];
  while (comp.length < 3) {
    comp.add(1);
  }
  bool isDay(int x) => x >= 1 && x <= 31;
  int year;
  int month;
  int dd;
  if (namedMonth == null) {
    if (!isDay(comp[0])) {
      year = comp[0];
      month = comp[1];
      dd = comp[2];
    } else {
      month = comp[0];
      dd = comp[1];
      year = comp[2];
    }
  } else {
    month = namedMonth;
    if (!isDay(comp[0])) {
      year = comp[0];
      dd = comp[1];
    } else {
      dd = comp[0];
      year = comp[1];
    }
  }
  if (year >= 0 && year <= 49) {
    year += 2000;
  } else if (year >= 50 && year <= 99) {
    year += 1900;
  }
  if (month < 1 || month > 12 || !isDay(dd)) return double.nan;

  // TimeComposer::Write
  while (time.length < 4) {
    time.add(0);
  }
  var hour = time[0];
  final minute = time[1];
  final second = time[2];
  final milli = time[3];
  if (hourOffset != null) {
    if (hour < 0 || hour > 12) return double.nan;
    hour = hour % 12 + hourOffset;
  }
  if (hour > 23 || minute > 59 || second > 59 || milli > 999) {
    if (hour != 24 || minute != 0 || second != 0 || milli != 0) {
      return double.nan;
    }
  }
  if (tz == null) {
    return _make(false, year, month - 1, dd, hour, minute, second, milli);
  }
  final t = _make(true, year, month - 1, dd, hour, minute, second, milli);
  return t.isNaN ? t : t - tz * 60000;
}
