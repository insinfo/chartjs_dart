// Port of chartjs-color 2.1 (the `Color` embedded in the Chart.js 2.6.0
// bundle and exposed as `Chart.helpers.color`).
// Source: referencias/deps/chartjs-color.js
//
// PORT NOTE: the JS getter/setter overloads (`red()` vs `red(100)`,
// `alpha()` vs `alpha(0.5)`, `rgb()` vs `rgb(10, 20, 30)` / `rgb([..])` /
// `rgb({r: ..})`) are single Dart methods with optional parameters returning
// `dynamic`: the value when called without argument, `this` when setting.
// `null` stands for the JS `undefined` ("argument not passed").
// PORT NOTE: the variadic `rgb/hsl/hsv/hwb/cmyk(...)` accept up to five
// positional arguments (enough for `cmyk(c, m, y, k, alpha)`); trailing
// `null`s count as not passed (JS `arguments`).
// PORT NOTE: colour arrays in [Color.values] are `List<num>`; values given by
// the user are coerced with the JS number rules (`'10'` -> 10, `undefined` ->
// NaN) when stored, which yields the same final values as the JS (where the
// coercion happens later, in `Math.min`/`Math.max`). Arguments that are
// neither a `List` nor a `Map` (nor a number for `alpha`) set nothing.
// PORT NOTE: the JS also assigns `window.Color = Color` in browsers; not
// ported (the Dart class is imported).

/* MIT license */

import 'dart:math' as math;

import '../js_compat.dart';
import 'color_convert.dart';
import 'color_string.dart' as colorString;

/// JS number coercion (`Math.min(x, ...)` / `+x`); `undefined` -> NaN.
num _toNum(Object? v) {
  if (v is num) return v;
  if (v == null) return double.nan;
  if (v is bool || v is String) return jsNumber(v);
  return double.nan;
}

/// JS `List.prototype.slice.call(args)` / `[a, b, c]` from optional
/// positional parameters (trailing `null`s are "not passed").
List<Object?> _arguments(
    [Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
  final List<Object?> args = <Object?>[a0, a1, a2, a3, a4];
  while (args.isNotEmpty && args.last == null) {
    args.removeLast();
  }
  return args;
}

/// JS `ToInt32` (bitwise operators).
int _toInt32(num v) {
  final double d = v.toDouble();
  if (!d.isFinite) return 0;
  return d.truncate().toSigned(32);
}

class Color {
  /// JS `Color(obj)` / `new Color(obj)`: returns [obj] itself when it is
  /// already a [Color]; otherwise parses a CSS string or reads a channel map
  /// (`{'r':.., 'g':.., 'b':.., 'a':..}`, `{'h','s','l'}`, `{'h','s','v'}`,
  /// `{'h','w','b'}`, `{'c','m','y','k'}` or the long names `red`, ...).
  factory Color([Object? obj]) {
    if (obj is Color) {
      return obj;
    }
    return Color._(obj);
  }

  Color._(Object? obj) {
    valid = false;
    values = <String, dynamic>{
      'rgb': <num>[0, 0, 0],
      'hsl': <num>[0, 0, 0],
      'hsv': <num>[0, 0, 0],
      'hwb': <num>[0, 0, 0],
      'cmyk': <num>[0, 0, 0, 0],
      'alpha': 1,
    };

    // parse Color() argument
    if (obj is String) {
      List<num>? vals = colorString.getRgba(obj);
      if (vals != null) {
        setValues('rgb', vals);
      } else if ((vals = colorString.getHsla(obj)) != null) {
        setValues('hsl', vals);
      } else if ((vals = colorString.getHwb(obj)) != null) {
        setValues('hwb', vals);
      }
    } else if (obj is Map) {
      final Map vals = obj;
      if (vals['r'] != null || vals['red'] != null) {
        setValues('rgb', vals);
      } else if (vals['l'] != null || vals['lightness'] != null) {
        setValues('hsl', vals);
      } else if (vals['v'] != null || vals['value'] != null) {
        setValues('hsv', vals);
      } else if (vals['w'] != null || vals['whiteness'] != null) {
        setValues('hwb', vals);
      } else if (vals['c'] != null || vals['cyan'] != null) {
        setValues('cmyk', vals);
      }
    }
  }

  bool valid = false;

  /// `{rgb: [r, g, b], hsl: [h, s, l], hsv: [h, s, v], hwb: [h, w, b],
  /// cmyk: [c, m, y, k], alpha: a}` (lists are `List<num>`, alpha is `num`).
  late Map<String, dynamic> values;

  bool isValid() {
    return valid;
  }

  dynamic rgb([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
    return setSpace('rgb', _arguments(a0, a1, a2, a3, a4));
  }

  dynamic hsl([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
    return setSpace('hsl', _arguments(a0, a1, a2, a3, a4));
  }

  dynamic hsv([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
    return setSpace('hsv', _arguments(a0, a1, a2, a3, a4));
  }

  dynamic hwb([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
    return setSpace('hwb', _arguments(a0, a1, a2, a3, a4));
  }

  dynamic cmyk([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
    return setSpace('cmyk', _arguments(a0, a1, a2, a3, a4));
  }

  List<num> rgbArray() {
    return values['rgb'] as List<num>;
  }

  List<num> hslArray() {
    return values['hsl'] as List<num>;
  }

  List<num> hsvArray() {
    return values['hsv'] as List<num>;
  }

  List<num> hwbArray() {
    final Map<String, dynamic> values = this.values;
    if (values['alpha'] != 1) {
      return <num>[...values['hwb'] as List<num>, values['alpha'] as num];
    }
    return values['hwb'] as List<num>;
  }

  List<num> cmykArray() {
    return values['cmyk'] as List<num>;
  }

  List<num> rgbaArray() {
    final Map<String, dynamic> values = this.values;
    return <num>[...values['rgb'] as List<num>, values['alpha'] as num];
  }

  List<num> hslaArray() {
    final Map<String, dynamic> values = this.values;
    return <num>[...values['hsl'] as List<num>, values['alpha'] as num];
  }

  dynamic alpha([Object? val]) {
    if (val == null) {
      return values['alpha'];
    }
    setValues('alpha', val);
    return this;
  }

  dynamic red([Object? val]) {
    return setChannel('rgb', 0, val);
  }

  dynamic green([Object? val]) {
    return setChannel('rgb', 1, val);
  }

  dynamic blue([Object? val]) {
    return setChannel('rgb', 2, val);
  }

  dynamic hue([Object? val]) {
    if (jsTruthy(val)) {
      final double v = jsMod(_toNum(val), 360);
      val = v < 0 ? 360 + v : v;
    }
    return setChannel('hsl', 0, val);
  }

  dynamic saturation([Object? val]) {
    return setChannel('hsl', 1, val);
  }

  dynamic lightness([Object? val]) {
    return setChannel('hsl', 2, val);
  }

  dynamic saturationv([Object? val]) {
    return setChannel('hsv', 1, val);
  }

  dynamic whiteness([Object? val]) {
    return setChannel('hwb', 1, val);
  }

  dynamic blackness([Object? val]) {
    return setChannel('hwb', 2, val);
  }

  dynamic value([Object? val]) {
    return setChannel('hsv', 2, val);
  }

  dynamic cyan([Object? val]) {
    return setChannel('cmyk', 0, val);
  }

  dynamic magenta([Object? val]) {
    return setChannel('cmyk', 1, val);
  }

  dynamic yellow([Object? val]) {
    return setChannel('cmyk', 2, val);
  }

  dynamic black([Object? val]) {
    return setChannel('cmyk', 3, val);
  }

  String hexString() {
    return colorString.hexString(values['rgb'] as List<num>);
  }

  String rgbString() {
    return colorString.rgbString(
        values['rgb'] as List<num>, values['alpha'] as num);
  }

  String rgbaString() {
    return colorString.rgbaString(
        values['rgb'] as List<num>, values['alpha'] as num);
  }

  String percentString() {
    return colorString.percentString(
        values['rgb'] as List<num>, values['alpha'] as num);
  }

  String hslString() {
    return colorString.hslString(
        values['hsl'] as List<num>, values['alpha'] as num);
  }

  String hslaString() {
    return colorString.hslaString(
        values['hsl'] as List<num>, values['alpha'] as num);
  }

  String hwbString() {
    return colorString.hwbString(
        values['hwb'] as List<num>, values['alpha'] as num);
  }

  String? keyword() {
    return colorString.keyword(
        values['rgb'] as List<num>, values['alpha'] as num);
  }

  int rgbNumber() {
    final List<num> rgb = values['rgb'] as List<num>;
    return ((_toInt32(rgb[0]) << 16) |
            (_toInt32(rgb[1]) << 8) |
            _toInt32(rgb[2]))
        .toSigned(32);
  }

  double luminosity() {
    // http://www.w3.org/TR/WCAG20/#relativeluminancedef
    final List<num> rgb = values['rgb'] as List<num>;
    final List<double> lum = <double>[];
    for (var i = 0; i < rgb.length; i++) {
      final double chan = rgb[i] / 255;
      lum.add((chan <= 0.03928)
          ? chan / 12.92
          : math.pow(((chan + 0.055) / 1.055), 2.4).toDouble());
    }
    return 0.2126 * lum[0] + 0.7152 * lum[1] + 0.0722 * lum[2];
  }

  double contrast(Color color2) {
    // http://www.w3.org/TR/WCAG20/#contrast-ratiodef
    final double lum1 = luminosity();
    final double lum2 = color2.luminosity();
    if (lum1 > lum2) {
      return (lum1 + 0.05) / (lum2 + 0.05);
    }
    return (lum2 + 0.05) / (lum1 + 0.05);
  }

  String level(Color color2) {
    final double contrastRatio = contrast(color2);
    if (contrastRatio >= 7.1) {
      return 'AAA';
    }

    return (contrastRatio >= 4.5) ? 'AA' : '';
  }

  bool dark() {
    // YIQ equation from http://24ways.org/2010/calculating-color-contrast
    final List<num> rgb = values['rgb'] as List<num>;
    final double yiq = (rgb[0] * 299 + rgb[1] * 587 + rgb[2] * 114) / 1000;
    return yiq < 128;
  }

  bool light() {
    return !dark();
  }

  Color negate() {
    final List<num> rgb = <num>[];
    for (var i = 0; i < 3; i++) {
      rgb.add(255 - (values['rgb'] as List<num>)[i]);
    }
    setValues('rgb', rgb);
    return this;
  }

  Color lighten(num ratio) {
    final List<num> hsl = values['hsl'] as List<num>;
    hsl[2] += hsl[2] * ratio;
    setValues('hsl', hsl);
    return this;
  }

  Color darken(num ratio) {
    final List<num> hsl = values['hsl'] as List<num>;
    hsl[2] -= hsl[2] * ratio;
    setValues('hsl', hsl);
    return this;
  }

  Color saturate(num ratio) {
    final List<num> hsl = values['hsl'] as List<num>;
    hsl[1] += hsl[1] * ratio;
    setValues('hsl', hsl);
    return this;
  }

  Color desaturate(num ratio) {
    final List<num> hsl = values['hsl'] as List<num>;
    hsl[1] -= hsl[1] * ratio;
    setValues('hsl', hsl);
    return this;
  }

  Color whiten(num ratio) {
    final List<num> hwb = values['hwb'] as List<num>;
    hwb[1] += hwb[1] * ratio;
    setValues('hwb', hwb);
    return this;
  }

  Color blacken(num ratio) {
    final List<num> hwb = values['hwb'] as List<num>;
    hwb[2] += hwb[2] * ratio;
    setValues('hwb', hwb);
    return this;
  }

  Color greyscale() {
    final List<num> rgb = values['rgb'] as List<num>;
    // http://en.wikipedia.org/wiki/Grayscale#Converting_color_to_grayscale
    final num val = rgb[0] * 0.3 + rgb[1] * 0.59 + rgb[2] * 0.11;
    setValues('rgb', <num>[val, val, val]);
    return this;
  }

  Color clearer(num ratio) {
    final num alpha = values['alpha'] as num;
    setValues('alpha', alpha - (alpha * ratio));
    return this;
  }

  Color opaquer(num ratio) {
    final num alpha = values['alpha'] as num;
    setValues('alpha', alpha + (alpha * ratio));
    return this;
  }

  Color rotate(num degrees) {
    final List<num> hsl = values['hsl'] as List<num>;
    final double hue = jsMod(hsl[0] + degrees, 360);
    hsl[0] = hue < 0 ? 360 + hue : hue;
    setValues('hsl', hsl);
    return this;
  }

  /// Ported from sass implementation in C
  /// https://github.com/sass/libsass/blob/0e6b4a2850092356aa3ece07c6b249f0221caced/functions.cpp#L209
  Color mix(Color mixinColor, [num? weight]) {
    final Color color1 = this;
    final Color color2 = mixinColor;
    final num p = weight ?? 0.5;

    final num w = 2 * p - 1;
    final num a = (color1.alpha() as num) - (color2.alpha() as num);

    final num w1 = (((w * a == -1) ? w : (w + a) / (1 + w * a)) + 1) / 2.0;
    final num w2 = 1 - w1;

    return (rgb(
      w1 * (color1.red() as num) + w2 * (color2.red() as num),
      w1 * (color1.green() as num) + w2 * (color2.green() as num),
      w1 * (color1.blue() as num) + w2 * (color2.blue() as num),
    ) as Color)
            .alpha(
                (color1.alpha() as num) * p + (color2.alpha() as num) * (1 - p))
        as Color;
  }

  Map<String, dynamic> toJSON() {
    return rgb() as Map<String, dynamic>;
  }

  Color clone() {
    // NOTE(SB): using node-clone creates a dependency to Buffer when using browserify,
    // making the final build way to big to embed in Chart.js. So let's do it manually,
    // assuming that values to clone are 1 dimension arrays containing only numbers,
    // except 'alpha' which is a number.
    final Color result = Color();
    final Map<String, dynamic> source = values;
    final Map<String, dynamic> target = result.values;
    Object? value;

    for (final String prop in source.keys) {
      value = source[prop];
      if (value is List) {
        target[prop] = List<num>.of(value.cast<num>());
      } else if (value is num) {
        target[prop] = value;
      } else {
        // PORT NOTE: JS `console.error('unexpected color value:', value)`.
        print('unexpected color value: $value');
      }
    }

    return result;
  }

  static const Map<String, List<String>> _spaces = <String, List<String>>{
    'rgb': <String>['red', 'green', 'blue'],
    'hsl': <String>['hue', 'saturation', 'lightness'],
    'hsv': <String>['hue', 'saturation', 'value'],
    'hwb': <String>['hue', 'whiteness', 'blackness'],
    'cmyk': <String>['cyan', 'magenta', 'yellow', 'black'],
  };

  static const Map<String, List<num>> _maxes = <String, List<num>>{
    'rgb': <num>[255, 255, 255],
    'hsl': <num>[360, 100, 100],
    'hsv': <num>[360, 100, 100],
    'hwb': <num>[360, 100, 100],
    'cmyk': <num>[100, 100, 100, 100],
  };

  /// JS `Color.prototype.spaces`.
  Map<String, List<String>> get spaces => _spaces;

  /// JS `Color.prototype.maxes`.
  Map<String, List<num>> get maxes => _maxes;

  Map<String, dynamic> getValues(String space) {
    final Map<String, dynamic> values = this.values;
    final Map<String, dynamic> vals = <String, dynamic>{};

    for (var i = 0; i < space.length; i++) {
      vals[space[i]] = (values[space] as List<num>)[i];
    }

    if (values['alpha'] != 1) {
      vals['a'] = values['alpha'];
    }

    // {r: 255, g: 255, b: 255, a: 0.4}
    return vals;
  }

  bool setValues(String space, Object? vals) {
    final Map<String, dynamic> values = this.values;
    final Map<String, List<String>> spaces = this.spaces;
    final Map<String, List<num>> maxes = this.maxes;
    Object? alpha = 1;
    int i;

    valid = true;

    if (space == 'alpha') {
      alpha = vals;
    } else if (vals is List && vals.isNotEmpty) {
      // [10, 10, 10]
      // PORT NOTE: `vals.slice(0, space.length)`; missing entries (JS
      // `undefined`, NaN once capped) are filled with NaN.
      values[space] = <num>[
        for (i = 0; i < space.length; i++)
          _toNum(i < vals.length ? vals[i] : null)
      ];
      alpha = space.length < vals.length ? vals[space.length] : null;
    } else if (vals is Map && vals[space[0]] != null) {
      // {r: 10, g: 10, b: 10}
      for (i = 0; i < space.length; i++) {
        (values[space] as List<num>)[i] = _toNum(vals[space[i]]);
      }

      alpha = vals['a'];
    } else if (vals is Map && vals[spaces[space]![0]] != null) {
      // {red: 10, green: 10, blue: 10}
      final List<String> chans = spaces[space]!;

      for (i = 0; i < space.length; i++) {
        (values[space] as List<num>)[i] = _toNum(vals[chans[i]]);
      }

      alpha = vals['alpha'];
    }

    values['alpha'] = math.max(
        0, math.min(1, _toNum(alpha == null ? values['alpha'] : alpha)));

    if (space == 'alpha') {
      return false;
    }

    num capped;

    // cap values of the space prior converting all values
    for (i = 0; i < space.length; i++) {
      final List<num> svalues = values[space] as List<num>;
      capped = math.max(0, math.min(maxes[space]![i], svalues[i]));
      svalues[i] = jsRound(capped);
    }

    // convert to all the other color spaces
    for (final String sname in spaces.keys) {
      if (sname != space) {
        values[sname] = convert.space(space)![sname]!(values[space]);
      }
    }

    return true;
  }

  dynamic setSpace(String space, List<Object?> args) {
    Object? vals = args.isEmpty ? null : args[0];

    if (vals == null) {
      // color.rgb()
      return getValues(space);
    }

    // color.rgb(10, 10, 10)
    if (vals is num) {
      vals = List<Object?>.of(args);
    }

    setValues(space, vals);
    return this;
  }

  dynamic setChannel(String space, int index, Object? val) {
    final List<num> svalues = values[space] as List<num>;
    if (val == null) {
      // color.red()
      return svalues[index];
    } else if (val == svalues[index]) {
      // color.red(color.red())
      return this;
    }

    // color.red(100)
    svalues[index] = _toNum(val);
    setValues(space, svalues);

    return this;
  }
}
