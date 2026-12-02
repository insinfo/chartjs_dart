// Port of color-convert/index.js (the version embedded in the Chart.js 2.6.0
// bundle, required by chartjs-color 2.1).
// Source: referencias/deps/color-convert-index.js
//
// PORT NOTE: in JS `convert` is a function (`convert()` returns a new
// `Converter`) carrying dynamic properties:
//   * `convert.rgb2hslRaw(...)`  -> raw conversion;
//   * `convert.rgb2hsl(...)` and `convert.rgb.hsl(...)` -> rounded conversion.
// In Dart `convert` is the singleton [ColorConvert]:
//   * `convert()` -> `Converter` (callable class);
//   * `convert['rgb2hsl']`, `convert['rgb2hslRaw']` (or [ColorConvert.fn])
//     -> [ConvertFunction];
//   * `convert['rgb']` (dynamic) / `convert.rgb` / [ColorConvert.space]
//     -> `Map<String, ConvertFunction>`, so `convert.rgb['hsl']!(values)`.
// PORT NOTE: JS accepts `convert.rgb.hsl(10, 20, 30)` (any number of
// arguments, gathered from `arguments`). Dart functions take up to five
// optional positional arguments; trailing `null`s count as "not passed".
// PORT NOTE: list arguments that are not `List<num>` (e.g. `List<dynamic>`)
// are copied into a `List<num>` (JS number coercion, `undefined` -> NaN)
// before being handed to the typed conversions.

import '../js_compat.dart';
import 'conversions.dart';

/// A color-convert function: `(arg)` where `arg` is an array (or a keyword
/// string), or `(a, b, c, ...)` with plain numbers.
typedef ConvertFunction = Object? Function(Object? arg,
    [Object? arg1, Object? arg2, Object? arg3, Object? arg4]);

/// JS `Array.prototype.slice.call(arguments)`: the given arguments, without
/// the trailing ones that were not passed (`null`).
List<Object?> _arguments(
    [Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) {
  final List<Object?> args = <Object?>[a0, a1, a2, a3, a4];
  while (args.isNotEmpty && args.last == null) {
    args.removeLast();
  }
  return args;
}

/// JS number coercion of an array element (`undefined` -> NaN).
num _toNum(Object? v) {
  if (v is num) return v;
  if (v == null) return double.nan;
  return jsNumber(v);
}

/// Calls `conversions[func](arg)`, adapting [arg] to the typed Dart
/// signature (see the PORT NOTE at the top of the file).
Object? _callConversion(String func, Object? arg) {
  final Function fn = conversions[func]!;
  Object? a = arg;
  if (a is List && a is! List<num>) {
    a = List<num>.of(a.map(_toNum));
  }
  return (fn as dynamic)(a);
}

/// The `convert` object of color-convert.
class ColorConvert {
  ColorConvert._() {
    final RegExp re = RegExp(r'(\w+)2(\w+)');
    for (final String func in conversions.keys) {
      // export Raw versions
      _props['${func}Raw'] = ((String func) {
        // accept array or plain args
        return (Object? arg,
            [Object? arg1, Object? arg2, Object? arg3, Object? arg4]) {
          if (arg is num) {
            arg = _arguments(arg, arg1, arg2, arg3, arg4);
          }
          return _callConversion(func, arg);
        };
      })(func);

      final RegExpMatch pair = re.firstMatch(func)!;
      final String from = pair[1]!, to = pair[2]!;

      // export rgb2hsl and ["rgb"]["hsl"]
      _props[from] = _props[from] ?? <String, ConvertFunction>{};

      final ConvertFunction rounded = ((String func) {
        return (Object? arg,
            [Object? arg1, Object? arg2, Object? arg3, Object? arg4]) {
          if (arg is num) {
            arg = _arguments(arg, arg1, arg2, arg3, arg4);
          }

          final Object? val = _callConversion(func, arg);
          if (val is String || val == null) {
            return val; // keyword
          }

          final List<num> list = val as List<num>;
          for (var i = 0; i < list.length; i++) {
            list[i] = jsRound(list[i]);
          }
          return list;
        };
      })(func);
      (_props[from] as Map<String, ConvertFunction>)[to] = rounded;
      _props[func] = rounded;
    }
  }

  /// The own properties of the JS `convert` function object.
  final Map<String, Object> _props = <String, Object>{};

  /// JS `convert()`: a new [Converter].
  Converter call() => Converter();

  /// JS `convert[name]`: a [ConvertFunction] (`'rgb2hsl'`, `'rgb2hslRaw'`)
  /// or a `Map<String, ConvertFunction>` (`'rgb'`, `'hsl'`, ...); `null` when
  /// there is no such property.
  dynamic operator [](String name) => _props[name];

  /// Typed access to `convert[func]` / `convert[func + 'Raw']`.
  ConvertFunction? fn(String name) {
    final Object? f = _props[name];
    return f is ConvertFunction ? f : null;
  }

  /// Typed access to `convert[from]` (`convert.space('rgb')!['hsl']!`).
  Map<String, ConvertFunction>? space(String from) {
    final Object? s = _props[from];
    return s is Map<String, ConvertFunction> ? s : null;
  }

  Map<String, ConvertFunction> get rgb => space('rgb')!;
  Map<String, ConvertFunction> get hsl => space('hsl')!;
  Map<String, ConvertFunction> get hsv => space('hsv')!;
  Map<String, ConvertFunction> get hwb => space('hwb')!;
  Map<String, ConvertFunction> get cmyk => space('cmyk')!;
  Map<String, ConvertFunction> get keyword => space('keyword')!;
  Map<String, ConvertFunction> get xyz => space('xyz')!;
  Map<String, ConvertFunction> get lab => space('lab')!;
  Map<String, ConvertFunction> get lch => space('lch')!;
}

/// The color-convert module export (`require('color-convert')`).
final ColorConvert convert = ColorConvert._();

/* Converter does lazy conversion and caching */
class Converter {
  Converter() : convs = <String, Object?>{};

  Map<String, Object?> convs;
  String? space;

  /* Either get the values for a space or
    set the values for a space, depending on args */
  dynamic routeSpace(String space, List<Object?> args) {
    Object? values = args.isEmpty ? null : args[0];
    if (values == null) {
      // color.rgb()
      return getValues(space);
    }
    // color.rgb(10, 10, 10)
    if (values is num) {
      values = List<Object?>.of(args);
    }

    return setValues(space, values);
  }

  /* Set the values for a space, invalidating cache */
  Converter setValues(String space, Object? values) {
    this.space = space;
    convs = <String, Object?>{};
    convs[space] = values;
    return this;
  }

  /* Get the values for a space. If there's already
    a conversion for the space, fetch it, otherwise
    compute it */
  Object? getValues(String space) {
    Object? vals = convs[space];
    if (!jsTruthy(vals)) {
      // PORT NOTE: the JS throws a TypeError when no space was set
      // (`convert[undefined]`); the `!` below throws as well.
      final String fspace = this.space!;
      final Object? from = convs[fspace];
      vals = convert.space(fspace)![space]!(from);

      convs[space] = vals;
    }
    return vals;
  }

  // ["rgb", "hsl", "hsv", "cmyk", "keyword"].forEach(...)
  dynamic rgb([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) =>
      routeSpace('rgb', _arguments(a0, a1, a2, a3, a4));
  dynamic hsl([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) =>
      routeSpace('hsl', _arguments(a0, a1, a2, a3, a4));
  dynamic hsv([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) =>
      routeSpace('hsv', _arguments(a0, a1, a2, a3, a4));
  dynamic cmyk([Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) =>
      routeSpace('cmyk', _arguments(a0, a1, a2, a3, a4));
  dynamic keyword(
          [Object? a0, Object? a1, Object? a2, Object? a3, Object? a4]) =>
      routeSpace('keyword', _arguments(a0, a1, a2, a3, a4));
}
