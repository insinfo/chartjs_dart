//! moment.js (subset)
//! version : 2.18.1
//! authors : Tim Wood, Iskren Chernev, Moment.js contributors
//! license : MIT
//! momentjs.com
//
// PORT NOTE: faithful port of the SUBSET of moment.js 2.18.1 (the version
// embedded in `Chart.bundle.js` 2.6.0) needed by `scale.time.js`.
//
// * Only the English locale (`en`, the moment default) exists; `locale(key)`
//   is accepted but every locale resolves to `en`; `moment.defineLocale`,
//   `localeData()`, `calendar`, `from/to/fromNow/toNow` (relative time) and the
//   public `moment.duration` API are not ported (an internal `_Duration` only
//   carries what `add`/`subtract` need).
// * The JS `Date` stored in `m._d` is represented by its time value
//   (`double`, `NaN` for an invalid date). The JS `Date` getters/setters
//   (`getHours`, `setDate`, `setMonth(m, d)`...) are emulated with Dart
//   `DateTime` (local or UTC), which compiles to the JS `Date` on the web and
//   resolves DST gaps/overlaps the same way on the VM.
// * Dart `null` stands for both `undefined` and `null` (PORTING_GUIDE §6), so
//   `moment(null)` behaves like `moment()` / `moment(undefined)` (now), not like
//   the JS `moment(null)` (invalid). Use [momentInvalid] for an invalid moment.
// * `moment.fn` getters/setters (`m.hour()` / `m.hour(5)`) are Dart methods
//   with one optional parameter returning `dynamic` (the number, or the moment
//   for a setter). Numbers are `int` for valid moments and `double.nan` for
//   invalid ones, like the JS `NaN`.
// * `hooks.updateOffset` is a no-op in moment (only moment-timezone overrides
//   it), so its calls are omitted.
// * Top-level `moment.xxx` statics become `momentXxx` (`moment.utc` ->
//   [momentUtc], `moment.unix` -> [momentUnix], `moment.isMoment` ->
//   [isMoment], `moment.ISO_8601` -> [momentISO8601] ...).
library;

import 'dart:math' as math;

import '../js_compat.dart';
import 'date_parse_vm.dart' if (dart.library.js_interop) 'date_parse_web.dart'
    as date_parse;

// ---------------------------------------------------------------------------
// Hooks / globals
// ---------------------------------------------------------------------------

/// `moment.now` (overridable, like `hooks.now`).
double Function() momentNow =
    () => DateTime.now().millisecondsSinceEpoch.toDouble();

/// `moment.suppressDeprecationWarnings`.
bool momentSuppressDeprecationWarnings = false;

/// `moment.deprecationHandler` (`(name, msg)`).
void Function(String? name, String msg)? momentDeprecationHandler;

/// PORT NOTE: `console.warn` used by moment's `warn()`; replaceable.
void Function(String message) momentWarn = print;

/// `moment.defaultFormat`.
String momentDefaultFormat = 'YYYY-MM-DDTHH:mm:ssZ';

/// `moment.defaultFormatUtc`.
String momentDefaultFormatUtc = 'YYYY-MM-DDTHH:mm:ss[Z]';

/// `moment.parseTwoDigitYear` hook.
num Function(Object? input) momentParseTwoDigitYear = (Object? input) {
  return _toInt(input) + (_toInt(input) > 68 ? 1900 : 2000);
};

class _FormatConstant {
  final String name;
  const _FormatConstant(this.name);
  @override
  String toString() => name;
}

/// `moment.ISO_8601` (constant that refers to the ISO standard).
const Object momentISO8601 = _FormatConstant('ISO_8601');

/// `moment.RFC_2822` (constant that refers to the RFC 2822 form).
const Object momentRFC2822 = _FormatConstant('RFC_2822');

/// `moment.version`.
const String momentVersion = '2.18.1';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

void _warn(String msg) {
  if (momentSuppressDeprecationWarnings == false) {
    momentWarn('Deprecation warning: $msg');
  }
}

final Set<String> _deprecations = <String>{};

void _deprecateSimple(String name, String msg) {
  if (momentDeprecationHandler != null) {
    momentDeprecationHandler!(name, msg);
  }
  if (!_deprecations.contains(name)) {
    _warn(msg);
    _deprecations.add(name);
  }
}

double _absFloor(num number) {
  if (number < 0) {
    // -0 -> 0
    final c = number.toDouble().ceilToDouble();
    return c == 0 ? 0.0 : c;
  } else {
    return number.toDouble().floorToDouble();
  }
}

double _toInt(Object? argumentForCoercion) {
  final coercedNumber = jsNumber(argumentForCoercion);
  var value = 0.0;

  if (coercedNumber != 0 && coercedNumber.isFinite) {
    value = _absFloor(coercedNumber);
  }

  return value;
}

double _absRound(num number) {
  if (number < 0) {
    return jsRound(-1 * number) * -1;
  } else {
    return jsRound(number);
  }
}

/// JS `~~x` (ToInt32).
double _tilde(num x) {
  final d = x.toDouble();
  if (!d.isFinite) return 0;
  final t = d.truncateToDouble() % 4294967296.0;
  return t >= 2147483648.0 ? t - 4294967296.0 : t;
}

/// JS `a || b` for numbers (NaN, 0 and -0 are falsy).
num _numOr(num a, num b) => (a == 0 || a.isNaN) ? b : a;

// ---------------------------------------------------------------------------
// JS Date emulation (time values)
// ---------------------------------------------------------------------------

const double _maxTime = 8.64e15;

/// ES `TimeClip`.
double _timeClip(num t) {
  final d = t.toDouble();
  if (!d.isFinite || d.abs() > _maxTime) return double.nan;
  return d.truncateToDouble() + 0.0;
}

class _DateParts {
  final int year;
  final int month; // 0-based (JS)
  final int date;
  final int day; // 0 = Sunday (JS getDay)
  final int hours;
  final int minutes;
  final int seconds;
  final int milliseconds;
  final double timezoneOffset; // JS getTimezoneOffset()

  const _DateParts(this.year, this.month, this.date, this.day, this.hours,
      this.minutes, this.seconds, this.milliseconds, this.timezoneOffset);
}

double _partsCacheTime = double.nan;
bool _partsCacheUtc = false;
_DateParts? _partsCache;

_DateParts? _partsOf(double t, bool utc) {
  if (t.isNaN) return null;
  if (t == _partsCacheTime && utc == _partsCacheUtc && _partsCache != null) {
    return _partsCache;
  }
  final dt = DateTime.fromMillisecondsSinceEpoch(t.toInt(), isUtc: utc);
  final parts = _DateParts(
      dt.year,
      dt.month - 1,
      dt.day,
      dt.weekday % 7,
      dt.hour,
      dt.minute,
      dt.second,
      dt.millisecond,
      utc ? 0.0 : -dt.timeZoneOffset.inMilliseconds / 60000);
  _partsCacheTime = t;
  _partsCacheUtc = utc;
  _partsCache = parts;
  return parts;
}

/// JS `new Date(y, mo, d, h, mi, s, ms).getTime()` (local) or
/// `Date.UTC(y, mo, d, h, mi, s, ms)` (utc).
///
/// PORT NOTE: the JS constructor maps years 0..99 to 1900..1999 and moment
/// fixes it back with `setFullYear(y)`; `DateTime` keeps the year as given,
/// which is the result moment wants.
double _makeDate(bool utc, num y,
    [num mo = 0, num d = 1, num h = 0, num mi = 0, num s = 0, num ms = 0]) {
  if (!y.isFinite ||
      !mo.isFinite ||
      !d.isFinite ||
      !h.isFinite ||
      !mi.isFinite ||
      !s.isFinite ||
      !ms.isFinite) {
    return double.nan;
  }
  final yy = y.toDouble().truncateToDouble();
  final mm = mo.toDouble().truncateToDouble();
  final dd = d.toDouble().truncateToDouble();
  final hh = h.toDouble().truncateToDouble();
  final mi2 = mi.toDouble().truncateToDouble();
  final ss = s.toDouble().truncateToDouble();
  final mss = ms.toDouble().truncateToDouble();
  // Guard against int64 overflow inside DateTime (JS would give NaN).
  final approx = (yy - 1970) * 31556952000.0 +
      mm * 2629746000.0 +
      dd * 864e5 +
      hh * 36e5 +
      mi2 * 6e4 +
      ss * 1e3 +
      mss;
  if (yy.abs() > 1e7 ||
      mm.abs() > 1e8 ||
      dd.abs() > 1e10 ||
      hh.abs() > 1e12 ||
      mi2.abs() > 1e14 ||
      ss.abs() > 1e16 ||
      mss.abs() > 1e17 ||
      approx.abs() > _maxTime + 864e5 * 800) {
    return double.nan;
  }
  try {
    final dt = utc
        ? DateTime.utc(yy.toInt(), mm.toInt() + 1, dd.toInt(), hh.toInt(),
            mi2.toInt(), ss.toInt(), mss.toInt())
        : DateTime(yy.toInt(), mm.toInt() + 1, dd.toInt(), hh.toInt(),
            mi2.toInt(), ss.toInt(), mss.toInt());
    return _timeClip(dt.millisecondsSinceEpoch);
  } catch (_) {
    return double.nan;
  }
}

/// JS `date['set' + (utc ? 'UTC' : '') + unit](value[, value2])`, returning
/// the new time value.
double _dateSetter(double t, bool utc, String unit, num value, [num? value2]) {
  _DateParts? p;
  if (t.isNaN) {
    if (unit != 'FullYear') return double.nan;
    // setFullYear: "If t is NaN, set t to +0".
    p = _partsOf(0, true);
  } else {
    p = _partsOf(t, utc);
  }
  final q = p!;
  switch (unit) {
    case 'FullYear':
      return _makeDate(utc, value, q.month, q.date, q.hours, q.minutes,
          q.seconds, q.milliseconds);
    case 'Month':
      return _makeDate(utc, q.year, value, value2 ?? q.date, q.hours, q.minutes,
          q.seconds, q.milliseconds);
    case 'Date':
      return _makeDate(utc, q.year, q.month, value, q.hours, q.minutes,
          q.seconds, q.milliseconds);
    case 'Hours':
      return _makeDate(utc, q.year, q.month, q.date, value, q.minutes,
          q.seconds, q.milliseconds);
    case 'Minutes':
      return _makeDate(utc, q.year, q.month, q.date, q.hours, value, q.seconds,
          q.milliseconds);
    case 'Seconds':
      return _makeDate(utc, q.year, q.month, q.date, q.hours, q.minutes, value,
          q.milliseconds);
    case 'Milliseconds':
      return _makeDate(
          utc, q.year, q.month, q.date, q.hours, q.minutes, q.seconds, value);
  }
  throw ArgumentError.value(unit, 'unit');
}

/// JS `date['get' + (utc ? 'UTC' : '') + unit]()`.
num _dateGetter(double t, bool utc, String unit) {
  final p = _partsOf(t, utc);
  if (p == null) return double.nan;
  switch (unit) {
    case 'FullYear':
      return p.year;
    case 'Month':
      return p.month;
    case 'Date':
      return p.date;
    case 'Day':
      return p.day;
    case 'Hours':
      return p.hours;
    case 'Minutes':
      return p.minutes;
    case 'Seconds':
      return p.seconds;
    case 'Milliseconds':
      return p.milliseconds;
  }
  throw ArgumentError.value(unit, 'unit');
}

double _getTimezoneOffset(double t) {
  final p = _partsOf(t, false);
  return p == null ? double.nan : p.timezoneOffset;
}

// ---------------------------------------------------------------------------
// Parsing flags / config
// ---------------------------------------------------------------------------

class _ParsingFlags {
  bool empty = false;
  List<String> unusedTokens = <String>[];
  List<String> unusedInput = <String>[];
  int overflow = -2;
  int charsLeftOver = 0;
  bool nullInput = false;
  String? invalidMonth;
  bool invalidFormat = false;
  bool userInvalidated = false;
  bool iso = false;
  List<num?> parsedDateParts = <num?>[];
  String? meridiem;
  bool rfc2822 = false;
  bool weekdayMismatch = false;
  String? invalidWeekday;
  bool? bigHour;
  bool? overflowDayOfYear;
  bool? overflowWeeks;
  bool? overflowWeekday;
  num? score;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'empty': empty,
        'unusedTokens': List<String>.of(unusedTokens),
        'unusedInput': List<String>.of(unusedInput),
        'overflow': overflow,
        'charsLeftOver': charsLeftOver,
        'nullInput': nullInput,
        'invalidMonth': invalidMonth,
        'invalidFormat': invalidFormat,
        'userInvalidated': userInvalidated,
        'iso': iso,
        'parsedDateParts': List<num?>.of(parsedDateParts),
        'meridiem': meridiem,
        'rfc2822': rfc2822,
        'weekdayMismatch': weekdayMismatch,
        if (invalidWeekday != null) 'invalidWeekday': invalidWeekday,
        if (bigHour != null) 'bigHour': bigHour,
        if (overflowDayOfYear != null) '_overflowDayOfYear': overflowDayOfYear,
        if (overflowWeeks != null) '_overflowWeeks': overflowWeeks,
        if (overflowWeekday != null) '_overflowWeekday': overflowWeekday,
        if (score != null) 'score': score,
      };

  void extendFrom(Map<String, dynamic> flags) {
    flags.forEach((key, value) {
      switch (key) {
        case 'empty':
          empty = value == true;
        case 'overflow':
          overflow = (value as num).toInt();
        case 'charsLeftOver':
          charsLeftOver = (value as num).toInt();
        case 'nullInput':
          nullInput = value == true;
        case 'invalidMonth':
          invalidMonth = value?.toString();
        case 'invalidFormat':
          invalidFormat = value == true;
        case 'userInvalidated':
          userInvalidated = value == true;
        case 'iso':
          iso = value == true;
        case 'meridiem':
          meridiem = value?.toString();
        case 'rfc2822':
          rfc2822 = value == true;
        case 'weekdayMismatch':
          weekdayMismatch = value == true;
        case 'invalidWeekday':
          invalidWeekday = value?.toString();
        case 'bigHour':
          bigHour = value as bool?;
      }
    });
  }
}

_ParsingFlags _getParsingFlags(_Config m) {
  return m._pf ??= _ParsingFlags();
}

/// The `config` object of moment (also the base of [Moment], since moment
/// passes moments where it expects a config: `new Moment(checkOverflow(m))`).
class _Config {
  bool? _isAMomentObject;
  Object? _i;
  Object? _f;
  Object? _l;
  bool? _strict;
  num? _tzm;
  bool? _isUTC;
  bool? _useUTC;
  num? _offset;
  _ParsingFlags? _pf;
  bool? _isValid;

  /// The JS `Date` (its time value); `null` while no Date exists.
  double? _d;
  List<num?>? _a;
  Map<String, num?>? _w;
  num? _dayOfYear;
  bool? _nextDay;
  String? _meridiem;
  bool? _isPm;
  bool? _changeInProgress;
}

bool _isValidConfig(_Config m) {
  if (m._isValid == null) {
    final flags = _getParsingFlags(m);
    final parsedParts = flags.parsedDateParts.any((i) => i != null);
    var isNowValid = !(m._d ?? double.nan).isNaN &&
        flags.overflow < 0 &&
        !flags.empty &&
        !jsTruthy(flags.invalidMonth) &&
        !jsTruthy(flags.invalidWeekday) &&
        !flags.nullInput &&
        !flags.invalidFormat &&
        !flags.userInvalidated &&
        (!jsTruthy(flags.meridiem) ||
            (jsTruthy(flags.meridiem) && parsedParts));

    if (m._strict == true) {
      isNowValid = isNowValid &&
          flags.charsLeftOver == 0 &&
          flags.unusedTokens.isEmpty &&
          flags.bigHour == null;
    }

    m._isValid = isNowValid;
  }
  return m._isValid!;
}

Moment _createInvalid([Map<String, dynamic>? flags]) {
  final m = _createUTC(double.nan);
  if (flags != null) {
    _getParsingFlags(m).extendFrom(flags);
  } else {
    _getParsingFlags(m).userInvalidated = true;
  }

  return m;
}

T _copyConfig<T extends _Config>(T to, _Config from) {
  if (from._isAMomentObject != null) {
    to._isAMomentObject = from._isAMomentObject;
  }
  if (from._i != null) {
    to._i = from._i;
  }
  if (from._f != null) {
    to._f = from._f;
  }
  if (from._l != null) {
    to._l = from._l;
  }
  if (from._strict != null) {
    to._strict = from._strict;
  }
  if (from._tzm != null) {
    to._tzm = from._tzm;
  }
  if (from._isUTC != null) {
    to._isUTC = from._isUTC;
  }
  if (from._offset != null) {
    to._offset = from._offset;
  }
  if (from._pf != null) {
    to._pf = _getParsingFlags(from);
  }
  // PORT NOTE: `_locale` is always `en`.

  return to;
}

/// moment's `extend(config, other)` (copies every defined own property).
void _extendConfig(_Config a, _Config b) {
  if (b._isAMomentObject != null) a._isAMomentObject = b._isAMomentObject;
  if (b._i != null) a._i = b._i;
  if (b._f != null) a._f = b._f;
  if (b._l != null) a._l = b._l;
  if (b._strict != null) a._strict = b._strict;
  if (b._tzm != null) a._tzm = b._tzm;
  if (b._isUTC != null) a._isUTC = b._isUTC;
  if (b._useUTC != null) a._useUTC = b._useUTC;
  if (b._offset != null) a._offset = b._offset;
  if (b._pf != null) a._pf = b._pf;
  if (b._isValid != null) a._isValid = b._isValid;
  if (b._d != null) a._d = b._d;
  if (b._a != null) a._a = b._a;
  if (b._w != null) a._w = b._w;
  if (b._dayOfYear != null) a._dayOfYear = b._dayOfYear;
  if (b._nextDay != null) a._nextDay = b._nextDay;
  if (b._meridiem != null) a._meridiem = b._meridiem;
  if (b._isPm != null) a._isPm = b._isPm;
}

/// `moment.isMoment(obj)`.
bool isMoment(Object? obj) {
  return obj is Moment;
}

/// `moment.isDate(input)`.
bool momentIsDate(Object? input) => input is DateTime;

// ---------------------------------------------------------------------------
// Units
// ---------------------------------------------------------------------------

final Map<String, String> _aliases = _initAliases();

Map<String, String> _initAliases() {
  final aliases = <String, String>{};
  void addUnitAlias(String unit, String shorthand) {
    final lowerCase = unit.toLowerCase();
    aliases[lowerCase] = aliases['${lowerCase}s'] = aliases[shorthand] = unit;
  }

  addUnitAlias('month', 'M');
  addUnitAlias('year', 'y');
  addUnitAlias('week', 'w');
  addUnitAlias('isoWeek', 'W');
  addUnitAlias('day', 'd');
  addUnitAlias('weekday', 'e');
  addUnitAlias('isoWeekday', 'E');
  addUnitAlias('hour', 'h');
  addUnitAlias('weekYear', 'gg');
  addUnitAlias('isoWeekYear', 'GG');
  addUnitAlias('quarter', 'Q');
  addUnitAlias('date', 'D');
  addUnitAlias('dayOfYear', 'DDD');
  addUnitAlias('minute', 'm');
  addUnitAlias('second', 's');
  addUnitAlias('millisecond', 'ms');
  return aliases;
}

const Map<String, int> _priorities = <String, int>{
  'month': 8,
  'year': 1,
  'week': 5,
  'isoWeek': 5,
  'day': 11,
  'weekday': 11,
  'isoWeekday': 11,
  'hour': 13,
  'weekYear': 1,
  'isoWeekYear': 1,
  'quarter': 7,
  'date': 9,
  'dayOfYear': 4,
  'minute': 14,
  'second': 15,
  'millisecond': 16,
};

String? _normalizeUnits(Object? units) {
  return units is String
      ? (_aliases[units] ?? _aliases[units.toLowerCase()])
      : null;
}

/// `moment.normalizeUnits(units)`.
String? momentNormalizeUnits(Object? units) => _normalizeUnits(units);

Map<String, Object?> _normalizeObjectUnits(Map<dynamic, dynamic> inputObject) {
  final normalizedInput = <String, Object?>{};

  inputObject.forEach((prop, value) {
    final normalizedProp = _normalizeUnits(prop is String ? prop : '$prop');
    if (normalizedProp != null) {
      normalizedInput[normalizedProp] = value;
    }
  });

  return normalizedInput;
}

List<String> _getPrioritizedUnits(Map<String, Object?> unitsObj) {
  final units = unitsObj.keys.toList();
  // PORT NOTE: Array#sort is stable in modern engines; keep insertion order
  // on ties.
  final indexed = <int>[for (var i = 0; i < units.length; i++) i];
  indexed.sort((a, b) {
    final c = (_priorities[units[a]] ?? 0) - (_priorities[units[b]] ?? 0);
    return c != 0 ? c : a - b;
  });
  return <String>[for (final i in indexed) units[i]];
}

// ---------------------------------------------------------------------------
// Locale (en)
// ---------------------------------------------------------------------------

const List<String> _defaultLocaleMonths = <String>[
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
const List<String> _defaultLocaleMonthsShort = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _defaultLocaleWeekdays = <String>[
  'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', //
  'Saturday',
];
const List<String> _defaultLocaleWeekdaysShort = <String>[
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];
const List<String> _defaultLocaleWeekdaysMin = <String>[
  'Su',
  'Mo',
  'Tu',
  'We',
  'Th',
  'Fr',
  'Sa',
];

/// Week config of `en`: Sunday is the first day of the week (dow 0); the
/// week that contains Jan 1st is the first week of the year (doy 6).
const int _weekDow = 0;
const int _weekDoy = 6;

const String _invalidDate = 'Invalid date';

final Map<String, String> _longDateFormatCache = <String, String>{
  'LTS': 'h:mm:ss A',
  'LT': 'h:mm A',
  'L': 'MM/DD/YYYY',
  'LL': 'MMMM D, YYYY',
  'LLL': 'MMMM D, YYYY h:mm A',
  'LLLL': 'dddd, MMMM D, YYYY h:mm A',
};

final RegExp _reLongDateLower = RegExp(r'MMMM|MM|DD|dddd');

String? _longDateFormat(String key) {
  final format = _longDateFormatCache[key];
  final formatUpper = _longDateFormatCache[key.toUpperCase()];

  if (format != null || formatUpper == null) {
    return format;
  }

  return _longDateFormatCache[key] =
      formatUpper.replaceAllMapped(_reLongDateLower, (m) {
    return m[0]!.substring(1);
  });
}

String _ordinal(num number) {
  final b = jsMod(number, 10);
  final output = (_toInt(jsMod(number, 100) / 10) == 1)
      ? 'th'
      : (b == 1)
          ? 'st'
          : (b == 2)
              ? 'nd'
              : (b == 3)
                  ? 'rd'
                  : 'th';
  return jsToString(number) + output;
}

final RegExp _dayOfMonthOrdinalParse = RegExp(r'\d{1,2}(th|st|nd|rd)');
final RegExp _dayOfMonthOrdinalParseLenient =
    RegExp(r'\d{1,2}(th|st|nd|rd)' '|' r'\d{1,2}');

final RegExp _defaultLocaleMeridiemParse =
    RegExp(r'[ap]\.?m?\.?', caseSensitive: false);

bool _localeIsPM(Object? input) {
  final s = jsToString(input).toLowerCase();
  return s.isNotEmpty && s[0] == 'p';
}

String _localeMeridiem(num hours, num minutes, bool isLower) {
  if (hours > 11) {
    return isLower ? 'pm' : 'PM';
  } else {
    return isLower ? 'am' : 'AM';
  }
}

String _localeMonths(Moment m) =>
    _listAt(_defaultLocaleMonths, m._getNum('Month'));
String _localeMonthsShort(Moment m) =>
    _listAt(_defaultLocaleMonthsShort, m._getNum('Month'));
String _localeWeekdays(Moment m) =>
    _listAt(_defaultLocaleWeekdays, m._dayNum());
String _localeWeekdaysShort(Moment m) =>
    _listAt(_defaultLocaleWeekdaysShort, m._dayNum());
String _localeWeekdaysMin(Moment m) =>
    _listAt(_defaultLocaleWeekdaysMin, m._dayNum());

/// `array[index]` with JS `undefined` (printed `'undefined'`) when out of range.
String _listAt(List<String> list, num index) {
  if (index.isNaN || index < 0 || index >= list.length || index % 1 != 0) {
    return 'undefined';
  }
  return list[index.toInt()];
}

final List<RegExp?> _monthsParse = List<RegExp?>.filled(12, null);
final List<RegExp?> _longMonthsParse = List<RegExp?>.filled(12, null);
final List<RegExp?> _shortMonthsParse = List<RegExp?>.filled(12, null);

int? _localeMonthsParse(String monthName, String? format, bool? strict) {
  // TODO: add sorting
  // Sorting makes sure if one month (or abbr) is a prefix of another
  // see sorting in computeMonthsParse
  final isStrict = strict == true;
  for (var i = 0; i < 12; i++) {
    // make the regex if we don't have it already
    if (isStrict && _longMonthsParse[i] == null) {
      _longMonthsParse[i] = RegExp(
          '^${_defaultLocaleMonths[i].replaceFirst('.', '')}\$',
          caseSensitive: false);
      _shortMonthsParse[i] = RegExp(
          '^${_defaultLocaleMonthsShort[i].replaceFirst('.', '')}\$',
          caseSensitive: false);
    }
    if (!isStrict && _monthsParse[i] == null) {
      final regex =
          '^${_defaultLocaleMonths[i]}|^${_defaultLocaleMonthsShort[i]}';
      _monthsParse[i] =
          RegExp(regex.replaceFirst('.', ''), caseSensitive: false);
    }
    // test the regex
    if (isStrict &&
        format == 'MMMM' &&
        _longMonthsParse[i]!.hasMatch(monthName)) {
      return i;
    } else if (isStrict &&
        format == 'MMM' &&
        _shortMonthsParse[i]!.hasMatch(monthName)) {
      return i;
    } else if (!isStrict && _monthsParse[i]!.hasMatch(monthName)) {
      return i;
    }
  }
  return null;
}

final List<RegExp?> _weekdaysParse = List<RegExp?>.filled(7, null);
final List<RegExp?> _minWeekdaysParse = List<RegExp?>.filled(7, null);
final List<RegExp?> _shortWeekdaysParse = List<RegExp?>.filled(7, null);
final List<RegExp?> _fullWeekdaysParse = List<RegExp?>.filled(7, null);

int? _localeWeekdaysParse(String weekdayName, String? format, bool? strict) {
  final isStrict = strict == true;
  for (var i = 0; i < 7; i++) {
    // make the regex if we don't have it already
    if (isStrict && _fullWeekdaysParse[i] == null) {
      _fullWeekdaysParse[i] = RegExp(
          '^${_defaultLocaleWeekdays[i].replaceFirst('.', '.?')}\$',
          caseSensitive: false);
      _shortWeekdaysParse[i] = RegExp(
          '^${_defaultLocaleWeekdaysShort[i].replaceFirst('.', '.?')}\$',
          caseSensitive: false);
      _minWeekdaysParse[i] = RegExp(
          '^${_defaultLocaleWeekdaysMin[i].replaceFirst('.', '.?')}\$',
          caseSensitive: false);
    }
    if (_weekdaysParse[i] == null) {
      final regex = '^${_defaultLocaleWeekdays[i]}'
          '|^${_defaultLocaleWeekdaysShort[i]}'
          '|^${_defaultLocaleWeekdaysMin[i]}';
      _weekdaysParse[i] =
          RegExp(regex.replaceFirst('.', ''), caseSensitive: false);
    }
    // test the regex
    if (isStrict &&
        format == 'dddd' &&
        _fullWeekdaysParse[i]!.hasMatch(weekdayName)) {
      return i;
    } else if (isStrict &&
        format == 'ddd' &&
        _shortWeekdaysParse[i]!.hasMatch(weekdayName)) {
      return i;
    } else if (isStrict &&
        format == 'dd' &&
        _minWeekdaysParse[i]!.hasMatch(weekdayName)) {
      return i;
    } else if (!isStrict && _weekdaysParse[i]!.hasMatch(weekdayName)) {
      return i;
    }
  }
  return null;
}

// ---------------------------------------------------------------------------
// Date helpers
// ---------------------------------------------------------------------------

const int _YEAR = 0;
const int _MONTH = 1;
const int _DATE = 2;
const int _HOUR = 3;
const int _MINUTE = 4;
const int _SECOND = 5;
const int _MILLISECOND = 6;
const int _WEEK = 7;
const int _WEEKDAY = 8;

num _daysInMonth(num? year, num? month) {
  if (year == null || month == null) return double.nan;
  return _dateGetter(_makeDate(true, year, month + 1, 0), true, 'Date');
}

num _daysInYear(num year) {
  return _isLeapYear(year) ? 366 : 365;
}

bool _isLeapYear(num year) {
  return (jsMod(year, 4) == 0 && jsMod(year, 100) != 0) ||
      jsMod(year, 400) == 0;
}

/// moment's `createUTCDate(y, m, d)` (time value).
double _createUTCDate(num y, [num m = 0, num d = 1]) {
  return _makeDate(true, y, m, d);
}

// start-of-first-week - start-of-year
num _firstWeekOffset(num year, int dow, int doy) {
  // first-week day -- which january is always in the first week (4 for iso, 1 for other)
  final fwd = 7 + dow - doy;
  // first-week day local weekday -- which local weekday is fwd
  final fwdlw = jsMod(
      7 + _dateGetter(_createUTCDate(year, 0, fwd), true, 'Day') - dow, 7);

  return -fwdlw + fwd - 1;
}

class _YearDay {
  final num year;
  final num dayOfYear;
  const _YearDay(this.year, this.dayOfYear);
}

// https://en.wikipedia.org/wiki/ISO_week_date#Calculating_a_date_given_the_year.2C_week_number_and_weekday
_YearDay _dayOfYearFromWeeks(
    num year, num week, num weekday, int dow, int doy) {
  final localWeekday = jsMod(7 + weekday - dow, 7);
  final weekOffset = _firstWeekOffset(year, dow, doy);
  final dayOfYear = 1 + 7 * (week - 1) + localWeekday + weekOffset;
  num resYear;
  num resDayOfYear;

  if (dayOfYear <= 0) {
    resYear = year - 1;
    resDayOfYear = _daysInYear(resYear) + dayOfYear;
  } else if (dayOfYear > _daysInYear(year)) {
    resYear = year + 1;
    resDayOfYear = dayOfYear - _daysInYear(year);
  } else {
    resYear = year;
    resDayOfYear = dayOfYear;
  }

  return _YearDay(resYear, resDayOfYear);
}

class _WeekYear {
  final num week;
  final num year;
  const _WeekYear(this.week, this.year);
}

_WeekYear _weekOfYear(Moment mom, int dow, int doy) {
  final year = mom._getNum('FullYear');
  final weekOffset = _firstWeekOffset(year, dow, doy);
  final week = ((mom._dayOfYearNum() - weekOffset - 1) / 7).floorToDouble() + 1;
  num resWeek;
  num resYear;

  if (week < 1) {
    resYear = year - 1;
    resWeek = week + _weeksInYear(resYear, dow, doy);
  } else if (week > _weeksInYear(year, dow, doy)) {
    resWeek = week - _weeksInYear(year, dow, doy);
    resYear = year + 1;
  } else {
    resYear = year;
    resWeek = week;
  }

  return _WeekYear(resWeek, resYear);
}

num _weeksInYear(num year, int dow, int doy) {
  final weekOffset = _firstWeekOffset(year, dow, doy);
  final weekOffsetNext = _firstWeekOffset(year + 1, dow, doy);
  return (_daysInYear(year) - weekOffset + weekOffsetNext) / 7;
}

/// Converts a JS number to `int` when integral (getter results).
num _jsInt(num v) {
  if (v is int) return v;
  if (v.isFinite && v == v.truncateToDouble() && v.abs() < 9007199254740992) {
    return v.toInt();
  }
  return v;
}

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

String _zeroFill(num number, int targetLength, [bool forceSign = false]) {
  final absNumber = jsNumToString(number.abs());
  final zerosToFill = targetLength - absNumber.length;
  final sign = number >= 0;
  return (sign ? (forceSign ? '+' : '') : '-') +
      jsNumToString(math.pow(10.0, math.max(0, zerosToFill))).substring(1) +
      absNumber;
}

final RegExp _formattingTokens = RegExp(
    r'(\[[^\[]*\])|(\\)?([Hh]mm(ss)?|Mo|MM?M?M?|Do|DDDo|DD?D?D?|ddd?d?|do?|w[o|w]?|W[o|W]?|Qo?|YYYYYY|YYYYY|YYYY|YY|gg(ggg?)?|GG(GGG?)?|e|E|a|A|hh?|HH?|kk?|mm?|ss?|S{1,9}|x|X|zz?|ZZ?|.)');

final RegExp _localFormattingTokens =
    RegExp(r'(\[[^\[]*\])|(\\)?(LTS|LT|LL?L?L?|l{1,4})');

typedef _TokenFn = Object? Function(Moment m, String format);

final Map<String, List<Object>> _formatFunctions = <String, List<Object>>{};

final Map<String, _TokenFn> _formatTokenFunctions = _initFormatTokens();

// token:    'M'
// padded:   ['MM', 2]
// ordinal:  'Mo'
// callback: function () { this.month() + 1 }
void _addFormatToken(Map<String, _TokenFn> functions, String? token,
    List<Object>? padded, String? ordinal, _TokenFn func) {
  if (token != null) {
    functions[token] = func;
  }
  if (padded != null) {
    final length = padded[1] as int;
    final forceSign = padded.length > 2 && padded[2] == true;
    functions[padded[0] as String] = (Moment m, String format) {
      return _zeroFill(func(m, format) as num, length, forceSign);
    };
  }
  if (ordinal != null) {
    functions[ordinal] = (Moment m, String format) {
      return _ordinal(func(m, format) as num);
    };
  }
}

num _hFormat(Moment m) => _numOr(jsMod(m._getNum('Hours'), 12), 12);

num _kFormat(Moment m) => _numOr(m._getNum('Hours'), 24);

Map<String, _TokenFn> _initFormatTokens() {
  final f = <String, _TokenFn>{};
  void add(String? token, List<Object>? padded, String? ordinal,
          _TokenFn func) =>
      _addFormatToken(f, token, padded, ordinal, func);

  // month
  add('M', <Object>['MM', 2], 'Mo', (m, _) => m._getNum('Month') + 1);
  add('MMM', null, null, (m, format) => _localeMonthsShort(m));
  add('MMMM', null, null, (m, format) => _localeMonths(m));

  // year
  add('Y', null, null, (m, _) {
    final y = m._getNum('FullYear');
    return y <= 9999 ? jsToString(y) : '+${jsToString(y)}';
  });
  add(null, <Object>['YY', 2], null,
      (m, _) => jsMod(m._getNum('FullYear'), 100));
  add(null, <Object>['YYYY', 4], null, (m, _) => m._getNum('FullYear'));
  add(null, <Object>['YYYYY', 5], null, (m, _) => m._getNum('FullYear'));
  add(null, <Object>['YYYYYY', 6, true], null, (m, _) => m._getNum('FullYear'));

  // week
  add('w', <Object>['ww', 2], 'wo', (m, _) => m.week() as num);
  add('W', <Object>['WW', 2], 'Wo', (m, _) => m.isoWeek() as num);

  // day of week
  add('d', null, 'do', (m, _) => m.day() as num);
  add('dd', null, null, (m, format) => _localeWeekdaysMin(m));
  add('ddd', null, null, (m, format) => _localeWeekdaysShort(m));
  add('dddd', null, null, (m, format) => _localeWeekdays(m));
  add('e', null, null, (m, _) => m.weekday() as num);
  add('E', null, null, (m, _) => m.isoWeekday() as num);

  // hour
  add('H', <Object>['HH', 2], null, (m, _) => m._getNum('Hours'));
  add('h', <Object>['hh', 2], null, (m, _) => _hFormat(m));
  add('k', <Object>['kk', 2], null, (m, _) => _kFormat(m));
  add('hmm', null, null, (m, _) {
    return jsToString(_hFormat(m)) + _zeroFill(m._getNum('Minutes'), 2);
  });
  add('hmmss', null, null, (m, _) {
    return jsToString(_hFormat(m)) +
        _zeroFill(m._getNum('Minutes'), 2) +
        _zeroFill(m._getNum('Seconds'), 2);
  });
  add('Hmm', null, null, (m, _) {
    return jsToString(m._getNum('Hours')) + _zeroFill(m._getNum('Minutes'), 2);
  });
  add('Hmmss', null, null, (m, _) {
    return jsToString(m._getNum('Hours')) +
        _zeroFill(m._getNum('Minutes'), 2) +
        _zeroFill(m._getNum('Seconds'), 2);
  });

  // meridiem
  add('a', null, null, (m, _) {
    return _localeMeridiem(m._getNum('Hours'), m._getNum('Minutes'), true);
  });
  add('A', null, null, (m, _) {
    return _localeMeridiem(m._getNum('Hours'), m._getNum('Minutes'), false);
  });

  // offset
  _TokenFn offset(String separator) => (m, _) {
        var offset = m.utcOffset() as num;
        var sign = '+';
        if (offset < 0) {
          offset = -offset;
          sign = '-';
        }
        return sign +
            _zeroFill(_tilde(offset / 60), 2) +
            separator +
            _zeroFill(jsMod(_tilde(offset), 60), 2);
      };
  add('Z', null, null, offset(':'));
  add('ZZ', null, null, offset(''));

  // week year
  add(null, <Object>['gg', 2], null, (m, _) => jsMod(m.weekYear() as num, 100));
  add(null, <Object>['GG', 2], null,
      (m, _) => jsMod(m.isoWeekYear() as num, 100));
  add(null, <Object>['gggg', 4], null, (m, _) => m.weekYear() as num);
  add(null, <Object>['ggggg', 5], null, (m, _) => m.weekYear() as num);
  add(null, <Object>['GGGG', 4], null, (m, _) => m.isoWeekYear() as num);
  add(null, <Object>['GGGGG', 5], null, (m, _) => m.isoWeekYear() as num);

  // quarter
  add('Q', null, 'Qo', (m, _) => m.quarter() as num);

  // day of month
  add('D', <Object>['DD', 2], 'Do', (m, _) => m._getNum('Date'));

  // day of year
  add('DDD', <Object>['DDDD', 3], 'DDDo', (m, _) => m._dayOfYearNum());

  // minute / second
  add('m', <Object>['mm', 2], null, (m, _) => m._getNum('Minutes'));
  add('s', <Object>['ss', 2], null, (m, _) => m._getNum('Seconds'));

  // millisecond
  add('S', null, null, (m, _) => _tilde(m._getNum('Milliseconds') / 100));
  add(null, <Object>['SS', 2], null,
      (m, _) => _tilde(m._getNum('Milliseconds') / 10));
  add(null, <Object>['SSS', 3], null, (m, _) => m._getNum('Milliseconds'));
  add(null, <Object>['SSSS', 4], null,
      (m, _) => m._getNum('Milliseconds') * 10);
  add(null, <Object>['SSSSS', 5], null,
      (m, _) => m._getNum('Milliseconds') * 100);
  add(null, <Object>['SSSSSS', 6], null,
      (m, _) => m._getNum('Milliseconds') * 1000);
  add(null, <Object>['SSSSSSS', 7], null,
      (m, _) => m._getNum('Milliseconds') * 10000);
  add(null, <Object>['SSSSSSSS', 8], null,
      (m, _) => m._getNum('Milliseconds') * 100000);
  add(null, <Object>['SSSSSSSSS', 9], null,
      (m, _) => m._getNum('Milliseconds') * 1000000);

  // timezone
  add('z', null, null, (m, _) => m.zoneAbbr());
  add('zz', null, null, (m, _) => m.zoneName());

  // timestamp
  add('X', null, null, (m, _) => m.unix());
  add('x', null, null, (m, _) => m.valueOf());

  return f;
}

final RegExp _reBracketStart = RegExp(r'\[[\s\S]');
final RegExp _reBracketEnds = RegExp(r'^\[|\]$');

String _removeFormattingTokens(String input) {
  if (_reBracketStart.hasMatch(input)) {
    return input.replaceAll(_reBracketEnds, '');
  }
  return input.replaceAll('\\', '');
}

List<Object> _makeFormatFunction(String format) {
  final array = <Object>[];
  for (final match in _formattingTokens.allMatches(format)) {
    final token = match[0]!;
    final fn = _formatTokenFunctions[token];
    if (fn != null) {
      array.add(fn);
    } else {
      array.add(_removeFormattingTokens(token));
    }
  }
  return array;
}

// format date using native date object
String _formatMoment(Moment m, String format) {
  if (!m.isValid()) {
    return _invalidDate;
  }

  format = _expandFormat(format);
  final array = _formatFunctions[format] ??= _makeFormatFunction(format);

  final output = StringBuffer();
  for (final item in array) {
    if (item is String) {
      output.write(item);
    } else {
      output.write(jsToString((item as _TokenFn)(m, format)));
    }
  }
  return output.toString();
}

String _expandFormat(String format) {
  var i = 5;

  String replaceLongDateFormatTokens(Match input) {
    return _longDateFormat(input[0]!) ?? input[0]!;
  }

  while (i >= 0 && _localFormattingTokens.hasMatch(format)) {
    format = format.replaceAllMapped(
        _localFormattingTokens, replaceLongDateFormatTokens);
    i -= 1;
  }

  return format;
}

// ---------------------------------------------------------------------------
// Parsing
// ---------------------------------------------------------------------------

final RegExp _match1 = RegExp(r'\d'); //       0 - 9
final RegExp _match2 = RegExp(r'\d\d'); //      00 - 99
final RegExp _match3 = RegExp(r'\d{3}'); //     000 - 999
final RegExp _match4 = RegExp(r'\d{4}'); //    0000 - 9999
final RegExp _match6 = RegExp(r'[+-]?\d{6}'); // -999999 - 999999
final RegExp _match1to2 = RegExp(r'\d\d?'); //       0 - 99
final RegExp _match3to4 = RegExp(r'\d\d\d\d?'); //     999 - 9999
final RegExp _match5to6 = RegExp(r'\d\d\d\d\d\d?'); //   99999 - 999999
final RegExp _match1to3 = RegExp(r'\d{1,3}'); //       0 - 999
final RegExp _match1to4 = RegExp(r'\d{1,4}'); //       0 - 9999
final RegExp _match1to6 = RegExp(r'[+-]?\d{1,6}'); // -999999 - 999999

final RegExp _matchUnsigned = RegExp(r'\d+'); //       0 - inf
final RegExp _matchSigned = RegExp(r'[+-]?\d+'); //    -inf - inf

// +00:00 -00:00 +0000 -0000 or Z
final RegExp _matchOffset = RegExp(r'Z|[+-]\d\d:?\d\d', caseSensitive: false);
// +00 -00 +00:00 -00:00 +0000 -0000 or Z
final RegExp _matchShortOffset =
    RegExp(r'Z|[+-]\d\d(?::?\d\d)?', caseSensitive: false);

// 123456789 123456789.123
final RegExp _matchTimestamp = RegExp(r'[+-]?\d+(\.\d{1,3})?');

// any word (or two) characters or numbers including two/three word month in arabic.
// includes scottish gaelic two word and hyphenated months
final RegExp _matchWord = RegExp(
    r"[0-9]*['a-z\u00A0-\u05FF\u0700-\uD7FF\uF900-\uFDCF\uFDF0-\uFFEF]+|[\u0600-\u06FF\/]+(\s*?[\u0600-\u06FF]+){1,2}",
    caseSensitive: false);

typedef _RegexFn = RegExp Function(bool isStrict);

final Map<String, _RegexFn> _regexes = _initRegexes();

Map<String, _RegexFn> _initRegexes() {
  final r = <String, _RegexFn>{};
  void addRegexToken(String token, RegExp regex, [RegExp? strictRegex]) {
    r[token] = (bool isStrict) {
      return (isStrict && strictRegex != null) ? strictRegex : regex;
    };
  }

  addRegexToken('M', _match1to2);
  addRegexToken('MM', _match1to2, _match2);
  // PORT NOTE: `en` has no `monthsParseExact`, so `monthsShortRegex` /
  // `monthsRegex` (and the weekday ones) are `matchWord` (strict or not).
  addRegexToken('MMM', _matchWord);
  addRegexToken('MMMM', _matchWord);

  addRegexToken('Y', _matchSigned);
  addRegexToken('YY', _match1to2, _match2);
  addRegexToken('YYYY', _match1to4, _match4);
  addRegexToken('YYYYY', _match1to6, _match6);
  addRegexToken('YYYYYY', _match1to6, _match6);

  addRegexToken('w', _match1to2);
  addRegexToken('ww', _match1to2, _match2);
  addRegexToken('W', _match1to2);
  addRegexToken('WW', _match1to2, _match2);

  addRegexToken('d', _match1to2);
  addRegexToken('e', _match1to2);
  addRegexToken('E', _match1to2);
  addRegexToken('dd', _matchWord);
  addRegexToken('ddd', _matchWord);
  addRegexToken('dddd', _matchWord);

  addRegexToken('a', _defaultLocaleMeridiemParse);
  addRegexToken('A', _defaultLocaleMeridiemParse);
  addRegexToken('H', _match1to2);
  addRegexToken('h', _match1to2);
  addRegexToken('k', _match1to2);
  addRegexToken('HH', _match1to2, _match2);
  addRegexToken('hh', _match1to2, _match2);
  addRegexToken('kk', _match1to2, _match2);

  addRegexToken('hmm', _match3to4);
  addRegexToken('hmmss', _match5to6);
  addRegexToken('Hmm', _match3to4);
  addRegexToken('Hmmss', _match5to6);

  addRegexToken('Z', _matchShortOffset);
  addRegexToken('ZZ', _matchShortOffset);

  addRegexToken('G', _matchSigned);
  addRegexToken('g', _matchSigned);
  addRegexToken('GG', _match1to2, _match2);
  addRegexToken('gg', _match1to2, _match2);
  addRegexToken('GGGG', _match1to4, _match4);
  addRegexToken('gggg', _match1to4, _match4);
  addRegexToken('GGGGG', _match1to6, _match6);
  addRegexToken('ggggg', _match1to6, _match6);

  addRegexToken('Q', _match1);

  addRegexToken('D', _match1to2);
  addRegexToken('DD', _match1to2, _match2);
  r['Do'] = (bool isStrict) {
    return isStrict ? _dayOfMonthOrdinalParse : _dayOfMonthOrdinalParseLenient;
  };

  addRegexToken('DDD', _match1to3);
  addRegexToken('DDDD', _match3);

  addRegexToken('m', _match1to2);
  addRegexToken('mm', _match1to2, _match2);

  addRegexToken('s', _match1to2);
  addRegexToken('ss', _match1to2, _match2);

  addRegexToken('S', _match1to3, _match1);
  addRegexToken('SS', _match1to3, _match2);
  addRegexToken('SSS', _match1to3, _match3);
  for (var token = 'SSSS'; token.length <= 9; token += 'S') {
    addRegexToken(token, _matchUnsigned);
  }

  addRegexToken('x', _matchSigned);
  addRegexToken('X', _matchTimestamp);
  return r;
}

final Map<String, RegExp> _literalRegexCache = <String, RegExp>{};

RegExp _getParseRegexForToken(String token, _Config config) {
  final fn = _regexes[token];
  if (fn == null) {
    return _literalRegexCache[token] ??= RegExp(_unescapeFormat(token));
  }

  return fn(config._strict == true);
}

final RegExp _reUnescape = RegExp(r'\\(\[)|\\(\])|\[([^\]\[]*)\]|\\(.)');

// Code from http://stackoverflow.com/questions/3561493/is-there-a-regexp-escape-function-in-javascript
String _unescapeFormat(String s) {
  return _regexEscape(
      s.replaceFirst('\\', '').replaceAllMapped(_reUnescape, (m) {
    for (final g in <String?>[m[1], m[2], m[3]]) {
      if (g != null && g.isNotEmpty) return g;
    }
    return m[4] ?? 'undefined';
  }));
}

final RegExp _reRegexEscape = RegExp(r'[-\/\\^$*+?.()|[\]{}]');

String _regexEscape(String s) {
  return s.replaceAllMapped(_reRegexEscape, (m) => '\\${m[0]}');
}

typedef _ParseFn = void Function(
    String input, List<num?> array, _Config config, String token);

final Map<String, _ParseFn> _tokens = _initParseTokens();

Map<String, _ParseFn> _initParseTokens() {
  final t = <String, _ParseFn>{};
  void addParseToken(List<String> tokens, _ParseFn func) {
    for (final token in tokens) {
      t[token] = func;
    }
  }

  void addParseIndex(List<String> tokens, int index) {
    addParseToken(tokens, (input, array, config, token) {
      array[index] = _toInt(input);
    });
  }

  void addWeekParseToken(
      List<String> tokens,
      void Function(String input, Map<String, num?> week, _Config config,
              String token)
          callback) {
    addParseToken(tokens, (input, array, config, token) {
      config._w = config._w ?? <String, num?>{};
      callback(input, config._w!, config, token);
    });
  }

  // month
  addParseToken(<String>['M', 'MM'], (input, array, config, token) {
    array[_MONTH] = _toInt(input) - 1;
  });
  addParseToken(<String>['MMM', 'MMMM'], (input, array, config, token) {
    final month = _localeMonthsParse(input, token, config._strict);
    // if we didn't find a month name, mark the date as invalid.
    if (month != null) {
      array[_MONTH] = month;
    } else {
      _getParsingFlags(config).invalidMonth = input;
    }
  });

  // year
  addParseIndex(<String>['YYYYY', 'YYYYYY'], _YEAR);
  addParseToken(<String>['YYYY'], (input, array, config, token) {
    array[_YEAR] =
        input.length == 2 ? momentParseTwoDigitYear(input) : _toInt(input);
  });
  addParseToken(<String>['YY'], (input, array, config, token) {
    array[_YEAR] = momentParseTwoDigitYear(input);
  });
  addParseToken(<String>['Y'], (input, array, config, token) {
    array[_YEAR] = jsParseInt(input);
  });

  // week
  addWeekParseToken(<String>['w', 'ww', 'W', 'WW'],
      (input, week, config, token) {
    week[token.substring(0, 1)] = _toInt(input);
  });

  // day of week
  addWeekParseToken(<String>['dd', 'ddd', 'dddd'],
      (input, week, config, token) {
    final weekday = _localeWeekdaysParse(input, token, config._strict);
    // if we didn't get a weekday name, mark the date as invalid
    if (weekday != null) {
      week['d'] = weekday;
    } else {
      _getParsingFlags(config).invalidWeekday = input;
    }
  });
  addWeekParseToken(<String>['d', 'e', 'E'], (input, week, config, token) {
    week[token] = _toInt(input);
  });

  // hour
  addParseIndex(<String>['H', 'HH'], _HOUR);
  addParseToken(<String>['k', 'kk'], (input, array, config, token) {
    final kInput = _toInt(input);
    array[_HOUR] = kInput == 24 ? 0 : kInput;
  });
  addParseToken(<String>['a', 'A'], (input, array, config, token) {
    config._isPm = _localeIsPM(input);
    config._meridiem = input;
  });
  addParseToken(<String>['h', 'hh'], (input, array, config, token) {
    array[_HOUR] = _toInt(input);
    _getParsingFlags(config).bigHour = true;
  });
  addParseToken(<String>['hmm'], (input, array, config, token) {
    final pos = input.length - 2;
    array[_HOUR] = _toInt(_substr(input, 0, pos));
    array[_MINUTE] = _toInt(_substr(input, pos));
    _getParsingFlags(config).bigHour = true;
  });
  addParseToken(<String>['hmmss'], (input, array, config, token) {
    final pos1 = input.length - 4;
    final pos2 = input.length - 2;
    array[_HOUR] = _toInt(_substr(input, 0, pos1));
    array[_MINUTE] = _toInt(_substr(input, pos1, 2));
    array[_SECOND] = _toInt(_substr(input, pos2));
    _getParsingFlags(config).bigHour = true;
  });
  addParseToken(<String>['Hmm'], (input, array, config, token) {
    final pos = input.length - 2;
    array[_HOUR] = _toInt(_substr(input, 0, pos));
    array[_MINUTE] = _toInt(_substr(input, pos));
  });
  addParseToken(<String>['Hmmss'], (input, array, config, token) {
    final pos1 = input.length - 4;
    final pos2 = input.length - 2;
    array[_HOUR] = _toInt(_substr(input, 0, pos1));
    array[_MINUTE] = _toInt(_substr(input, pos1, 2));
    array[_SECOND] = _toInt(_substr(input, pos2));
  });

  // offset
  addParseToken(<String>['Z', 'ZZ'], (input, array, config, token) {
    config._useUTC = true;
    config._tzm = _offsetFromString(_matchShortOffset, input);
  });

  // week year
  addWeekParseToken(<String>['gggg', 'ggggg', 'GGGG', 'GGGGG'],
      (input, week, config, token) {
    week[token.substring(0, 2)] = _toInt(input);
  });
  addWeekParseToken(<String>['gg', 'GG'], (input, week, config, token) {
    week[token] = momentParseTwoDigitYear(input);
  });

  // quarter
  addParseToken(<String>['Q'], (input, array, config, token) {
    array[_MONTH] = (_toInt(input) - 1) * 3;
  });

  // day of month
  addParseIndex(<String>['D', 'DD'], _DATE);
  addParseToken(<String>['Do'], (input, array, config, token) {
    array[_DATE] = _toInt(_match1to2.firstMatch(input)![0]);
  });

  // day of year
  addParseToken(<String>['DDD', 'DDDD'], (input, array, config, token) {
    config._dayOfYear = _toInt(input);
  });

  // minute / second
  addParseIndex(<String>['m', 'mm'], _MINUTE);
  addParseIndex(<String>['s', 'ss'], _SECOND);

  // millisecond
  void parseMs(String input, List<num?> array, _Config config, String token) {
    array[_MILLISECOND] = _toInt(jsNumber('0.$input') * 1000);
  }

  for (var token = 'S'; token.length <= 9; token += 'S') {
    addParseToken(<String>[token], parseMs);
  }

  // timestamp
  addParseToken(<String>['X'], (input, array, config, token) {
    config._d = _timeClip(parseFloat(input) * 1000);
  });
  addParseToken(<String>['x'], (input, array, config, token) {
    config._d = _timeClip(_toInt(input));
  });
  return t;
}

/// JS `String#substr(start[, length])`.
String _substr(String s, int start, [int? length]) {
  var st =
      start < 0 ? math.max(0, s.length + start) : math.min(start, s.length);
  final end = length == null ? s.length : math.min(s.length, st + length);
  if (end <= st) return '';
  return s.substring(st, end);
}

void _addTimeToArrayFromToken(String token, String? input, _Config config) {
  final fn = _tokens[token];
  if (input != null && fn != null) {
    fn(input, config._a!, config, token);
  }
}

// timezone chunker
// '+10:00' > ['10',  '00']
// '-1530'  > ['-15', '30']
final RegExp _chunkOffset = RegExp(r'([\+\-]|\d\d)', caseSensitive: false);

num? _offsetFromString(RegExp matcher, String? string) {
  final matches = matcher.allMatches(string ?? '').map((m) => m[0]!).toList();

  if (matches.isEmpty) {
    return null;
  }

  final chunk = matches[matches.length - 1];
  var parts = _chunkOffset.allMatches(chunk).map<Object?>((m) => m[0]).toList();
  if (parts.isEmpty) parts = <Object?>['-', 0, 0];
  final minutes = jsNumber(jsNumber(parts[1]) * 60) +
      _toInt(parts.length > 2 ? parts[2] : null);

  return minutes == 0
      ? 0
      : parts[0] == '+'
          ? minutes
          : -minutes;
}

void _checkOverflow(_Config m) {
  final a = m._a;

  if (a != null && _getParsingFlags(m).overflow == -2) {
    bool lt(num? v, num b) => v != null && v < b;
    bool gt(num? v, num b) => v != null && v > b;
    int overflow = lt(a[_MONTH], 0) || gt(a[_MONTH], 11)
        ? _MONTH
        : lt(a[_DATE], 1) || gt(a[_DATE], _daysInMonth(a[_YEAR], a[_MONTH]))
            ? _DATE
            : lt(a[_HOUR], 0) ||
                    gt(a[_HOUR], 24) ||
                    (a[_HOUR] == 24 &&
                        (a[_MINUTE] != 0 ||
                            a[_SECOND] != 0 ||
                            a[_MILLISECOND] != 0))
                ? _HOUR
                : lt(a[_MINUTE], 0) || gt(a[_MINUTE], 59)
                    ? _MINUTE
                    : lt(a[_SECOND], 0) || gt(a[_SECOND], 59)
                        ? _SECOND
                        : lt(a[_MILLISECOND], 0) || gt(a[_MILLISECOND], 999)
                            ? _MILLISECOND
                            : -1;

    if (_getParsingFlags(m).overflowDayOfYear == true &&
        (overflow < _YEAR || overflow > _DATE)) {
      overflow = _DATE;
    }
    if (_getParsingFlags(m).overflowWeeks == true && overflow == -1) {
      overflow = _WEEK;
    }
    if (_getParsingFlags(m).overflowWeekday == true && overflow == -1) {
      overflow = _WEEKDAY;
    }

    _getParsingFlags(m).overflow = overflow;
  }
}

// iso 8601 regex
// 0000-00-00 0000-W00 or 0000-W00-0 + T + 00 or 00:00 or 00:00:00 or 00:00:00.000 + +00:00 or +0000 or +00)
final RegExp _extendedIsoRegex = RegExp(
    r'^\s*((?:[+-]\d{6}|\d{4})-(?:\d\d-\d\d|W\d\d-\d|W\d\d|\d\d\d|\d\d))(?:(T| )(\d\d(?::\d\d(?::\d\d(?:[.,]\d+)?)?)?)([\+\-]\d\d(?::?\d\d)?|\s*Z)?)?$');
final RegExp _basicIsoRegex = RegExp(
    r'^\s*((?:[+-]\d{6}|\d{4})(?:\d\d\d\d|W\d\d\d|W\d\d|\d\d\d|\d\d))(?:(T| )(\d\d(?:\d\d(?:\d\d(?:[.,]\d+)?)?)?)([\+\-]\d\d(?::?\d\d)?|\s*Z)?)?$');

final RegExp _tzRegex = RegExp(r'Z|[+-]\d\d(?::?\d\d)?');

final List<List<Object>> _isoDates = <List<Object>>[
  <Object>['YYYYYY-MM-DD', RegExp(r'[+-]\d{6}-\d\d-\d\d')],
  <Object>['YYYY-MM-DD', RegExp(r'\d{4}-\d\d-\d\d')],
  <Object>['GGGG-[W]WW-E', RegExp(r'\d{4}-W\d\d-\d')],
  <Object>['GGGG-[W]WW', RegExp(r'\d{4}-W\d\d'), false],
  <Object>['YYYY-DDD', RegExp(r'\d{4}-\d{3}')],
  <Object>['YYYY-MM', RegExp(r'\d{4}-\d\d'), false],
  <Object>['YYYYYYMMDD', RegExp(r'[+-]\d{10}')],
  <Object>['YYYYMMDD', RegExp(r'\d{8}')],
  // YYYYMM is NOT allowed by the standard
  <Object>['GGGG[W]WWE', RegExp(r'\d{4}W\d{3}')],
  <Object>['GGGG[W]WW', RegExp(r'\d{4}W\d{2}'), false],
  <Object>['YYYYDDD', RegExp(r'\d{7}')],
];

// iso time formats and regexes
final List<List<Object>> _isoTimes = <List<Object>>[
  <Object>['HH:mm:ss.SSSS', RegExp(r'\d\d:\d\d:\d\d\.\d+')],
  <Object>['HH:mm:ss,SSSS', RegExp(r'\d\d:\d\d:\d\d,\d+')],
  <Object>['HH:mm:ss', RegExp(r'\d\d:\d\d:\d\d')],
  <Object>['HH:mm', RegExp(r'\d\d:\d\d')],
  <Object>['HHmmss.SSSS', RegExp(r'\d\d\d\d\d\d\.\d+')],
  <Object>['HHmmss,SSSS', RegExp(r'\d\d\d\d\d\d,\d+')],
  <Object>['HHmmss', RegExp(r'\d\d\d\d\d\d')],
  <Object>['HHmm', RegExp(r'\d\d\d\d')],
  <Object>['HH', RegExp(r'\d\d')],
];

final RegExp _aspNetJsonRegex =
    RegExp(r'^\/?Date\((\-?\d+)', caseSensitive: false);

// date from iso format
void _configFromISO(_Config config) {
  final string = jsToString(config._i);
  final match =
      _extendedIsoRegex.firstMatch(string) ?? _basicIsoRegex.firstMatch(string);
  bool allowTime = false;
  String? dateFormat;
  String? timeFormat;
  String? tzFormat;

  if (match != null) {
    _getParsingFlags(config).iso = true;

    for (final isoDate in _isoDates) {
      if ((isoDate[1] as RegExp).hasMatch(match[1]!)) {
        dateFormat = isoDate[0] as String;
        allowTime = !(isoDate.length > 2 && isoDate[2] == false);
        break;
      }
    }
    if (dateFormat == null) {
      config._isValid = false;
      return;
    }
    if (jsTruthy(match[3])) {
      for (final isoTime in _isoTimes) {
        if ((isoTime[1] as RegExp).hasMatch(match[3]!)) {
          // match[2] should be 'T' or space
          timeFormat =
              (jsTruthy(match[2]) ? match[2]! : ' ') + (isoTime[0] as String);
          break;
        }
      }
      if (timeFormat == null) {
        config._isValid = false;
        return;
      }
    }
    if (!allowTime && timeFormat != null) {
      config._isValid = false;
      return;
    }
    if (jsTruthy(match[4])) {
      if (_tzRegex.hasMatch(match[4]!)) {
        tzFormat = 'Z';
      } else {
        config._isValid = false;
        return;
      }
    }
    config._f = dateFormat + (timeFormat ?? '') + (tzFormat ?? '');
    _configFromStringAndFormat(config);
  } else {
    config._isValid = false;
  }
}

// RFC 2822 regex: For details see https://tools.ietf.org/html/rfc2822#section-3.3
final RegExp _basicRfcRegex = RegExp(
    r'^((?:Mon|Tue|Wed|Thu|Fri|Sat|Sun),?\s)?(\d?\d\s(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s(?:\d\d)?\d\d\s)(\d\d:\d\d)(\:\d\d)?(\s(?:UT|GMT|[ECMP][SD]T|[A-IK-Za-ik-z]|[+-]\d{4}))$');

final RegExp _reRfcComments = RegExp(r'\([^\)]*\)|[\n\t]');
final RegExp _reRfcMultiSpace = RegExp(r'(\s\s+)');
final RegExp _reRfcTrim = RegExp(r'^\s|\s$');

// date and time from ref 2822 format
void _configFromRFC2822(_Config config) {
  const timezones = <String, String>{
    ' GMT': ' +0000',
    ' EDT': ' -0400',
    ' EST': ' -0500',
    ' CDT': ' -0500',
    ' CST': ' -0600',
    ' MDT': ' -0600',
    ' MST': ' -0700',
    ' PDT': ' -0700',
    ' PST': ' -0800',
  };
  const military = 'YXWVUTSRQPONZABCDEFGHIKLM';
  String? timezone;
  int? timezoneIndex;

  final string = jsToString(config._i)
      .replaceAll(_reRfcComments, ' ') // Remove comments and folding whitespace
      .replaceAll(
          _reRfcMultiSpace, ' ') // Replace multiple-spaces with a single space
      .replaceAll(_reRfcTrim, ''); // Remove leading and trailing spaces
  final match = _basicRfcRegex.firstMatch(string);

  if (match != null) {
    final groups = <String?>[
      for (var i = 0; i <= match.groupCount; i++) match[i],
    ];
    final dayFormat =
        groups[1] != null ? 'ddd${(groups[1]!.length == 5) ? ', ' : ' '}' : '';
    final dateFormat = 'D MMM ${(groups[2]!.length > 10) ? 'YYYY ' : 'YY '}';
    final timeFormat = 'HH:mm${groups[4] != null ? ':ss' : ''}';

    // TODO: Replace the vanilla JS Date object with an indepentent day-of-week check.
    if (groups[1] != null) {
      // day of week given
      final momentDate = _timeClip(date_parse.jsDateParse(groups[2]!));
      final dayIndex = _dateGetter(momentDate, false, 'Day');
      final momentDay = _listAt(
          const <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
          dayIndex);

      if (groups[1]!.substring(0, 3) != momentDay) {
        _getParsingFlags(config).weekdayMismatch = true;
        config._isValid = false;
        return;
      }
    }

    switch (groups[5]!.length) {
      case 2: // military
        // PORT NOTE: `timezoneIndex` is still undefined here in moment
        // 2.18.1, so this branch is never taken (kept as in the original).
        if (timezoneIndex == 0) {
          timezone = ' +0000';
        } else {
          timezoneIndex = military.indexOf(groups[5]![1].toUpperCase()) - 12;
          final digits = '$timezoneIndex'.replaceFirst(RegExp(r'^-?'), '0');
          timezone = ((timezoneIndex < 0) ? ' -' : ' +') +
              digits.substring(digits.length - 2) +
              '00';
        }
      case 4: // Zone
        timezone = timezones[groups[5]];
      default: // UT or +/-9999
        timezone = timezones[' GMT'];
    }
    groups[5] = timezone;
    config._i = groups.sublist(1).map((g) => g ?? '').join('');
    const tzFormat = ' ZZ';
    config._f = dayFormat + dateFormat + timeFormat + tzFormat;
    _configFromStringAndFormat(config);
    _getParsingFlags(config).rfc2822 = true;
  } else {
    config._isValid = false;
  }
}

// date from iso format or fallback
void _configFromString(_Config config) {
  final matched = _aspNetJsonRegex.firstMatch(jsToString(config._i));

  if (matched != null) {
    config._d = _timeClip(jsNumber(matched[1]));
    return;
  }

  _configFromISO(config);
  if (config._isValid == false) {
    config._isValid = null;
  } else {
    return;
  }

  _configFromRFC2822(config);
  if (config._isValid == false) {
    config._isValid = null;
  } else {
    return;
  }

  // Final attempt, use Input Fallback
  _createFromInputFallback(config);
}

bool _fallbackFirstTime = true;

const String _fallbackDeprecationMessage =
    'value provided is not in a recognized RFC2822 or ISO format. moment construction falls back to js Date(), '
    'which is not reliable across all browsers and versions. Non RFC2822/ISO date formats are '
    'discouraged and will be removed in an upcoming major release. Please refer to '
    'http://momentjs.com/guides/#/warnings/js-date/ for more info.';

/// `hooks.createFromInputFallback` (deprecated).
///
/// PORT NOTE: the warning lists the config like moment does, but the stack
/// is Dart's `StackTrace.current`.
void _createFromInputFallback(_Config config) {
  if (momentDeprecationHandler != null) {
    momentDeprecationHandler!(null, _fallbackDeprecationMessage);
  }
  if (_fallbackFirstTime) {
    String u(Object? v) => v == null ? 'undefined' : jsToString(v);
    final arg = '\n[0] _isAMomentObject: ${u(config._isAMomentObject)}, '
        '_isUTC: ${u(config._isUTC)}, _useUTC: ${u(config._useUTC)}, '
        '_l: ${u(config._l)}, _i: ${u(config._i)}, _f: ${u(config._f)}, '
        '_strict: ${u(config._strict)}, _locale: [object Object]';
    _warn('$_fallbackDeprecationMessage\nArguments: $arg\n'
        '${StackTrace.current}');
    _fallbackFirstTime = false;
  }
  config._d = _timeClip(date_parse.jsDateParse(
      jsToString(config._i) + (config._useUTC == true ? ' UTC' : '')));
}

// Pick the first defined of two or three arguments.
T? _defaults<T>(T? a, T? b, [T? c]) {
  if (a != null) {
    return a;
  }
  if (b != null) {
    return b;
  }
  return c;
}

List<num> _currentDateArray(_Config config) {
  // hooks is actually the exported moment object
  final nowValue = _timeClip(momentNow());
  final utc = config._useUTC == true;
  return <num>[
    _dateGetter(nowValue, utc, 'FullYear'),
    _dateGetter(nowValue, utc, 'Month'),
    _dateGetter(nowValue, utc, 'Date'),
  ];
}

// convert an array to a date.
// the array should mirror the parameters below
// note: all values past the year are optional and will default to the lowest possible value.
// [year, month, day , hour, minute, second, millisecond]
void _configFromArray(_Config config) {
  final input = List<num?>.filled(7, null);

  if (config._d != null) {
    return;
  }

  final a = config._a!;
  final currentDate = _currentDateArray(config);

  //compute day of the year from weeks and weekdays
  if (config._w != null && a[_DATE] == null && a[_MONTH] == null) {
    _dayOfYearFromWeekInfo(config);
  }

  //if the day of the year is set, figure out what it is
  if (config._dayOfYear != null) {
    final yearToUse = _defaults<num>(a[_YEAR], currentDate[_YEAR])!;

    if (config._dayOfYear! > _daysInYear(yearToUse) || config._dayOfYear == 0) {
      _getParsingFlags(config).overflowDayOfYear = true;
    }

    final date = _createUTCDate(yearToUse, 0, config._dayOfYear!);
    a[_MONTH] = _dateGetter(date, true, 'Month');
    a[_DATE] = _dateGetter(date, true, 'Date');
  }

  // Default to current date.
  // * if no year, month, day of month are given, default to today
  // * if day of month is given, default month and year
  // * if month is given, default only year
  // * if year is given, don't default anything
  var i = 0;
  for (; i < 3 && a[i] == null; ++i) {
    a[i] = input[i] = currentDate[i];
  }

  // Zero out whatever was not defaulted, including time
  for (; i < 7; i++) {
    a[i] = input[i] = (a[i] == null) ? (i == 2 ? 1 : 0) : a[i];
  }

  // Check for 24:00:00.000
  if (a[_HOUR] == 24 &&
      a[_MINUTE] == 0 &&
      a[_SECOND] == 0 &&
      a[_MILLISECOND] == 0) {
    config._nextDay = true;
    a[_HOUR] = 0;
  }

  config._d = _makeDate(config._useUTC == true, input[0]!, input[1]!, input[2]!,
      input[3]!, input[4]!, input[5]!, input[6]!);
  // Apply timezone offset from input. The actual utcOffset can be changed
  // with parseZone.
  if (config._tzm != null) {
    // setUTCMinutes(getUTCMinutes() - tzm)
    config._d = _timeClip(config._d! - config._tzm! * 60000);
  }

  if (config._nextDay == true) {
    a[_HOUR] = 24;
  }
}

void _dayOfYearFromWeekInfo(_Config config) {
  num? weekYear;
  num? week;
  num? weekday;
  int dow;
  int doy;
  bool? weekdayOverflow;

  final w = config._w!;
  if (w['GG'] != null || w['W'] != null || w['E'] != null) {
    dow = 1;
    doy = 4;

    // TODO: We need to take the current isoWeekYear, but that depends on
    // how we interpret now (local, utc, fixed offset). So create
    // a now version of current config (take local/utc/offset flags, and
    // create now).
    weekYear = _defaults<num>(
        w['GG'], config._a![_YEAR], _weekOfYear(_createLocal(), 1, 4).year);
    week = _defaults<num>(w['W'], 1);
    weekday = _defaults<num>(w['E'], 1);
    if (weekday! < 1 || weekday > 7) {
      weekdayOverflow = true;
    }
  } else {
    dow = _weekDow;
    doy = _weekDoy;

    final curWeek = _weekOfYear(_createLocal(), dow, doy);

    weekYear = _defaults<num>(w['gg'], config._a![_YEAR], curWeek.year);

    // Default to current week.
    week = _defaults<num>(w['w'], curWeek.week);

    if (w['d'] != null) {
      // weekday -- low day numbers are considered next week
      weekday = w['d'];
      if (weekday! < 0 || weekday > 6) {
        weekdayOverflow = true;
      }
    } else if (w['e'] != null) {
      // local weekday -- counting starts from begining of week
      weekday = w['e']! + dow;
      if (w['e']! < 0 || w['e']! > 6) {
        weekdayOverflow = true;
      }
    } else {
      // default to begining of week
      weekday = dow;
    }
  }
  if (week! < 1 || week > _weeksInYear(weekYear!, dow, doy)) {
    _getParsingFlags(config).overflowWeeks = true;
  } else if (weekdayOverflow != null) {
    _getParsingFlags(config).overflowWeekday = true;
  } else {
    final temp = _dayOfYearFromWeeks(weekYear, week, weekday, dow, doy);
    config._a![_YEAR] = temp.year;
    config._dayOfYear = temp.dayOfYear;
  }
}

// date from string and format string
void _configFromStringAndFormat(_Config config) {
  // TODO: Move this to another part of the creation flow to prevent circular deps
  if (identical(config._f, momentISO8601)) {
    _configFromISO(config);
    return;
  }
  if (identical(config._f, momentRFC2822)) {
    _configFromRFC2822(config);
    return;
  }
  final a = config._a = List<num?>.filled(7, null);
  _getParsingFlags(config).empty = true;

  // This array is used to make a Date, either with `new Date` or `Date.UTC`
  var string = jsToString(config._i);
  final stringLength = string.length;
  var totalParsedInputLength = 0;

  final tokens = _formattingTokens
      .allMatches(_expandFormat(jsToString(config._f)))
      .map((m) => m[0]!)
      .toList();

  for (final token in tokens) {
    final parsedInput =
        _getParseRegexForToken(token, config).firstMatch(string)?[0];
    if (parsedInput != null && parsedInput.isNotEmpty) {
      final index = string.indexOf(parsedInput);
      final skipped = string.substring(0, index);
      if (skipped.isNotEmpty) {
        _getParsingFlags(config).unusedInput.add(skipped);
      }
      string = string.substring(index + parsedInput.length);
      totalParsedInputLength += parsedInput.length;
    }
    // don't parse if it's not a known token
    if (_formatTokenFunctions.containsKey(token)) {
      if (parsedInput != null && parsedInput.isNotEmpty) {
        _getParsingFlags(config).empty = false;
      } else {
        _getParsingFlags(config).unusedTokens.add(token);
      }
      _addTimeToArrayFromToken(token, parsedInput, config);
    } else if (config._strict == true &&
        (parsedInput == null || parsedInput.isEmpty)) {
      _getParsingFlags(config).unusedTokens.add(token);
    }
  }

  // add remaining unparsed input length to the string
  _getParsingFlags(config).charsLeftOver =
      stringLength - totalParsedInputLength;
  if (string.isNotEmpty) {
    _getParsingFlags(config).unusedInput.add(string);
  }

  // clear _12h flag if hour is <= 12
  final hour = a[_HOUR];
  if (hour != null &&
      hour <= 12 &&
      _getParsingFlags(config).bigHour == true &&
      hour > 0) {
    _getParsingFlags(config).bigHour = null;
  }

  _getParsingFlags(config).parsedDateParts = List<num?>.of(a);
  _getParsingFlags(config).meridiem = config._meridiem;
  // handle meridiem
  a[_HOUR] = _meridiemFixWrap(a[_HOUR], config._meridiem);

  _configFromArray(config);
  _checkOverflow(config);
}

num? _meridiemFixWrap(num? hour, String? meridiem) {
  if (meridiem == null) {
    // nothing to do
    return hour;
  }
  // PORT NOTE: `en` has no `meridiemHour`; the `isPM` fallback is used.
  final isPm = _localeIsPM(meridiem);
  if (isPm && hour != null && hour < 12) {
    hour += 12;
  }
  if (!isPm && hour == 12) {
    hour = 0;
  }
  return hour;
}

// date from string and array of format strings
void _configFromStringAndArray(_Config config) {
  _Config? tempConfig;
  _Config? bestMoment;
  num? scoreToBeat;
  num currentScore;

  final formats = config._f as List;
  if (formats.isEmpty) {
    _getParsingFlags(config).invalidFormat = true;
    config._d = double.nan;
    return;
  }

  for (var i = 0; i < formats.length; i++) {
    currentScore = 0;
    tempConfig = _copyConfig(_Config(), config);
    if (config._useUTC != null) {
      tempConfig._useUTC = config._useUTC;
    }
    tempConfig._f = formats[i];
    _configFromStringAndFormat(tempConfig);

    if (!_isValidConfig(tempConfig)) {
      continue;
    }

    // if there is any input that was not parsed add a penalty for that format
    currentScore += _getParsingFlags(tempConfig).charsLeftOver;

    //or tokens
    currentScore += _getParsingFlags(tempConfig).unusedTokens.length * 10;

    _getParsingFlags(tempConfig).score = currentScore;

    if (scoreToBeat == null || currentScore < scoreToBeat) {
      scoreToBeat = currentScore;
      bestMoment = tempConfig;
    }
  }

  _extendConfig(config, bestMoment ?? tempConfig!);
}

void _configFromObject(_Config config) {
  if (config._d != null) {
    return;
  }

  final i = _normalizeObjectUnits(config._i as Map);
  num? parse(Object? obj) =>
      jsTruthy(obj) ? jsParseInt(obj) : (obj == null ? null : 0);
  final day = jsTruthy(i['day']) ? i['day'] : i['date'];
  config._a = <num?>[
    parse(i['year']),
    parse(i['month']),
    parse(day),
    parse(i['hour']),
    parse(i['minute']),
    parse(i['second']),
    parse(i['millisecond']),
  ];

  _configFromArray(config);
}

Moment _createFromConfig(_Config config) {
  final prepared = _prepareConfig(config);
  _checkOverflow(prepared);
  final res = Moment._(prepared);
  if (res._nextDay == true) {
    // Adding is smart enough around DST
    res.add(1, 'd');
    res._nextDay = null;
  }

  return res;
}

_Config _prepareConfig(_Config config) {
  var input = config._i;
  final format = config._f;

  // PORT NOTE: `input === null` (JS null) cannot be told apart from
  // `undefined` in Dart; `null` is treated as `undefined` (now).
  if (format == null && input == '') {
    return _createInvalid(<String, dynamic>{'nullInput': true});
  }

  if (input is String) {
    config._i = input = input; // locale.preparse (identity for `en`)
  }

  if (input is Moment) {
    _checkOverflow(input);
    return Moment._(input);
  } else if (input is DateTime) {
    config._d = input.millisecondsSinceEpoch.toDouble();
  } else if (format is List) {
    _configFromStringAndArray(config);
  } else if (jsTruthy(format)) {
    _configFromStringAndFormat(config);
  } else {
    _configFromInput(config);
  }

  if (!_isValidConfig(config)) {
    config._d = null;
  }

  return config;
}

void _configFromInput(_Config config) {
  final input = config._i;
  if (input == null) {
    config._d = _timeClip(momentNow());
  } else if (input is DateTime) {
    config._d = input.millisecondsSinceEpoch.toDouble();
  } else if (input is String) {
    _configFromString(config);
  } else if (input is List) {
    final a = <num?>[for (final obj in input) jsParseInt(obj)];
    while (a.length < 7) {
      a.add(null);
    }
    config._a = a;
    _configFromArray(config);
  } else if (input is Map) {
    _configFromObject(config);
  } else if (input is num) {
    // from milliseconds
    config._d = _timeClip(input);
  } else {
    _createFromInputFallback(config);
  }
}

Moment _createLocalOrUTC(
    Object? input, Object? format, Object? locale, Object? strict, bool isUTC) {
  final c = _Config();

  if (locale == true || locale == false) {
    strict = locale;
    locale = null;
  }

  if ((input is Map && input.isEmpty) || (input is List && input.isEmpty)) {
    input = null;
  }
  // object construction must be done this way.
  // https://github.com/moment/moment/issues/1423
  c._isAMomentObject = true;
  c._useUTC = c._isUTC = isUTC;
  c._l = locale;
  c._i = input;
  c._f = format;
  c._strict = strict == null ? null : jsTruthy(strict);

  return _createFromConfig(c);
}

Moment _createLocal(
    [Object? input, Object? format, Object? locale, Object? strict]) {
  return _createLocalOrUTC(input, format, locale, strict, false);
}

Moment _createUTC(
    [Object? input, Object? format, Object? locale, Object? strict]) {
  return _createLocalOrUTC(input, format, locale, strict, true).utc();
}

// ---------------------------------------------------------------------------
// Public factories (`moment(...)`, `moment.utc(...)`, ...)
// ---------------------------------------------------------------------------

/// `moment([input, format, locale, strict])`.
///
/// [input]: `null` (now), `num` (ms since epoch), `DateTime`, [Moment]
/// (clone), `String` (ISO 8601 / RFC 2822 / `Date` fallback, or parsed with
/// [format]), `List` (`[year, month, date, ...]`) or `Map` (`{year: ...}`).
/// [format]: a moment format `String`, a `List` of formats,
/// [momentISO8601] or [momentRFC2822]; falsy values (`null`, `false`, `''`)
/// mean "no format". [locale] may be the `strict` flag (`bool`), as in moment.
Moment moment([Object? input, Object? format, Object? locale, Object? strict]) {
  return _createLocal(input, format, locale, strict);
}

/// `moment.utc([input, format, locale, strict])`.
Moment momentUtc(
    [Object? input, Object? format, Object? locale, Object? strict]) {
  return _createUTC(input, format, locale, strict);
}

/// `moment.unix(seconds)`.
Moment momentUnix(Object? input) {
  return _createLocal(jsNumber(input) * 1000);
}

/// `moment.parseZone([input, format, locale, strict])`.
Moment momentParseZone(
    [Object? input, Object? format, Object? locale, Object? strict]) {
  return _createLocal(input, format, locale, strict).parseZone();
}

/// `moment.invalid([flags])`.
Moment momentInvalid([Map<String, dynamic>? flags]) => _createInvalid(flags);

/// `moment.locale()` (PORT NOTE: only `en` exists).
String momentLocale([Object? key]) => 'en';

// ---------------------------------------------------------------------------
// Duration (internal subset)
// ---------------------------------------------------------------------------

/// PORT NOTE: internal subset of moment's `Duration` (only the fields used by
/// `addSubtract`). ASP.NET/ISO duration strings and `{from, to}` objects are
/// not supported (they cannot reach `add`, which converts strings to numbers).
class _Duration {
  final num milliseconds;
  final num days;
  final num months;

  _Duration(Map<String, Object?> duration)
      : milliseconds = _durationFields(duration)[0],
        days = _durationFields(duration)[1],
        months = _durationFields(duration)[2];
}

List<num> _durationFields(Map<String, Object?> duration) {
  final normalizedInput = _normalizeObjectUnits(duration);
  num v(String key) {
    final value = normalizedInput[key];
    return jsTruthy(value) ? jsNumber(value) : 0;
  }

  final years = v('year');
  final quarters = v('quarter');
  final months = v('month');
  final weeks = v('week');
  final days = v('day');
  final hours = v('hour');
  final minutes = v('minute');
  final seconds = v('second');
  final milliseconds = v('millisecond');

  return <num>[
    // representation for dateAddRemove
    milliseconds +
        seconds * 1e3 + // 1000
        minutes * 6e4 + // 1000 * 60
        hours *
            1000 *
            60 *
            60, //using 1000 * 60 * 60 instead of 36e5 to avoid floating point rounding errors https://github.com/moment/moment/issues/2978
    // Because of dateAddRemove treats 24 hours as different from a
    // day when working around DST, we need to store them separately
    days + weeks * 7,
    // It is impossible translate months into days without knowing
    // which months you are are talking about, so we have to store
    // it separately.
    months + quarters * 3 + years * 12,
  ];
}

_Duration _createDuration(Object? input, [Object? key]) {
  Map<String, Object?> duration;

  if (input is _Duration) {
    duration = <String, Object?>{
      'ms': input.milliseconds,
      'd': input.days,
      'M': input.months,
    };
  } else if (input is num) {
    duration = <String, Object?>{};
    if (jsTruthy(key)) {
      duration[jsToString(key)] = input;
    } else {
      duration['milliseconds'] = input;
    }
  } else if (input == null) {
    // checks for null or undefined
    duration = <String, Object?>{};
  } else if (input is Map) {
    duration = <String, Object?>{
      for (final e in input.entries) jsToString(e.key): e.value,
    };
  } else {
    duration = <String, Object?>{};
  }

  return _Duration(duration);
}

void _addSubtract(Moment mom, _Duration duration, int isAdding,
    [bool? updateOffset]) {
  final milliseconds = duration.milliseconds;
  final days = _absRound(duration.days);
  final months = _absRound(duration.months);

  if (!mom.isValid()) {
    // No op
    return;
  }

  if (jsTruthy(milliseconds)) {
    mom._d = _timeClip(mom._time + milliseconds * isAdding);
  }
  if (jsTruthy(days)) {
    _set(mom, 'Date', _get(mom, 'Date') + days * isAdding);
  }
  if (jsTruthy(months)) {
    _setMonth(mom, _get(mom, 'Month') + months * isAdding);
  }
  // hooks.updateOffset(mom, days || months) is a no-op.
}

// ---------------------------------------------------------------------------
// get / set
// ---------------------------------------------------------------------------

num _get(Moment mom, String unit) {
  return mom.isValid()
      ? _jsInt(_dateGetter(mom._time, mom._isUTC == true, unit))
      : double.nan;
}

void _set(Moment mom, String unit, Object? value) {
  if (mom.isValid()) {
    mom._d = _dateSetter(mom._time, mom._isUTC == true, unit, jsNumber(value));
  }
}

final RegExp _reDigits = RegExp(r'^\d+$');

Moment _setMonth(Moment mom, Object? value) {
  if (!mom.isValid()) {
    // No op
    return mom;
  }

  num v;
  if (value is String) {
    if (_reDigits.hasMatch(value)) {
      v = _toInt(value);
    } else {
      final parsed = _localeMonthsParse(value, null, null);
      // TODO: Another silent failure?
      if (parsed == null) {
        return mom;
      }
      v = parsed;
    }
  } else {
    v = jsNumber(value);
  }

  final dayOfMonth =
      math.min(_get(mom, 'Date'), _daysInMonth(_get(mom, 'FullYear'), v));
  mom._d = _dateSetter(mom._time, mom._isUTC == true, 'Month', v, dayOfMonth);
  return mom;
}

Object? _parseWeekday(Object? input) {
  if (input is! String) {
    return input;
  }

  if (!jsIsNaN(input)) {
    return jsParseInt(input);
  }

  final parsed = _localeWeekdaysParse(input, null, null);
  if (parsed != null) {
    return parsed;
  }

  return null;
}

Object? _parseIsoWeekday(Object? input) {
  if (input is String) {
    final parsed = _localeWeekdaysParse(input, null, null);
    return _numOr(parsed == null ? double.nan : jsMod(parsed, 7), 7);
  }
  return jsIsNaN(input) ? null : input;
}

// Return a moment from input, that is local/utc/zone equivalent to model.
Moment _cloneWithOffset(Object? input, Moment model) {
  if (model._isUTC == true) {
    final res = model.clone();
    final diff = (isMoment(input)
            ? (input as Moment).valueOf()
            : input is DateTime
                ? input.millisecondsSinceEpoch.toDouble()
                : _createLocal(input).valueOf()) -
        res.valueOf();
    // Use low-level api, because this fn is low-level api.
    res._d = _timeClip(res._time + diff);
    return res;
  } else {
    return _createLocal(input).local();
  }
}

double _getDateOffset(Moment m) {
  // On Firefox.24 Date#getTimezoneOffset returns a floating point.
  // https://github.com/moment/moment/pull/1871
  return -jsRound(_getTimezoneOffset(m._time) / 15) * 15;
}

double _monthDiff(Moment a, Moment b) {
  // difference in months
  final wholeMonthDiff =
      ((b._getNum('FullYear') - a._getNum('FullYear')) * 12) +
          (b._getNum('Month') - a._getNum('Month'));
  // b is in (anchor - 1 month, anchor + 1 month)
  final anchor = a.clone().add(wholeMonthDiff, 'months');
  Moment anchor2;
  double adjust;

  if (b.valueOf() - anchor.valueOf() < 0) {
    anchor2 = a.clone().add(wholeMonthDiff - 1, 'months');
    // linear across the month
    adjust = (b.valueOf() - anchor.valueOf()) /
        (anchor.valueOf() - anchor2.valueOf());
  } else {
    anchor2 = a.clone().add(wholeMonthDiff + 1, 'months');
    // linear across the month
    adjust = (b.valueOf() - anchor.valueOf()) /
        (anchor2.valueOf() - anchor.valueOf());
  }

  //check for negative zero, return zero if negative zero
  final result = -(wholeMonthDiff + adjust);
  return (result == 0 || result.isNaN) ? 0.0 : result.toDouble();
}

// ---------------------------------------------------------------------------
// Moment
// ---------------------------------------------------------------------------

/// Moment prototype object (`moment.fn`).
class Moment extends _Config {
  // Moment prototype object
  Moment._(_Config config) {
    _copyConfig(this, config);
    _d = config._d ?? double.nan;
    if (!isValid()) {
      _d = double.nan;
    }
  }

  double get _time => _d ?? double.nan;

  num _getNum(String unit) => _get(this, unit);

  num _dayNum() => isValid()
      ? _jsInt(_dateGetter(_time, _isUTC == true, 'Day'))
      : double.nan;

  num _dayOfYearNum() {
    final dayOfYear = jsRound((clone().startOf('day').valueOf() -
                clone().startOf('year').valueOf()) /
            864e5) +
        1;
    return _jsInt(dayOfYear);
  }

  dynamic _makeGetSet(String unit, Object? value) {
    if (value != null) {
      _set(this, unit, value);
      return this;
    } else {
      return _get(this, unit);
    }
  }

  // -- creation / validity ---------------------------------------------------

  /// `moment#clone()`.
  Moment clone() {
    return Moment._(this);
  }

  /// `moment#isValid()`.
  bool isValid() {
    return _isValidConfig(this);
  }

  /// `moment#parsingFlags()`.
  Map<String, dynamic> parsingFlags() {
    return _getParsingFlags(this).toMap();
  }

  /// `moment#invalidAt()`.
  int invalidAt() {
    return _getParsingFlags(this).overflow;
  }

  /// `moment#creationData()`.
  Map<String, dynamic> creationData() {
    return <String, dynamic>{
      'input': _i,
      'format': _f,
      'locale': 'en',
      'isUTC': _isUTC,
      'strict': _strict,
    };
  }

  /// `moment#locale([key])` (PORT NOTE: only `en`; setting is a no-op).
  dynamic locale([Object? key]) {
    if (key == null) {
      return 'en';
    } else {
      return this;
    }
  }

  // -- get / set ---------------------------------------------------------------

  /// `moment#get(units)`.
  dynamic get(String units) {
    final fn = _unitFunction(_normalizeUnits(units));
    if (fn != null) {
      return fn(null);
    }
    return this;
  }

  /// `moment#set(units, value)` / `moment#set({unit: value, ...})`.
  dynamic set(Object units, [Object? value]) {
    if (units is Map) {
      final normalized = _normalizeObjectUnits(units);
      final prioritized = _getPrioritizedUnits(normalized);
      for (final unit in prioritized) {
        _unitFunction(unit)!(normalized[unit]);
      }
    } else {
      final fn = _unitFunction(_normalizeUnits(units));
      if (fn != null) {
        return fn(value);
      }
    }
    return this;
  }

  dynamic Function(Object? value)? _unitFunction(String? unit) {
    switch (unit) {
      case 'year':
        return year;
      case 'month':
        return month;
      case 'week':
        return week;
      case 'isoWeek':
        return isoWeek;
      case 'day':
        return day;
      case 'weekday':
        return weekday;
      case 'isoWeekday':
        return isoWeekday;
      case 'hour':
        return hour;
      case 'weekYear':
        return weekYear;
      case 'isoWeekYear':
        return isoWeekYear;
      case 'quarter':
        return quarter;
      case 'date':
        return date;
      case 'dayOfYear':
        return dayOfYear;
      case 'minute':
        return minute;
      case 'second':
        return second;
      case 'millisecond':
        return millisecond;
    }
    return null;
  }

  /// `moment#year([y])`.
  dynamic year([Object? input]) => _makeGetSet('FullYear', input);

  /// `moment#isLeapYear()`.
  bool isLeapYear() {
    return _isLeapYear(_getNum('FullYear'));
  }

  /// `moment#weekYear([y])`.
  dynamic weekYear([Object? input]) {
    return _getSetWeekYearHelper(
        input, week() as num, weekday() as num, _weekDow, _weekDoy);
  }

  /// `moment#isoWeekYear([y])`.
  dynamic isoWeekYear([Object? input]) {
    return _getSetWeekYearHelper(
        input, isoWeek() as num, isoWeekday() as num, 1, 4);
  }

  /// `moment#isoWeeksInYear()`.
  num isoWeeksInYear() {
    return _weeksInYear(_getNum('FullYear'), 1, 4);
  }

  /// `moment#weeksInYear()`.
  num weeksInYear() {
    return _weeksInYear(_getNum('FullYear'), _weekDow, _weekDoy);
  }

  dynamic _getSetWeekYearHelper(
      Object? input, num week, num weekday, int dow, int doy) {
    if (input == null) {
      return _jsInt(_weekOfYear(this, dow, doy).year);
    } else {
      final inputNum = jsNumber(input);
      final weeksTarget = _weeksInYear(inputNum, dow, doy);
      if (week > weeksTarget) {
        week = weeksTarget;
      }
      return _setWeekAll(inputNum, week, weekday, dow, doy);
    }
  }

  Moment _setWeekAll(num weekYear, num week, num weekday, int dow, int doy) {
    final dayOfYearData =
        _dayOfYearFromWeeks(weekYear, week, weekday, dow, doy);
    final date = _createUTCDate(dayOfYearData.year, 0, dayOfYearData.dayOfYear);

    year(_dateGetter(date, true, 'FullYear'));
    month(_dateGetter(date, true, 'Month'));
    this.date(_dateGetter(date, true, 'Date'));
    return this;
  }

  /// `moment#quarter([q])`.
  dynamic quarter([Object? input]) {
    return input == null
        ? _jsInt((((_getNum('Month')) + 1) / 3).ceilToDouble())
        : month((jsNumber(input) - 1) * 3 + jsMod(_getNum('Month'), 3));
  }

  /// `moment#quarters([q])`.
  dynamic quarters([Object? input]) => quarter(input);

  /// `moment#month([m])` (number or month name).
  dynamic month([Object? input]) {
    if (input != null) {
      _setMonth(this, input);
      return this;
    } else {
      return _get(this, 'Month');
    }
  }

  /// `moment#daysInMonth()`.
  num daysInMonth() {
    return _jsInt(_daysInMonth(_getNum('FullYear'), _getNum('Month')));
  }

  /// `moment#week([w])` (locale week, `en`: dow 0, doy 6).
  dynamic week([Object? input]) {
    final week = _jsInt(_weekOfYear(this, _weekDow, _weekDoy).week);
    return input == null ? week : add((jsNumber(input) - week) * 7, 'd');
  }

  /// `moment#weeks([w])`.
  dynamic weeks([Object? input]) => week(input);

  /// `moment#isoWeek([w])`.
  dynamic isoWeek([Object? input]) {
    final week = _jsInt(_weekOfYear(this, 1, 4).week);
    return input == null ? week : add((jsNumber(input) - week) * 7, 'd');
  }

  /// `moment#isoWeeks([w])`.
  dynamic isoWeeks([Object? input]) => isoWeek(input);

  /// `moment#date([d])` (day of month).
  dynamic date([Object? input]) => _makeGetSet('Date', input);

  /// `moment#dates([d])` (deprecated alias).
  dynamic dates([Object? input]) => date(input);

  /// `moment#day([d])` (day of week, 0 = Sunday).
  dynamic day([Object? input]) {
    if (!isValid()) {
      return input != null ? this : double.nan;
    }
    final day = _dayNum();
    if (input != null) {
      final parsed = _parseWeekday(input);
      return add(jsNumber(parsed) - day, 'd');
    } else {
      return day;
    }
  }

  /// `moment#days([d])`.
  dynamic days([Object? input]) => day(input);

  /// `moment#weekday([d])` (locale aware day of week).
  dynamic weekday([Object? input]) {
    if (!isValid()) {
      return input != null ? this : double.nan;
    }
    final weekday = _jsInt(jsMod(_dayNum() + 7 - _weekDow, 7));
    return input == null ? weekday : add(jsNumber(input) - weekday, 'd');
  }

  /// `moment#isoWeekday([d])` (1 = Monday ... 7 = Sunday).
  dynamic isoWeekday([Object? input]) {
    if (!isValid()) {
      return input != null ? this : double.nan;
    }

    // behaves the same as moment#day except
    // as a getter, returns 7 instead of 0 (1-7 range instead of 0-6)
    // as a setter, sunday should belong to the previous week.

    if (input != null) {
      final weekday = _parseIsoWeekday(input);
      return day(jsTruthy(jsMod(_dayNum(), 7))
          ? weekday
          : (weekday == null ? -7 : jsNumber(weekday) - 7));
    } else {
      return _numOr(_dayNum(), 7);
    }
  }

  /// `moment#dayOfYear([d])`.
  dynamic dayOfYear([Object? input]) {
    final dayOfYear = _dayOfYearNum();
    return input == null ? dayOfYear : add((jsNumber(input) - dayOfYear), 'd');
  }

  /// `moment#hour([h])`.
  dynamic hour([Object? input]) => _makeGetSet('Hours', input);

  /// `moment#hours([h])`.
  dynamic hours([Object? input]) => hour(input);

  /// `moment#minute([m])`.
  dynamic minute([Object? input]) => _makeGetSet('Minutes', input);

  /// `moment#minutes([m])`.
  dynamic minutes([Object? input]) => minute(input);

  /// `moment#second([s])`.
  dynamic second([Object? input]) => _makeGetSet('Seconds', input);

  /// `moment#seconds([s])`.
  dynamic seconds([Object? input]) => second(input);

  /// `moment#millisecond([ms])`.
  dynamic millisecond([Object? input]) => _makeGetSet('Milliseconds', input);

  /// `moment#milliseconds([ms])`.
  dynamic milliseconds([Object? input]) => millisecond(input);

  // -- offset ------------------------------------------------------------------

  /// `moment#utcOffset([input, keepLocalTime, keepMinutes])`.
  //
  // keepLocalTime = true means only change the timezone, without
  // affecting the local hour. So 5:31:26 +0300 --[utcOffset(2, true)]-->
  // 5:31:26 +0200 It is possible that 5:31:26 doesn't exist with offset
  // +0200, so we adjust the time as needed, to be valid.
  //
  // Keeping the time actually adds/subtracts (one hour)
  // from the actual represented time. That is why we call updateOffset
  // a second time. In case it wants us to change the offset again
  // _changeInProgress == true case, then we have to adjust, because
  // there is no such time in the given timezone.
  dynamic utcOffset([Object? input, bool? keepLocalTime, bool? keepMinutes]) {
    final num offset = jsTruthy(_offset) ? _offset! : 0;
    num? localAdjust;
    if (!isValid()) {
      return input != null ? this : double.nan;
    }
    if (input != null) {
      num inputNum;
      if (input is String) {
        final parsed = _offsetFromString(_matchShortOffset, input);
        if (parsed == null) {
          return this;
        }
        inputNum = parsed;
      } else {
        inputNum = jsNumber(input);
        if (inputNum.abs() < 16 && keepMinutes != true) {
          inputNum = inputNum * 60;
        }
      }
      if (_isUTC != true && keepLocalTime == true) {
        localAdjust = _getDateOffset(this);
      }
      _offset = inputNum;
      _isUTC = true;
      if (localAdjust != null) {
        add(localAdjust, 'm');
      }
      if (offset != inputNum) {
        if (keepLocalTime != true || _changeInProgress == true) {
          _addSubtract(this, _createDuration(inputNum - offset, 'm'), 1, false);
        } else if (_changeInProgress != true) {
          _changeInProgress = true;
          // hooks.updateOffset(this, true) is a no-op.
          _changeInProgress = null;
        }
      }
      return this;
    } else {
      return _isUTC == true ? _jsInt(offset) : _jsInt(_getDateOffset(this));
    }
  }

  /// `moment#zone([input, keepLocalTime])` (deprecated).
  dynamic zone([Object? input, bool? keepLocalTime]) {
    if (input != null) {
      if (input is! String) {
        input = -jsNumber(input);
      }

      utcOffset(input, keepLocalTime);

      return this;
    } else {
      return -(utcOffset() as num);
    }
  }

  /// `moment#utc([keepLocalTime])`.
  Moment utc([bool? keepLocalTime]) {
    final r = utcOffset(0, keepLocalTime);
    return r is Moment ? r : this;
  }

  /// `moment#local([keepLocalTime])`.
  Moment local([bool? keepLocalTime]) {
    if (_isUTC == true) {
      utcOffset(0, keepLocalTime);
      _isUTC = false;

      if (keepLocalTime == true) {
        subtract(_getDateOffset(this), 'm');
      }
    }
    return this;
  }

  /// `moment#parseZone()`.
  Moment parseZone() {
    if (_tzm != null) {
      utcOffset(_tzm, false, true);
    } else if (_i is String) {
      final tZone = _offsetFromString(_matchOffset, _i as String);
      if (tZone != null) {
        utcOffset(tZone);
      } else {
        utcOffset(0, true);
      }
    }
    return this;
  }

  /// `moment#hasAlignedHourOffset([input])`.
  bool hasAlignedHourOffset([Object? input]) {
    if (!isValid()) {
      return false;
    }
    final num inputOffset =
        jsTruthy(input) ? _createLocal(input).utcOffset() as num : 0;

    return jsMod((utcOffset() as num) - inputOffset, 60) == 0;
  }

  /// `moment#isDST()`.
  bool isDST() {
    return ((utcOffset() as num) >
            ((clone().month(0) as Moment).utcOffset() as num)) ||
        ((utcOffset() as num) >
            ((clone().month(5) as Moment).utcOffset() as num));
  }

  /// `moment#isLocal()`.
  bool isLocal() {
    return isValid() ? _isUTC != true : false;
  }

  /// `moment#isUtcOffset()`.
  bool isUtcOffset() {
    return isValid() ? _isUTC == true : false;
  }

  /// `moment#isUtc()` / `moment#isUTC()`.
  bool isUtc() {
    return isValid() ? _isUTC == true && _offset == 0 : false;
  }

  /// `moment#isUTC()`.
  bool isUTC() => isUtc();

  /// `moment#zoneAbbr()`.
  String zoneAbbr() {
    return _isUTC == true ? 'UTC' : '';
  }

  /// `moment#zoneName()`.
  String zoneName() {
    return _isUTC == true ? 'Coordinated Universal Time' : '';
  }

  // -- manipulation --------------------------------------------------------------

  Moment _createAdder(int direction, String name, Object? val, Object? period) {
    //invert the arguments, but complain about it
    if (period != null && !jsNumber(period).isNaN) {
      _deprecateSimple(
          name,
          'moment().$name(period, number) is deprecated. Please use moment().$name(number, period). '
          'See http://momentjs.com/guides/#/warnings/add-inverted-param/ for more info.');
      final tmp = val;
      val = period;
      period = tmp;
    }

    val = val is String ? jsNumber(val) : val;
    final dur = _createDuration(val, period);
    _addSubtract(this, dur, direction);
    return this;
  }

  /// `moment#add(amount, unit)` (also `add(unit, amount)` (deprecated) and
  /// `add({unit: amount, ...})`).
  Moment add([Object? amount, Object? unit]) =>
      _createAdder(1, 'add', amount, unit);

  /// `moment#subtract(amount, unit)`.
  Moment subtract([Object? amount, Object? unit]) =>
      _createAdder(-1, 'subtract', amount, unit);

  /// `moment#startOf(unit)`.
  Moment startOf(String? units) {
    final u = _normalizeUnits(units);
    // the following switch intentionally omits break keywords
    // to utilize falling through the cases.
    const level = <String, int>{
      'year': 0,
      'quarter': 1,
      'month': 1,
      'week': 2,
      'isoWeek': 2,
      'day': 2,
      'date': 2,
      'hour': 3,
      'minute': 4,
      'second': 5,
    };
    final l = level[u];
    if (l != null) {
      if (l <= 0) {
        month(0);
      }
      if (l <= 1) {
        date(1);
      }
      if (l <= 2) {
        hours(0);
      }
      if (l <= 3) {
        minutes(0);
      }
      if (l <= 4) {
        seconds(0);
      }
      if (l <= 5) {
        milliseconds(0);
      }
    }

    // weeks are a special case
    if (u == 'week') {
      weekday(0);
    }
    if (u == 'isoWeek') {
      isoWeekday(1);
    }

    // quarters are also special
    if (u == 'quarter') {
      month((_getNum('Month') / 3).floorToDouble() * 3);
    }

    return this;
  }

  /// `moment#endOf(unit)`.
  Moment endOf(String? units) {
    var u = _normalizeUnits(units);
    if (u == null || u == 'millisecond') {
      return this;
    }

    // 'date' is an alias for 'day', so it should be considered as such.
    if (u == 'date') {
      u = 'day';
    }

    return startOf(u).add(1, (u == 'isoWeek' ? 'week' : u)).subtract(1, 'ms');
  }

  // -- query ---------------------------------------------------------------------

  /// `moment#isAfter(input, [units])`.
  bool isAfter(Object? input, [String? units]) {
    final localInput = isMoment(input) ? input as Moment : _createLocal(input);
    if (!(isValid() && localInput.isValid())) {
      return false;
    }
    final u = _normalizeUnits(units ?? 'millisecond');
    if (u == 'millisecond') {
      return valueOf() > localInput.valueOf();
    } else {
      return localInput.valueOf() < clone().startOf(u).valueOf();
    }
  }

  /// `moment#isBefore(input, [units])`.
  bool isBefore(Object? input, [String? units]) {
    final localInput = isMoment(input) ? input as Moment : _createLocal(input);
    if (!(isValid() && localInput.isValid())) {
      return false;
    }
    final u = _normalizeUnits(units ?? 'millisecond');
    if (u == 'millisecond') {
      return valueOf() < localInput.valueOf();
    } else {
      return clone().endOf(u).valueOf() < localInput.valueOf();
    }
  }

  /// `moment#isBetween(from, to, [units, inclusivity])`.
  bool isBetween(Object? from, Object? to,
      [String? units, String? inclusivity]) {
    final inc = jsTruthy(inclusivity) ? inclusivity! : '()';
    return (inc[0] == '(' ? isAfter(from, units) : !isBefore(from, units)) &&
        (inc[1] == ')' ? isBefore(to, units) : !isAfter(to, units));
  }

  /// `moment#isSame(input, [units])`.
  bool isSame(Object? input, [String? units]) {
    final localInput = isMoment(input) ? input as Moment : _createLocal(input);
    if (!(isValid() && localInput.isValid())) {
      return false;
    }
    final u = _normalizeUnits(jsTruthy(units) ? units : 'millisecond');
    if (u == 'millisecond') {
      return valueOf() == localInput.valueOf();
    } else {
      final inputMs = localInput.valueOf();
      return clone().startOf(u).valueOf() <= inputMs &&
          inputMs <= clone().endOf(u).valueOf();
    }
  }

  /// `moment#isSameOrAfter(input, [units])`.
  bool isSameOrAfter(Object? input, [String? units]) {
    return isSame(input, units) || isAfter(input, units);
  }

  /// `moment#isSameOrBefore(input, [units])`.
  bool isSameOrBefore(Object? input, [String? units]) {
    return isSame(input, units) || isBefore(input, units);
  }

  /// `moment#diff(input, [units, asFloat])`.
  double diff(Object? input, [String? units, bool asFloat = false]) {
    if (!isValid()) {
      return double.nan;
    }

    final that = _cloneWithOffset(input, this);

    if (!that.isValid()) {
      return double.nan;
    }

    final zoneDelta = ((that.utcOffset() as num) - (utcOffset() as num)) * 6e4;

    final u = _normalizeUnits(units);
    double output;

    if (u == 'year' || u == 'month' || u == 'quarter') {
      output = _monthDiff(this, that);
      if (u == 'quarter') {
        output = output / 3;
      } else if (u == 'year') {
        output = output / 12;
      }
    } else {
      final delta = valueOf() - that.valueOf();
      output = u == 'second'
          ? delta / 1e3 // 1000
          : u == 'minute'
              ? delta / 6e4 // 1000 * 60
              : u == 'hour'
                  ? delta / 36e5 // 1000 * 60 * 60
                  : u == 'day'
                      ? (delta - zoneDelta) /
                          864e5 // 1000 * 60 * 60 * 24, negate dst
                      : u == 'week'
                          ? (delta - zoneDelta) /
                              6048e5 // 1000 * 60 * 60 * 24 * 7, negate dst
                          : delta;
    }
    return asFloat ? output : _absFloor(output);
  }

  // -- display -------------------------------------------------------------------

  /// `moment#format([format])`.
  String format([String? inputString]) {
    if (!jsTruthy(inputString)) {
      inputString = isUtc() ? momentDefaultFormatUtc : momentDefaultFormat;
    }
    final output = _formatMoment(this, inputString!);
    return output; // localeData().postformat (identity for `en`)
  }

  /// `moment#toString()`.
  @override
  String toString() {
    return clone().format('ddd MMM DD YYYY HH:mm:ss [GMT]ZZ');
  }

  /// `moment#toISOString()` (`null` when invalid).
  String? toISOString() {
    if (!isValid()) {
      return null;
    }
    final m = clone().utc();
    final y = m._getNum('FullYear');
    if (y < 0 || y > 9999) {
      return _formatMoment(m, 'YYYYYY-MM-DD[T]HH:mm:ss.SSS[Z]');
    }
    // PORT NOTE: same output as the native `Date#toISOString`.
    return _formatMoment(m, 'YYYY-MM-DD[T]HH:mm:ss.SSS[Z]');
  }

  /// `moment#toJSON()`.
  String? toJSON() {
    // new Date(NaN).toJSON() === null
    return isValid() ? toISOString() : null;
  }

  /// `moment#inspect()`.
  String inspect() {
    if (!isValid()) {
      return 'moment.invalid(/* ${jsToString(_i)} */)';
    }
    var func = 'moment';
    var zone = '';
    if (!isLocal()) {
      func = (utcOffset() as num) == 0 ? 'moment.utc' : 'moment.parseZone';
      zone = 'Z';
    }
    final prefix = '[$func("]';
    final y = _getNum('FullYear');
    final year = (0 <= y && y <= 9999) ? 'YYYY' : 'YYYYYY';
    const datetime = '-MM-DD[T]HH:mm:ss.SSS';
    final suffix = '$zone[")]';

    return format(prefix + year + datetime + suffix);
  }

  // -- conversion ----------------------------------------------------------------

  /// `moment#valueOf()` (ms since epoch, `NaN` when invalid).
  double valueOf() {
    return _time - ((jsTruthy(_offset) ? _offset! : 0) * 60000);
  }

  /// `moment#unix()` (seconds since epoch).
  double unix() {
    return (valueOf() / 1000).floorToDouble();
  }

  /// `moment#toDate()`.
  ///
  /// PORT NOTE: a Dart `DateTime` cannot hold the JS "Invalid Date"; a
  /// [StateError] is thrown for an invalid moment.
  DateTime toDate() {
    final v = valueOf();
    if (v.isNaN) {
      throw StateError('Invalid date');
    }
    return DateTime.fromMillisecondsSinceEpoch(v.toInt());
  }

  /// `moment#toArray()`.
  List<num> toArray() {
    return <num>[
      _getNum('FullYear'),
      _getNum('Month'),
      _getNum('Date'),
      _getNum('Hours'),
      _getNum('Minutes'),
      _getNum('Seconds'),
      _getNum('Milliseconds'),
    ];
  }

  /// `moment#toObject()`.
  Map<String, dynamic> toObject() {
    return <String, dynamic>{
      'years': _getNum('FullYear'),
      'months': _getNum('Month'),
      'date': _getNum('Date'),
      'hours': _getNum('Hours'),
      'minutes': _getNum('Minutes'),
      'seconds': _getNum('Seconds'),
      'milliseconds': _getNum('Milliseconds'),
    };
  }
}
