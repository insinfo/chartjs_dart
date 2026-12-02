// Port of chartjs-color-string (the version embedded in the Chart.js 2.6.0
// bundle, required by chartjs-color 2.1).
// Source: referencias/deps/chartjs-color-string.js
//
// The module exports are top-level functions; import this library with a
// prefix to mirror the JS object: `import 'color_string.dart' as colorString;`
// then `colorString.getRgba('#f00')`.
//
// PORT NOTE: colour arrays are `List<num>`; parse results are new growable
// lists (`null` stands for the JS `undefined` returned on failure). Reading
// past the end of an array yields `null` (JS `undefined`), printed as
// `'undefined'` when concatenated, like the JS.
// PORT NOTE: for a keyword, the JS `getRgba` returns (and mutates, appending
// the alpha) the shared `colorNames` array; here a copy is returned. The
// lookup is also restricted to the own keys of `colorNames` (the JS object
// lookup would also see `Object.prototype` members such as `constructor`).

/* MIT license */

import 'dart:math' as math;

import '../js_compat.dart';
import 'color_name.dart';

final RegExp _abbr = RegExp(r'^#([a-fA-F0-9]{3})$');
final RegExp _hex = RegExp(r'^#([a-fA-F0-9]{6})$');
final RegExp _rgba = RegExp(
    r'^rgba?\(\s*([+-]?\d+)\s*,\s*([+-]?\d+)\s*,\s*([+-]?\d+)\s*(?:,\s*([+-]?[\d\.]+)\s*)?\)$');
final RegExp _per = RegExp(
    r'^rgba?\(\s*([+-]?[\d\.]+)\%\s*,\s*([+-]?[\d\.]+)\%\s*,\s*([+-]?[\d\.]+)\%\s*(?:,\s*([+-]?[\d\.]+)\s*)?\)$');
final RegExp _keyword = RegExp(r'(\w+)');
final RegExp _hsl = RegExp(
    r'^hsla?\(\s*([+-]?\d+)(?:deg)?\s*,\s*([+-]?[\d\.]+)%\s*,\s*([+-]?[\d\.]+)%\s*(?:,\s*([+-]?[\d\.]+)\s*)?\)');
final RegExp _hwb = RegExp(
    r'^hwb\(\s*([+-]?\d+)(?:deg)?\s*,\s*([+-]?[\d\.]+)%\s*,\s*([+-]?[\d\.]+)%\s*(?:,\s*([+-]?[\d\.]+)\s*)?\)');

List<num>? getRgba(String? string) {
  if (string == null || string.isEmpty) {
    return null;
  }

  List<num> rgb = <num>[0, 0, 0];
  num a = 1;
  RegExpMatch? match = _abbr.firstMatch(string);
  if (match != null) {
    final String m = match[1]!;
    for (var i = 0; i < rgb.length; i++) {
      rgb[i] = jsParseInt(m[i] + m[i], 16);
    }
  } else if ((match = _hex.firstMatch(string)) != null) {
    final String m = match![1]!;
    for (var i = 0; i < rgb.length; i++) {
      rgb[i] = jsParseInt(m.substring(i * 2, i * 2 + 2), 16);
    }
  } else if ((match = _rgba.firstMatch(string)) != null) {
    for (var i = 0; i < rgb.length; i++) {
      rgb[i] = jsParseInt(match![i + 1]);
    }
    a = parseFloat(match![4]);
  } else if ((match = _per.firstMatch(string)) != null) {
    for (var i = 0; i < rgb.length; i++) {
      rgb[i] = jsRound(parseFloat(match![i + 1]) * 2.55);
    }
    a = parseFloat(match![4]);
  } else if ((match = _keyword.firstMatch(string)) != null) {
    if (match![1] == "transparent") {
      return <num>[0, 0, 0, 0];
    }
    final List<int>? named = colorNames[match[1]];
    if (named == null) {
      return null;
    }
    rgb = List<num>.of(named);
  }

  for (var i = 0; i < rgb.length; i++) {
    rgb[i] = _scale(rgb[i], 0, 255);
  }
  if (!jsTruthy(a) && a != 0) {
    a = 1;
  } else {
    a = _scale(a, 0, 1);
  }
  // rgb[3] = a;
  if (rgb.length > 3) {
    rgb[3] = a;
  } else {
    rgb.add(a);
  }
  return rgb;
}

List<num>? getHsla(String? string) {
  if (string == null || string.isEmpty) {
    return null;
  }
  final RegExpMatch? match = _hsl.firstMatch(string);
  if (match != null) {
    final double alpha = parseFloat(match[4]);
    final num h = _scale(jsParseInt(match[1]), 0, 360),
        s = _scale(parseFloat(match[2]), 0, 100),
        l = _scale(parseFloat(match[3]), 0, 100),
        a = _scale(alpha.isNaN ? 1 : alpha, 0, 1);
    return <num>[h, s, l, a];
  }
  return null;
}

List<num>? getHwb(String? string) {
  if (string == null || string.isEmpty) {
    return null;
  }
  final RegExpMatch? match = _hwb.firstMatch(string);
  if (match != null) {
    final double alpha = parseFloat(match[4]);
    final num h = _scale(jsParseInt(match[1]), 0, 360),
        w = _scale(parseFloat(match[2]), 0, 100),
        b = _scale(parseFloat(match[3]), 0, 100),
        a = _scale(alpha.isNaN ? 1 : alpha, 0, 1);
    return <num>[h, w, b, a];
  }
  return null;
}

List<num>? getRgb(String? string) {
  final List<num>? rgba = getRgba(string);
  return rgba?.sublist(0, 3);
}

List<num>? getHsl(String? string) {
  final List<num>? hsla = getHsla(string);
  return hsla?.sublist(0, 3);
}

num? getAlpha(String? string) {
  List<num>? vals = getRgba(string);
  if (vals != null) {
    return vals[3];
  } else if ((vals = getHsla(string)) != null) {
    return vals![3];
  } else if ((vals = getHwb(string)) != null) {
    return vals![3];
  }
  return null;
}

// generators
String hexString(List<num> rgb) {
  return "#" +
      _hexDouble(_at(rgb, 0)) +
      _hexDouble(_at(rgb, 1)) +
      _hexDouble(_at(rgb, 2));
}

String rgbString(List<num> rgba, [num? alpha]) {
  final num? a3 = _at(rgba, 3);
  if ((alpha != null && alpha < 1) || (jsTruthy(a3) && a3! < 1)) {
    return rgbaString(rgba, alpha);
  }
  return "rgb(" +
      _s(_at(rgba, 0)) +
      ", " +
      _s(_at(rgba, 1)) +
      ", " +
      _s(_at(rgba, 2)) +
      ")";
}

String rgbaString(List<num> rgba, [num? alpha]) {
  if (alpha == null) {
    final num? a3 = _at(rgba, 3);
    alpha = (a3 != null ? a3 : 1);
  }
  return "rgba(" +
      _s(_at(rgba, 0)) +
      ", " +
      _s(_at(rgba, 1)) +
      ", " +
      _s(_at(rgba, 2)) +
      ", " +
      _s(alpha) +
      ")";
}

String percentString(List<num> rgba, [num? alpha]) {
  final num? a3 = _at(rgba, 3);
  if ((alpha != null && alpha < 1) || (jsTruthy(a3) && a3! < 1)) {
    return percentaString(rgba, alpha);
  }
  final double r = jsRound(_n(_at(rgba, 0)) / 255 * 100),
      g = jsRound(_n(_at(rgba, 1)) / 255 * 100),
      b = jsRound(_n(_at(rgba, 2)) / 255 * 100);

  return "rgb(" + _s(r) + "%, " + _s(g) + "%, " + _s(b) + "%)";
}

String percentaString(List<num> rgba, [num? alpha]) {
  final double r = jsRound(_n(_at(rgba, 0)) / 255 * 100),
      g = jsRound(_n(_at(rgba, 1)) / 255 * 100),
      b = jsRound(_n(_at(rgba, 2)) / 255 * 100);
  return "rgba(" +
      _s(r) +
      "%, " +
      _s(g) +
      "%, " +
      _s(b) +
      "%, " +
      _s(jsOr(jsOr(alpha, _at(rgba, 3)), 1)) +
      ")";
}

String hslString(List<num> hsla, [num? alpha]) {
  final num? a3 = _at(hsla, 3);
  if ((alpha != null && alpha < 1) || (jsTruthy(a3) && a3! < 1)) {
    return hslaString(hsla, alpha);
  }
  return "hsl(" +
      _s(_at(hsla, 0)) +
      ", " +
      _s(_at(hsla, 1)) +
      "%, " +
      _s(_at(hsla, 2)) +
      "%)";
}

String hslaString(List<num> hsla, [num? alpha]) {
  if (alpha == null) {
    final num? a3 = _at(hsla, 3);
    alpha = (a3 != null ? a3 : 1);
  }
  return "hsla(" +
      _s(_at(hsla, 0)) +
      ", " +
      _s(_at(hsla, 1)) +
      "%, " +
      _s(_at(hsla, 2)) +
      "%, " +
      _s(alpha) +
      ")";
}

// hwb is a bit different than rgb(a) & hsl(a) since there is no alpha specific syntax
// (hwb have alpha optional & 1 is default value)
String hwbString(List<num> hwb, [num? alpha]) {
  if (alpha == null) {
    final num? a3 = _at(hwb, 3);
    alpha = (a3 != null ? a3 : 1);
  }
  return "hwb(" +
      _s(_at(hwb, 0)) +
      ", " +
      _s(_at(hwb, 1)) +
      "%, " +
      _s(_at(hwb, 2)) +
      "%" +
      (alpha != 1 ? ", " + _s(alpha) : "") +
      ")";
}

/// PORT NOTE: the JS signature is `keyword(rgb)`; chartjs-color calls it
/// with an extra (ignored) `alpha` argument, accepted here as well.
String? keyword(List<num> rgb, [num? alpha]) {
  // reverseNames[rgb.slice(0, 3)]: the array is converted to its string key.
  return reverseNames[_arrayToString(rgb.sublist(0, math.min(3, rgb.length)))];
}

// helpers
num _scale(num value, num min, num max) {
  return math.min(math.max(min, value), max);
}

String _hexDouble(num? value) {
  final String str = _numToRadixString(value, 16).toUpperCase();
  return (str.length < 2) ? "0" + str : str;
}

/// `array[i]` (JS `undefined` -> `null` out of range).
num? _at(List<num> list, int i) => i < list.length ? list[i] : null;

/// JS number coercion of a possibly `undefined` value.
double _n(num? v) => v == null ? double.nan : v.toDouble();

/// JS string concatenation of a value (`undefined` -> `'undefined'`).
String _s(Object? v) => v == null ? 'undefined' : jsToString(v);

/// JS `Array.prototype.toString` (`join(',')`) for an array of numbers.
String _arrayToString(List<num> list) => list.map(jsNumToString).join(',');

/// JS `Number.prototype.toString(radix)`.
///
/// PORT NOTE: port of V8's `DoubleToRadixCString` (integers are exact; the
/// fraction is printed with the shortest digits that round-trip). Integers
/// above 2^53 are printed by `BigInt` (exact value of the double) instead of
/// V8's zero-filled digits; colours never get there.
String _numToRadixString(num? value, int radix) {
  if (value == null) return 'undefined';
  double v = value.toDouble();
  if (v.isNaN) return 'NaN';
  if (v.isInfinite) return v > 0 ? 'Infinity' : '-Infinity';
  if (v == 0) return '0';
  final bool negative = v < 0;
  if (negative) v = -v;

  double integer = v.floorToDouble();
  double fraction = v - integer;
  final StringBuffer frac = StringBuffer();
  if (fraction > 0) {
    // We only compute fractional digits up to the input double's precision.
    double delta = math.max(0.5 * _ulp(v), 5e-324);
    if (fraction >= delta) {
      final List<int> digits = <int>[];
      do {
        // Shift up by one digit.
        fraction *= radix;
        delta *= radix;
        // Write digit.
        final int digit = fraction.toInt();
        digits.add(digit);
        // Calculate remainder.
        fraction -= digit;
        // Round to even.
        if (fraction > 0.5 || (fraction == 0.5 && (digit & 1) != 0)) {
          if (fraction + delta > 1) {
            // We need to back trace already written digits in case of carry-over.
            while (true) {
              if (digits.isEmpty) {
                // Carry over to the integer part.
                integer += 1;
                break;
              }
              final int last = digits.removeLast();
              if (last + 1 < radix) {
                digits.add(last + 1);
                break;
              }
            }
            break;
          }
        }
      } while (fraction >= delta);
      if (digits.isNotEmpty) {
        frac.write('.');
        for (final int d in digits) {
          frac.write(d.toRadixString(radix));
        }
      }
    }
  }
  final String intPart = integer < 9007199254740992
      ? integer.toInt().toRadixString(radix)
      : BigInt.from(integer).toRadixString(radix);
  return (negative ? '-' : '') + intPart + frac.toString();
}

/// Distance from [v] (> 0, finite) to the next larger double.
double _ulp(double v) {
  var e = 0;
  var m = v;
  while (m >= 2) {
    m /= 2;
    e++;
  }
  while (m < 1 && e > -1022) {
    m *= 2;
    e--;
  }
  return math.pow(2.0, e - 52).toDouble();
}

//create a list of reverse color names
final Map<String, String> reverseNames = () {
  final Map<String, String> reverse = <String, String>{};
  for (final String name in colorNames.keys) {
    reverse[_arrayToString(colorNames[name]!)] = name;
  }
  return reverse;
}();
