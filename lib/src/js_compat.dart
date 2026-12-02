// PORT NOTE: Dart-only helper library (no JS counterpart).
//
// Chart.js relies heavily on JavaScript semantics that Dart does not
// reproduce natively:
// * `parseFloat(str)` parses the longest numeric *prefix* (`'10px'` -> 10)
//   and returns `NaN` instead of throwing;
// * number -> string conversion (`'' + n`, `[a, b].join(' ')`) prints
//   integral doubles without a trailing `.0` (`1` and not `1.0`);
// * `Math.round` rounds half towards +Infinity, `%` keeps the dividend sign;
// * truthiness (`0`, `NaN`, `''` are falsy);
// * callbacks are invoked with any number of arguments (`fn.call(this, ...)`).
// These helpers emulate those semantics. Adapted from fabric_dart.


/// Exact powers of ten representable as doubles (`1e0` .. `1e22`).
const List<double> _pow10 = <double>[
  1e0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, //
  1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22,
];

/// End index of the last literal read by [scanJsNumber] /
/// [_scanUnsigned] (`-1` when nothing matched).
int _scanEnd = -1;

/// End (exclusive) of the numeric literal read by the last [scanJsNumber]
/// call, or `-1` when it found no number.
int get scanJsNumberEnd => _scanEnd;

/// JS `StrWhiteSpaceChar` (WhiteSpace + LineTerminator), the characters
/// skipped by `parseFloat` before the number.
bool _isJsWhitespace(int c) {
  if (c <= 0x20) return c == 0x20 || (c >= 0x09 && c <= 0x0d);
  if (c < 0xa0) return false;
  return c == 0xa0 ||
      c == 0x1680 ||
      (c >= 0x2000 && c <= 0x200a) ||
      c == 0x2028 ||
      c == 0x2029 ||
      c == 0x202f ||
      c == 0x205f ||
      c == 0x3000 ||
      c == 0xfeff;
}

/// Reads the longest prefix of `s[i, end)` matching
/// `(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?` (an unsigned JS decimal
/// literal, the exponent only counts when followed by digits) and returns its
/// value. Sets [_scanEnd] to the end of the literal, or to `-1` (returning
/// `NaN`) when there is none.
double _scanUnsigned(String s, int i, int end) {
  final start = i;
  // Up to 15 significant digits are accumulated exactly in [m]
  // (< 10^15 < 2^53); more digits fall back to the platform parser.
  var m = 0.0;
  var digits = 0;
  var exact = true;
  var intDigits = 0;
  while (i < end) {
    final d = s.codeUnitAt(i) - 0x30;
    if (d < 0 || d > 9) break;
    if (digits > 0 || d != 0) {
      if (digits < 15) {
        m = m * 10 + d;
        digits++;
      } else {
        exact = false;
      }
    }
    intDigits++;
    i++;
  }
  var fracDigits = 0;
  if (i < end && s.codeUnitAt(i) == 0x2e) {
    var j = i + 1;
    while (j < end) {
      final d = s.codeUnitAt(j) - 0x30;
      if (d < 0 || d > 9) break;
      if (digits > 0 || d != 0) {
        if (digits < 15) {
          m = m * 10 + d;
          digits++;
        } else {
          exact = false;
        }
      }
      fracDigits++;
      j++;
    }
    if (intDigits == 0 && fracDigits == 0) {
      // a lone '.'
      _scanEnd = -1;
      return double.nan;
    }
    i = j;
  } else if (intDigits == 0) {
    _scanEnd = -1;
    return double.nan;
  }
  var exp = 0;
  if (i < end && (s.codeUnitAt(i) | 0x20) == 0x65) {
    var j = i + 1;
    var expNegative = false;
    if (j < end) {
      final c = s.codeUnitAt(j);
      if (c == 0x2b || c == 0x2d) {
        expNegative = c == 0x2d;
        j++;
      }
    }
    final expStart = j;
    while (j < end) {
      final d = s.codeUnitAt(j) - 0x30;
      if (d < 0 || d > 9) break;
      if (exp < 100000) exp = exp * 10 + d;
      j++;
    }
    if (j > expStart) {
      i = j;
      if (expNegative) exp = -exp;
    } else {
      exp = 0;
    }
  }
  _scanEnd = i;
  if (m == 0) return 0.0;
  if (exact) {
    // Clinger's fast path: both operands are exact, so the single IEEE
    // operation is correctly rounded (same result as JS `parseFloat`).
    final k = exp - fracDigits;
    if (k == 0) return m;
    if (k > 0 && k <= 22) return m * _pow10[k];
    if (k < 0 && k >= -22) return m / _pow10[-k];
  }
  return _slowParse(s, start, i, intDigits, fracDigits);
}

/// Correctly rounded conversion of the (valid, unsigned) literal `s[start,
/// end)` by the platform parser, normalised to `int.frac[e...]` (`'5.'`,
/// `'.5'`, `'5.e3'` are not accepted by every Dart platform).
double _slowParse(
  String s,
  int start,
  int end,
  int intDigits,
  int fracDigits,
) {
  final intPart = intDigits == 0 ? '0' : s.substring(start, start + intDigits);
  var i = start + intDigits;
  var fracPart = '0';
  if (i < end && s.codeUnitAt(i) == 0x2e) {
    if (fracDigits > 0) fracPart = s.substring(i + 1, i + 1 + fracDigits);
    i += 1 + fracDigits;
  }
  return double.parse('$intPart.$fracPart${s.substring(i, end)}');
}

/// Reads a JS numeric literal (optional sign, then `Infinity` or a decimal
/// literal) starting exactly at [i] (no whitespace skipping) and returns its
/// value; [scanJsNumberEnd] tells where it ended (`-1`, with `NaN`, when no
/// number starts at [i]).
double scanJsNumber(String s, [int i = 0, int? end]) {
  final e = end ?? s.length;
  if (i >= e) {
    _scanEnd = -1;
    return double.nan;
  }
  var negative = false;
  final c = s.codeUnitAt(i);
  if (c == 0x2d || c == 0x2b) {
    negative = c == 0x2d;
    i++;
  }
  if (i < e && s.codeUnitAt(i) == 0x49 && i + 8 <= e) {
    if (s.startsWith('Infinity', i)) {
      _scanEnd = i + 8;
      return negative ? double.negativeInfinity : double.infinity;
    }
  }
  final value = _scanUnsigned(s, i, e);
  return negative ? -value : value;
}

/// Reads a signed decimal literal (`[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?`,
/// the `reNum` of the SVG parser, so no `Infinity`) starting exactly at [i];
/// [scanJsNumberEnd] tells where it ended (`-1`, with `NaN`, when no number
/// starts at [i]).
double scanJsDecimal(String s, int i, int end) {
  var negative = false;
  if (i < end) {
    final c = s.codeUnitAt(i);
    if (c == 0x2d || c == 0x2b) {
      negative = c == 0x2d;
      i++;
    }
  }
  final value = _scanUnsigned(s, i, end);
  return negative ? -value : value;
}

/// JS `parseFloat(value)`.
///
/// Accepts `num` (returned as double), `String` (longest numeric prefix after
/// leading whitespace) or anything else (converted with `toString()` like JS).
/// Returns `double.nan` when no number can be parsed.
double parseFloat(Object? value) {
  if (value is num) return value.toDouble();
  if (value == null) return double.nan;
  final str = value is String ? value : value.toString();
  final end = str.length;
  var i = 0;
  while (i < end && _isJsWhitespace(str.codeUnitAt(i))) {
    i++;
  }
  return scanJsNumber(str, i, end);
}

/// JS `Number(value)` for strings/numbers (whole string must be numeric,
/// surrounding whitespace ignored, empty string is `0`).
double jsNumber(Object? value) {
  if (value is num) return value.toDouble();
  if (value is bool) return value ? 1 : 0;
  if (value == null) return 0;
  final str = value.toString().trim();
  if (str.isEmpty) return 0;
  final parsed = scanJsNumber(str);
  if (parsed.isNaN) return double.nan;
  return _scanEnd == str.length ? parsed : double.nan;
}

final RegExp _reDotZeroE = RegExp(r'\.0e');

/// JS `String(number)` / template literal number formatting.
///
/// `1.0` -> `'1'`, `-0.0` -> `'0'`, `NaN` -> `'NaN'`, `Infinity` -> `'Infinity'`,
/// `1e21` -> `'1e+21'`, `1e-7` -> `'1e-7'`.
String jsNumToString(num value) {
  final d = value.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.isInfinite) return d > 0 ? 'Infinity' : '-Infinity';
  // `-0.0` (and `0`) print as `0` in JS.
  if (d == 0) return '0';
  if (d == d.truncateToDouble() && d.abs() < 1e21) {
    return d.toInt().toString();
  }
  var s = d.toString();
  // Dart: 1e-7 -> '1e-7', 1e+21 -> '1e+21', 1.5e-7 -> '1.5e-7' (same as JS).
  // Dart prints `1.0e-7` on some platforms: normalise.
  if (!s.contains('e')) return s;
  s = s.replaceFirst(_reDotZeroE, 'e');
  if (!s.contains('e-') && !s.contains('e+')) {
    s = s.replaceFirst('e', 'e+');
  }
  return s;
}

/// JS string conversion of an arbitrary value (`String(value)` / `` `${value}` ``)
/// using [jsNumToString] for numbers.
String jsToString(Object? value) {
  if (value is num) return jsNumToString(value);
  if (value == null) return 'null';
  return value.toString();
}

/// JS truthiness (`!!value`).
bool jsTruthy(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}

/// JS `isNaN(value)` (coerces with `Number(value)`; `undefined`/`null` here:
/// `isNaN(undefined) === true`, so `null` → `true`).
bool jsIsNaN(Object? value) => value == null || jsNumber(value).isNaN;

/// JS global `isFinite(value)` (coerces with `Number(value)`).
/// `null` is treated as `undefined` → `false`.
bool jsIsFinite(Object? value) => value != null && jsNumber(value).isFinite;

/// JS `parseInt(value, radix)`. Returns `NaN` (as double) if not parseable,
/// so the return type is `double`.
double jsParseInt(Object? value, [int radix = 10]) {
  if (value == null) return double.nan;
  var str =
      value is num && value is! int ? jsNumToString(value) : value.toString();
  str = str.trimLeft();
  var sign = 1;
  if (str.startsWith('-')) {
    sign = -1;
    str = str.substring(1);
  } else if (str.startsWith('+')) {
    str = str.substring(1);
  }
  if (radix == 16 && (str.startsWith('0x') || str.startsWith('0X'))) {
    str = str.substring(2);
  }
  var end = 0;
  while (end < str.length) {
    final digit = _digitValue(str.codeUnitAt(end));
    if (digit < 0 || digit >= radix) break;
    end++;
  }
  if (end == 0) return double.nan;
  return (sign * int.parse(str.substring(0, end), radix: radix)).toDouble();
}

int _digitValue(int c) {
  if (c >= 48 && c <= 57) return c - 48;
  if (c >= 97 && c <= 122) return c - 87;
  if (c >= 65 && c <= 90) return c - 55;
  return -1;
}

/// JS `Math.round`: rounds half up (towards +Infinity), unlike Dart's
/// `round()` which rounds half away from zero. NaN/Infinity pass through.
double jsRound(num value) {
  final d = value.toDouble();
  if (d.isNaN || d.isInfinite) return d;
  final r = d.floorToDouble();
  return d - r >= 0.5 ? r + 1 : r;
}

/// JS `Number#toFixed(digits)`.
String jsToFixed(num value, int fractionDigits) {
  final d = value.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.abs() >= 1e21) return jsNumToString(d);
  var s = d.toStringAsFixed(fractionDigits);
  if (d == 0 && s.startsWith('-')) s = s.substring(1);
  return s;
}

/// JS `%` operator (sign follows the dividend), e.g. `-1 % 360 === -1`.
double jsMod(num a, num b) => a.toDouble().remainder(b.toDouble());

/// JS `Math.sign`.
double jsSign(num x) {
  final d = x.toDouble();
  if (d == 0 || d.isNaN) return d;
  return d > 0 ? 1 : -1;
}

/// JS `a || b` for dynamic values (returns [a] when truthy, else [b]).
Object? jsOr(Object? a, Object? b) => jsTruthy(a) ? a : b;

/// JS `typeof value`.
String jsTypeOf(Object? value) {
  if (value == null) return 'undefined';
  if (value is num) return 'number';
  if (value is String) return 'string';
  if (value is bool) return 'boolean';
  if (value is Function) return 'function';
  return 'object';
}

/// Bit `n` set when [f] can be called with `n` positional arguments (0..8).
///
/// PORT NOTE (performance): function type tests are costly in dart2js, so the
/// result is cached per function object.
int functionArities(Function f) {
  final cached = _arityCache[f];
  if (cached != null) {
    return cached;
  }
  var mask = 0;
  for (var n = 0; n <= 8; n++) {
    if (_acceptsArity(f, n)) {
      mask |= 1 << n;
    }
  }
  _arityCache[f] = mask;
  return mask;
}

final Expando<int> _arityCache = Expando<int>('arity');

bool _acceptsArity(Function f, int n) {
  switch (n) {
    case 0:
      return f is Function();
    case 1:
      return f is Function(Never);
    case 2:
      return f is Function(Never, Never);
    case 3:
      return f is Function(Never, Never, Never);
    case 4:
      return f is Function(Never, Never, Never, Never);
    case 5:
      return f is Function(Never, Never, Never, Never, Never);
    case 6:
      return f is Function(Never, Never, Never, Never, Never, Never);
    case 7:
      return f is Function(Never, Never, Never, Never, Never, Never, Never);
    case 8:
      return f is Function(
          Never, Never, Never, Never, Never, Never, Never, Never);
    default:
      return false;
  }
}

/// JS `fn.call(thisArg, ...args)` / `fn.apply(thisArg, args)` with JS arity
/// semantics: extra arguments are dropped, missing ones are `null`.
///
/// PORT NOTE: Dart closures cannot be rebound to a `this`; when [hasThis] is
/// true (or [thisArg] is non-null) the JS `this` is passed as an EXTRA
/// trailing positional argument, which the callback may declare or not.
///
/// Returns `null` (and calls nothing) when [fn] is not a [Function].
Object? jsCall(Object? fn, [List<Object?> args = const [], Object? thisArg]) {
  if (fn is! Function) return null;
  final arities = functionArities(fn);
  final full = <Object?>[...args];
  if (thisArg != null) full.add(thisArg);
  for (var n = full.length; n >= 0; n--) {
    if (arities & (1 << n) != 0) {
      return Function.apply(fn, n == full.length ? full : full.sublist(0, n));
    }
  }
  for (var n = full.length + 1; n <= 8; n++) {
    if (arities & (1 << n) != 0) {
      return Function.apply(
          fn, <Object?>[...full, ...List<Object?>.filled(n - full.length, null)]);
    }
  }
  // Functions with only named parameters, or more than 8 positionals.
  return Function.apply(fn, full);
}
