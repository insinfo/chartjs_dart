// Port of color-convert/conversions.js (the version embedded in the
// Chart.js 2.6.0 bundle, required by chartjs-color 2.1).
// Source: referencias/deps/color-convert-conversions.js
//
// PORT NOTE: JS numbers are modelled as `num` and colour arrays as
// `List<num>`. Reading past the end of an array yields `undefined` in JS
// (which becomes `NaN` in arithmetic); here [_at] returns `NaN` for missing
// indices so the arithmetic stays identical.
// PORT NOTE: the functions return new (growable) lists, like the JS ones;
// `keyword2rgb` returns a COPY of the `cssKeywords` entry (the JS returns the
// shared array itself, which the rounding wrapper of color-convert then
// rewrites in place with the same integer values).

/* MIT license */

import 'dart:math' as math;

import '../js_compat.dart';

/// All the conversions, keyed by name, in the order of the JS
/// `module.exports` (color-convert iterates it with `for...in`).
const Map<String, Function> conversions = <String, Function>{
  'rgb2hsl': rgb2hsl,
  'rgb2hsv': rgb2hsv,
  'rgb2hwb': rgb2hwb,
  'rgb2cmyk': rgb2cmyk,
  'rgb2keyword': rgb2keyword,
  'rgb2xyz': rgb2xyz,
  'rgb2lab': rgb2lab,
  'rgb2lch': rgb2lch,
  'hsl2rgb': hsl2rgb,
  'hsl2hsv': hsl2hsv,
  'hsl2hwb': hsl2hwb,
  'hsl2cmyk': hsl2cmyk,
  'hsl2keyword': hsl2keyword,
  'hsv2rgb': hsv2rgb,
  'hsv2hsl': hsv2hsl,
  'hsv2hwb': hsv2hwb,
  'hsv2cmyk': hsv2cmyk,
  'hsv2keyword': hsv2keyword,
  'hwb2rgb': hwb2rgb,
  'hwb2hsl': hwb2hsl,
  'hwb2hsv': hwb2hsv,
  'hwb2cmyk': hwb2cmyk,
  'hwb2keyword': hwb2keyword,
  'cmyk2rgb': cmyk2rgb,
  'cmyk2hsl': cmyk2hsl,
  'cmyk2hsv': cmyk2hsv,
  'cmyk2hwb': cmyk2hwb,
  'cmyk2keyword': cmyk2keyword,
  'keyword2rgb': keyword2rgb,
  'keyword2hsl': keyword2hsl,
  'keyword2hsv': keyword2hsv,
  'keyword2hwb': keyword2hwb,
  'keyword2cmyk': keyword2cmyk,
  'keyword2lab': keyword2lab,
  'keyword2xyz': keyword2xyz,
  'xyz2rgb': xyz2rgb,
  'xyz2lab': xyz2lab,
  'xyz2lch': xyz2lch,
  'lab2xyz': lab2xyz,
  'lab2rgb': lab2rgb,
  'lab2lch': lab2lch,
  'lch2lab': lch2lab,
  'lch2xyz': lch2xyz,
  'lch2rgb': lch2rgb,
};

/// `array[i]` with JS semantics for numbers (`undefined` -> `NaN`).
double _at(List<num> list, int i) =>
    i < list.length ? list[i].toDouble() : double.nan;

/// JS `x || 0` for a number.
double _or0(double x) => jsTruthy(x) ? x : 0;

List<num> rgb2hsl(List<num> rgb) {
  final double r = _at(rgb, 0) / 255,
      g = _at(rgb, 1) / 255,
      b = _at(rgb, 2) / 255,
      min = math.min(r, math.min(g, b)),
      max = math.max(r, math.max(g, b)),
      delta = max - min;
  // PORT NOTE: `h` starts as NaN (JS `undefined`, which only survives when a
  // channel is NaN and then yields NaN in `h * 60`).
  double h = double.nan, s, l;

  if (max == min) {
    h = 0;
  } else if (r == max) {
    h = (g - b) / delta;
  } else if (g == max) {
    h = 2 + (b - r) / delta;
  } else if (b == max) {
    h = 4 + (r - g) / delta;
  }

  h = math.min(h * 60, 360);

  if (h < 0) {
    h += 360;
  }

  l = (min + max) / 2;

  if (max == min) {
    s = 0;
  } else if (l <= 0.5) {
    s = delta / (max + min);
  } else {
    s = delta / (2 - max - min);
  }

  return <num>[h, s * 100, l * 100];
}

List<num> rgb2hsv(List<num> rgb) {
  final double r = _at(rgb, 0),
      g = _at(rgb, 1),
      b = _at(rgb, 2),
      min = math.min(r, math.min(g, b)),
      max = math.max(r, math.max(g, b)),
      delta = max - min;
  double h = double.nan, s, v;

  if (max == 0) {
    s = 0;
  } else {
    s = (delta / max * 1000) / 10;
  }

  if (max == min) {
    h = 0;
  } else if (r == max) {
    h = (g - b) / delta;
  } else if (g == max) {
    h = 2 + (b - r) / delta;
  } else if (b == max) {
    h = 4 + (r - g) / delta;
  }

  h = math.min(h * 60, 360);

  if (h < 0) {
    h += 360;
  }

  v = ((max / 255) * 1000) / 10;

  return <num>[h, s, v];
}

List<num> rgb2hwb(List<num> rgb) {
  final double r = _at(rgb, 0), g = _at(rgb, 1);
  double b = _at(rgb, 2);
  final num h = rgb2hsl(rgb)[0];
  final double w = 1 / 255 * math.min(r, math.min(g, b));
  b = 1 - 1 / 255 * math.max(r, math.max(g, b));

  return <num>[h, w * 100, b * 100];
}

List<num> rgb2cmyk(List<num> rgb) {
  final double r = _at(rgb, 0) / 255,
      g = _at(rgb, 1) / 255,
      b = _at(rgb, 2) / 255;
  double c, m, y, k;

  k = math.min(1 - r, math.min(1 - g, 1 - b));
  c = _or0((1 - r - k) / (1 - k));
  m = _or0((1 - g - k) / (1 - k));
  y = _or0((1 - b - k) / (1 - k));
  return <num>[c * 100, m * 100, y * 100, k * 100];
}

String? rgb2keyword(List<num> rgb) {
  return reverseKeywords[_jsonStringify(rgb)];
}

/// JS `JSON.stringify(array)` for an array of numbers.
String _jsonStringify(List<num> list) {
  return '[${list.map((num n) => n.isFinite ? jsNumToString(n) : 'null').join(',')}]';
}

List<num> rgb2xyz(List<num> rgb) {
  double r = _at(rgb, 0) / 255, g = _at(rgb, 1) / 255, b = _at(rgb, 2) / 255;

  // assume sRGB
  r = r > 0.04045
      ? math.pow(((r + 0.055) / 1.055), 2.4).toDouble()
      : (r / 12.92);
  g = g > 0.04045
      ? math.pow(((g + 0.055) / 1.055), 2.4).toDouble()
      : (g / 12.92);
  b = b > 0.04045
      ? math.pow(((b + 0.055) / 1.055), 2.4).toDouble()
      : (b / 12.92);

  final double x = (r * 0.4124) + (g * 0.3576) + (b * 0.1805);
  final double y = (r * 0.2126) + (g * 0.7152) + (b * 0.0722);
  final double z = (r * 0.0193) + (g * 0.1192) + (b * 0.9505);

  return <num>[x * 100, y * 100, z * 100];
}

List<num> rgb2lab(List<num> rgb) {
  final List<num> xyz = rgb2xyz(rgb);
  double x = xyz[0].toDouble(), y = xyz[1].toDouble(), z = xyz[2].toDouble();
  double l, a, b;

  x /= 95.047;
  y /= 100;
  z /= 108.883;

  x = x > 0.008856 ? math.pow(x, 1 / 3).toDouble() : (7.787 * x) + (16 / 116);
  y = y > 0.008856 ? math.pow(y, 1 / 3).toDouble() : (7.787 * y) + (16 / 116);
  z = z > 0.008856 ? math.pow(z, 1 / 3).toDouble() : (7.787 * z) + (16 / 116);

  l = (116 * y) - 16;
  a = 500 * (x - y);
  b = 200 * (y - z);

  return <num>[l, a, b];
}

List<num> rgb2lch(List<num> args) {
  return lab2lch(rgb2lab(args));
}

List<num> hsl2rgb(List<num> hsl) {
  final double h = _at(hsl, 0) / 360,
      s = _at(hsl, 1) / 100,
      l = _at(hsl, 2) / 100;
  double t1, t2, t3, val;
  List<num> rgb;

  if (s == 0) {
    val = l * 255;
    return <num>[val, val, val];
  }

  if (l < 0.5) {
    t2 = l * (1 + s);
  } else {
    t2 = l + s - l * s;
  }
  t1 = 2 * l - t2;

  rgb = <num>[0, 0, 0];
  for (var i = 0; i < 3; i++) {
    t3 = h + 1 / 3 * -(i - 1);
    if (t3 < 0) t3++;
    if (t3 > 1) t3--;

    if (6 * t3 < 1) {
      val = t1 + (t2 - t1) * 6 * t3;
    } else if (2 * t3 < 1) {
      val = t2;
    } else if (3 * t3 < 2) {
      val = t1 + (t2 - t1) * (2 / 3 - t3) * 6;
    } else {
      val = t1;
    }

    rgb[i] = val * 255;
  }

  return rgb;
}

List<num> hsl2hsv(List<num> hsl) {
  final double h = _at(hsl, 0);
  double s = _at(hsl, 1) / 100, l = _at(hsl, 2) / 100;
  double sv, v;

  if (l == 0) {
    // no need to do calc on black
    // also avoids divide by 0 error
    return <num>[0, 0, 0];
  }

  l *= 2;
  s *= (l <= 1) ? l : 2 - l;
  v = (l + s) / 2;
  sv = (2 * s) / (l + s);
  return <num>[h, sv * 100, v * 100];
}

List<num> hsl2hwb(List<num> args) {
  return rgb2hwb(hsl2rgb(args));
}

List<num> hsl2cmyk(List<num> args) {
  return rgb2cmyk(hsl2rgb(args));
}

String? hsl2keyword(List<num> args) {
  return rgb2keyword(hsl2rgb(args));
}

/// PORT NOTE: returns `null` (JS `undefined`) when no `switch` case matches
/// (negative or NaN hue).
List<num>? hsv2rgb(List<num> hsv) {
  final double h = _at(hsv, 0) / 60, s = _at(hsv, 1) / 100;
  double v = _at(hsv, 2) / 100;
  final double hi = jsMod(h.floorToDouble(), 6);

  final double f = h - h.floorToDouble(),
      p = 255 * v * (1 - s),
      q = 255 * v * (1 - (s * f)),
      t = 255 * v * (1 - (s * (1 - f)));
  v = 255 * v;

  switch (_intOrNull(hi)) {
    case 0:
      return <num>[v, t, p];
    case 1:
      return <num>[q, v, p];
    case 2:
      return <num>[p, v, t];
    case 3:
      return <num>[p, q, v];
    case 4:
      return <num>[t, p, v];
    case 5:
      return <num>[v, p, q];
  }
  return null;
}

/// The integer value of [d] when it is integral (JS `switch` strict
/// equality against integer cases), `null` otherwise.
int? _intOrNull(double d) =>
    d.isFinite && d == d.truncateToDouble() ? d.toInt() : null;

List<num> hsv2hsl(List<num> hsv) {
  final double h = _at(hsv, 0), s = _at(hsv, 1) / 100, v = _at(hsv, 2) / 100;
  double sl, l;

  l = (2 - s) * v;
  sl = s * v;
  sl /= (l <= 1) ? l : 2 - l;
  sl = _or0(sl);
  l /= 2;
  return <num>[h, sl * 100, l * 100];
}

List<num> hsv2hwb(List<num> args) {
  return rgb2hwb(hsv2rgb(args)!);
}

List<num> hsv2cmyk(List<num> args) {
  return rgb2cmyk(hsv2rgb(args)!);
}

String? hsv2keyword(List<num> args) {
  return rgb2keyword(hsv2rgb(args)!);
}

// http://dev.w3.org/csswg/css-color/#hwb-to-rgb
List<num> hwb2rgb(List<num> hwb) {
  final double h = _at(hwb, 0) / 360;
  double wh = _at(hwb, 1) / 100, bl = _at(hwb, 2) / 100;
  final double ratio = wh + bl;
  double i, v, f, n;
  double r, g, b;

  // wh + bl cant be > 1
  if (ratio > 1) {
    wh /= ratio;
    bl /= ratio;
  }

  i = (6 * h).floorToDouble();
  v = 1 - bl;
  f = 6 * h - i;
  if ((_toInt32(i) & 0x01) != 0) {
    f = 1 - f;
  }
  n = wh + f * (v - wh); // linear interpolation

  switch (_intOrNull(i)) {
    case 1:
      r = n;
      g = v;
      b = wh;
    case 2:
      r = wh;
      g = v;
      b = n;
    case 3:
      r = wh;
      g = n;
      b = v;
    case 4:
      r = n;
      g = wh;
      b = v;
    case 5:
      r = v;
      g = wh;
      b = n;
    // default:
    // case 6:
    // case 0:
    default:
      r = v;
      g = n;
      b = wh;
  }

  return <num>[r * 255, g * 255, b * 255];
}

/// JS `ToInt32` (used by the bitwise operators).
int _toInt32(double d) {
  if (!d.isFinite) return 0;
  return d.truncate().toSigned(32);
}

List<num> hwb2hsl(List<num> args) {
  return rgb2hsl(hwb2rgb(args));
}

List<num> hwb2hsv(List<num> args) {
  return rgb2hsv(hwb2rgb(args));
}

List<num> hwb2cmyk(List<num> args) {
  return rgb2cmyk(hwb2rgb(args));
}

String? hwb2keyword(List<num> args) {
  return rgb2keyword(hwb2rgb(args));
}

List<num> cmyk2rgb(List<num> cmyk) {
  final double c = _at(cmyk, 0) / 100,
      m = _at(cmyk, 1) / 100,
      y = _at(cmyk, 2) / 100,
      k = _at(cmyk, 3) / 100;
  double r, g, b;

  r = 1 - math.min(1, c * (1 - k) + k);
  g = 1 - math.min(1, m * (1 - k) + k);
  b = 1 - math.min(1, y * (1 - k) + k);
  return <num>[r * 255, g * 255, b * 255];
}

List<num> cmyk2hsl(List<num> args) {
  return rgb2hsl(cmyk2rgb(args));
}

List<num> cmyk2hsv(List<num> args) {
  return rgb2hsv(cmyk2rgb(args));
}

List<num> cmyk2hwb(List<num> args) {
  return rgb2hwb(cmyk2rgb(args));
}

String? cmyk2keyword(List<num> args) {
  return rgb2keyword(cmyk2rgb(args));
}

List<num> xyz2rgb(List<num> xyz) {
  final double x = _at(xyz, 0) / 100,
      y = _at(xyz, 1) / 100,
      z = _at(xyz, 2) / 100;
  double r, g, b;

  r = (x * 3.2406) + (y * -1.5372) + (z * -0.4986);
  g = (x * -0.9689) + (y * 1.8758) + (z * 0.0415);
  b = (x * 0.0557) + (y * -0.2040) + (z * 1.0570);

  // assume sRGB
  r = r > 0.0031308
      ? ((1.055 * math.pow(r, 1.0 / 2.4).toDouble()) - 0.055)
      : r = (r * 12.92);

  g = g > 0.0031308
      ? ((1.055 * math.pow(g, 1.0 / 2.4).toDouble()) - 0.055)
      : g = (g * 12.92);

  b = b > 0.0031308
      ? ((1.055 * math.pow(b, 1.0 / 2.4).toDouble()) - 0.055)
      : b = (b * 12.92);

  r = math.min(math.max(0, r), 1);
  g = math.min(math.max(0, g), 1);
  b = math.min(math.max(0, b), 1);

  return <num>[r * 255, g * 255, b * 255];
}

List<num> xyz2lab(List<num> xyz) {
  double x = _at(xyz, 0), y = _at(xyz, 1), z = _at(xyz, 2);
  double l, a, b;

  x /= 95.047;
  y /= 100;
  z /= 108.883;

  x = x > 0.008856 ? math.pow(x, 1 / 3).toDouble() : (7.787 * x) + (16 / 116);
  y = y > 0.008856 ? math.pow(y, 1 / 3).toDouble() : (7.787 * y) + (16 / 116);
  z = z > 0.008856 ? math.pow(z, 1 / 3).toDouble() : (7.787 * z) + (16 / 116);

  l = (116 * y) - 16;
  a = 500 * (x - y);
  b = 200 * (y - z);

  return <num>[l, a, b];
}

List<num> xyz2lch(List<num> args) {
  return lab2lch(xyz2lab(args));
}

List<num> lab2xyz(List<num> lab) {
  final double l = _at(lab, 0), a = _at(lab, 1), b = _at(lab, 2);
  // PORT NOTE: in the JS `x` and `z` are read before being assigned
  // (`undefined / 95.047` is NaN, so the comparisons below are always false
  // and the second branch is always taken). Starting them at NaN keeps that
  // behaviour.
  double x = double.nan, y, z = double.nan, y2;

  if (l <= 8) {
    y = (l * 100) / 903.3;
    y2 = (7.787 * (y / 100)) + (16 / 116);
  } else {
    y = 100 * math.pow((l + 16) / 116, 3).toDouble();
    y2 = math.pow(y / 100, 1 / 3).toDouble();
  }

  x = x / 95.047 <= 0.008856
      ? x = (95.047 * ((a / 500) + y2 - (16 / 116))) / 7.787
      : 95.047 * math.pow((a / 500) + y2, 3).toDouble();

  z = z / 108.883 <= 0.008859
      ? z = (108.883 * (y2 - (b / 200) - (16 / 116))) / 7.787
      : 108.883 * math.pow(y2 - (b / 200), 3).toDouble();

  return <num>[x, y, z];
}

List<num> lab2lch(List<num> lab) {
  final double a = _at(lab, 1), b = _at(lab, 2);
  final num l = lab.isNotEmpty ? lab[0] : double.nan;
  double hr, h, c;

  hr = math.atan2(b, a);
  h = hr * 360 / 2 / math.pi;
  if (h < 0) {
    h += 360;
  }
  c = math.sqrt(a * a + b * b);
  return <num>[l, c, h];
}

List<num> lab2rgb(List<num> args) {
  return xyz2rgb(lab2xyz(args));
}

List<num> lch2lab(List<num> lch) {
  final double c = _at(lch, 1), h = _at(lch, 2);
  final num l = lch.isNotEmpty ? lch[0] : double.nan;
  double a, b, hr;

  hr = h / 360 * 2 * math.pi;
  a = c * math.cos(hr);
  b = c * math.sin(hr);
  return <num>[l, a, b];
}

List<num> lch2xyz(List<num> args) {
  return lab2xyz(lch2lab(args));
}

List<num> lch2rgb(List<num> args) {
  return lab2rgb(lch2lab(args));
}

/// PORT NOTE: returns a copy of the `cssKeywords` entry (see file header);
/// `null` (JS `undefined`) for unknown keywords.
List<num>? keyword2rgb(String keyword) {
  final List<int>? rgb = cssKeywords[keyword];
  return rgb == null ? null : List<num>.of(rgb);
}

// PORT NOTE: for an unknown keyword the JS throws a TypeError
// (`rgb2hsl(undefined)`); the `!` below throws as well.
List<num> keyword2hsl(String args) {
  return rgb2hsl(keyword2rgb(args)!);
}

List<num> keyword2hsv(String args) {
  return rgb2hsv(keyword2rgb(args)!);
}

List<num> keyword2hwb(String args) {
  return rgb2hwb(keyword2rgb(args)!);
}

List<num> keyword2cmyk(String args) {
  return rgb2cmyk(keyword2rgb(args)!);
}

List<num> keyword2lab(String args) {
  return rgb2lab(keyword2rgb(args)!);
}

List<num> keyword2xyz(String args) {
  return rgb2xyz(keyword2rgb(args)!);
}

/// Reverse of [cssKeywords], keyed by `JSON.stringify(rgb)`
/// (`'[255,0,0]'`). Later keywords overwrite earlier ones with the same value
/// (`aqua`/`cyan` -> `cyan`), as in the JS `for...in` loop.
final Map<String, String> reverseKeywords = () {
  final Map<String, String> reverse = <String, String>{};
  for (final String key in cssKeywords.keys) {
    reverse[_jsonStringify(cssKeywords[key]!)] = key;
  }
  return reverse;
}();

const Map<String, List<int>> cssKeywords = <String, List<int>>{
  'aliceblue': <int>[240, 248, 255],
  'antiquewhite': <int>[250, 235, 215],
  'aqua': <int>[0, 255, 255],
  'aquamarine': <int>[127, 255, 212],
  'azure': <int>[240, 255, 255],
  'beige': <int>[245, 245, 220],
  'bisque': <int>[255, 228, 196],
  'black': <int>[0, 0, 0],
  'blanchedalmond': <int>[255, 235, 205],
  'blue': <int>[0, 0, 255],
  'blueviolet': <int>[138, 43, 226],
  'brown': <int>[165, 42, 42],
  'burlywood': <int>[222, 184, 135],
  'cadetblue': <int>[95, 158, 160],
  'chartreuse': <int>[127, 255, 0],
  'chocolate': <int>[210, 105, 30],
  'coral': <int>[255, 127, 80],
  'cornflowerblue': <int>[100, 149, 237],
  'cornsilk': <int>[255, 248, 220],
  'crimson': <int>[220, 20, 60],
  'cyan': <int>[0, 255, 255],
  'darkblue': <int>[0, 0, 139],
  'darkcyan': <int>[0, 139, 139],
  'darkgoldenrod': <int>[184, 134, 11],
  'darkgray': <int>[169, 169, 169],
  'darkgreen': <int>[0, 100, 0],
  'darkgrey': <int>[169, 169, 169],
  'darkkhaki': <int>[189, 183, 107],
  'darkmagenta': <int>[139, 0, 139],
  'darkolivegreen': <int>[85, 107, 47],
  'darkorange': <int>[255, 140, 0],
  'darkorchid': <int>[153, 50, 204],
  'darkred': <int>[139, 0, 0],
  'darksalmon': <int>[233, 150, 122],
  'darkseagreen': <int>[143, 188, 143],
  'darkslateblue': <int>[72, 61, 139],
  'darkslategray': <int>[47, 79, 79],
  'darkslategrey': <int>[47, 79, 79],
  'darkturquoise': <int>[0, 206, 209],
  'darkviolet': <int>[148, 0, 211],
  'deeppink': <int>[255, 20, 147],
  'deepskyblue': <int>[0, 191, 255],
  'dimgray': <int>[105, 105, 105],
  'dimgrey': <int>[105, 105, 105],
  'dodgerblue': <int>[30, 144, 255],
  'firebrick': <int>[178, 34, 34],
  'floralwhite': <int>[255, 250, 240],
  'forestgreen': <int>[34, 139, 34],
  'fuchsia': <int>[255, 0, 255],
  'gainsboro': <int>[220, 220, 220],
  'ghostwhite': <int>[248, 248, 255],
  'gold': <int>[255, 215, 0],
  'goldenrod': <int>[218, 165, 32],
  'gray': <int>[128, 128, 128],
  'green': <int>[0, 128, 0],
  'greenyellow': <int>[173, 255, 47],
  'grey': <int>[128, 128, 128],
  'honeydew': <int>[240, 255, 240],
  'hotpink': <int>[255, 105, 180],
  'indianred': <int>[205, 92, 92],
  'indigo': <int>[75, 0, 130],
  'ivory': <int>[255, 255, 240],
  'khaki': <int>[240, 230, 140],
  'lavender': <int>[230, 230, 250],
  'lavenderblush': <int>[255, 240, 245],
  'lawngreen': <int>[124, 252, 0],
  'lemonchiffon': <int>[255, 250, 205],
  'lightblue': <int>[173, 216, 230],
  'lightcoral': <int>[240, 128, 128],
  'lightcyan': <int>[224, 255, 255],
  'lightgoldenrodyellow': <int>[250, 250, 210],
  'lightgray': <int>[211, 211, 211],
  'lightgreen': <int>[144, 238, 144],
  'lightgrey': <int>[211, 211, 211],
  'lightpink': <int>[255, 182, 193],
  'lightsalmon': <int>[255, 160, 122],
  'lightseagreen': <int>[32, 178, 170],
  'lightskyblue': <int>[135, 206, 250],
  'lightslategray': <int>[119, 136, 153],
  'lightslategrey': <int>[119, 136, 153],
  'lightsteelblue': <int>[176, 196, 222],
  'lightyellow': <int>[255, 255, 224],
  'lime': <int>[0, 255, 0],
  'limegreen': <int>[50, 205, 50],
  'linen': <int>[250, 240, 230],
  'magenta': <int>[255, 0, 255],
  'maroon': <int>[128, 0, 0],
  'mediumaquamarine': <int>[102, 205, 170],
  'mediumblue': <int>[0, 0, 205],
  'mediumorchid': <int>[186, 85, 211],
  'mediumpurple': <int>[147, 112, 219],
  'mediumseagreen': <int>[60, 179, 113],
  'mediumslateblue': <int>[123, 104, 238],
  'mediumspringgreen': <int>[0, 250, 154],
  'mediumturquoise': <int>[72, 209, 204],
  'mediumvioletred': <int>[199, 21, 133],
  'midnightblue': <int>[25, 25, 112],
  'mintcream': <int>[245, 255, 250],
  'mistyrose': <int>[255, 228, 225],
  'moccasin': <int>[255, 228, 181],
  'navajowhite': <int>[255, 222, 173],
  'navy': <int>[0, 0, 128],
  'oldlace': <int>[253, 245, 230],
  'olive': <int>[128, 128, 0],
  'olivedrab': <int>[107, 142, 35],
  'orange': <int>[255, 165, 0],
  'orangered': <int>[255, 69, 0],
  'orchid': <int>[218, 112, 214],
  'palegoldenrod': <int>[238, 232, 170],
  'palegreen': <int>[152, 251, 152],
  'paleturquoise': <int>[175, 238, 238],
  'palevioletred': <int>[219, 112, 147],
  'papayawhip': <int>[255, 239, 213],
  'peachpuff': <int>[255, 218, 185],
  'peru': <int>[205, 133, 63],
  'pink': <int>[255, 192, 203],
  'plum': <int>[221, 160, 221],
  'powderblue': <int>[176, 224, 230],
  'purple': <int>[128, 0, 128],
  'rebeccapurple': <int>[102, 51, 153],
  'red': <int>[255, 0, 0],
  'rosybrown': <int>[188, 143, 143],
  'royalblue': <int>[65, 105, 225],
  'saddlebrown': <int>[139, 69, 19],
  'salmon': <int>[250, 128, 114],
  'sandybrown': <int>[244, 164, 96],
  'seagreen': <int>[46, 139, 87],
  'seashell': <int>[255, 245, 238],
  'sienna': <int>[160, 82, 45],
  'silver': <int>[192, 192, 192],
  'skyblue': <int>[135, 206, 235],
  'slateblue': <int>[106, 90, 205],
  'slategray': <int>[112, 128, 144],
  'slategrey': <int>[112, 128, 144],
  'snow': <int>[255, 250, 250],
  'springgreen': <int>[0, 255, 127],
  'steelblue': <int>[70, 130, 180],
  'tan': <int>[210, 180, 140],
  'teal': <int>[0, 128, 128],
  'thistle': <int>[216, 191, 216],
  'tomato': <int>[255, 99, 71],
  'turquoise': <int>[64, 224, 208],
  'violet': <int>[238, 130, 238],
  'wheat': <int>[245, 222, 179],
  'white': <int>[255, 255, 255],
  'whitesmoke': <int>[245, 245, 245],
  'yellow': <int>[255, 255, 0],
  'yellowgreen': <int>[154, 205, 50],
};
