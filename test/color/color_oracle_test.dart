// Replays the cases of color_oracle_data.dart (results computed by running
// the ORIGINAL chartjs-color / color-string / color-convert JS under node,
// see oracle/generate_oracle.js) on the Dart port and compares the results.
import 'dart:convert';

import 'package:chartjs_dart/src/color/color.dart';
import 'package:chartjs_dart/src/color/color_convert.dart';
import 'package:chartjs_dart/src/color/color_string.dart' as colorString;
import 'package:test/test.dart';

import 'color_oracle_data.dart';

Object? _decodeArg(Object? a) {
  if (a is Map && a.containsKey(r'$color')) {
    return Color(a[r'$color']);
  }
  return a;
}

Object? _arg(List<Object?> args, int i) => i < args.length ? args[i] : null;

Object? _applyOp(Color c, String name, List<Object?> args) {
  final a0 = _arg(args, 0), a1 = _arg(args, 1), a2 = _arg(args, 2);
  final a3 = _arg(args, 3), a4 = _arg(args, 4);
  switch (name) {
    case 'lighten':
      return c.lighten(a0 as num);
    case 'darken':
      return c.darken(a0 as num);
    case 'saturate':
      return c.saturate(a0 as num);
    case 'desaturate':
      return c.desaturate(a0 as num);
    case 'whiten':
      return c.whiten(a0 as num);
    case 'blacken':
      return c.blacken(a0 as num);
    case 'greyscale':
      return c.greyscale();
    case 'clearer':
      return c.clearer(a0 as num);
    case 'opaquer':
      return c.opaquer(a0 as num);
    case 'negate':
      return c.negate();
    case 'rotate':
      return c.rotate(a0 as num);
    case 'mix':
      return c.mix(a0 as Color, a1 as num?);
    case 'alpha':
      return c.alpha(a0);
    case 'red':
      return c.red(a0);
    case 'green':
      return c.green(a0);
    case 'blue':
      return c.blue(a0);
    case 'hue':
      return c.hue(a0);
    case 'saturation':
      return c.saturation(a0);
    case 'lightness':
      return c.lightness(a0);
    case 'saturationv':
      return c.saturationv(a0);
    case 'whiteness':
      return c.whiteness(a0);
    case 'blackness':
      return c.blackness(a0);
    case 'value':
      return c.value(a0);
    case 'cyan':
      return c.cyan(a0);
    case 'magenta':
      return c.magenta(a0);
    case 'yellow':
      return c.yellow(a0);
    case 'black':
      return c.black(a0);
    case 'rgb':
      return c.rgb(a0, a1, a2, a3, a4);
    case 'hsl':
      return c.hsl(a0, a1, a2, a3, a4);
    case 'hsv':
      return c.hsv(a0, a1, a2, a3, a4);
    case 'hwb':
      return c.hwb(a0, a1, a2, a3, a4);
    case 'cmyk':
      return c.cmyk(a0, a1, a2, a3, a4);
    case 'clone':
      return c.clone();
    case 'rgbArray':
      return c.rgbArray();
    case 'hslArray':
      return c.hslArray();
    case 'hsvArray':
      return c.hsvArray();
    case 'hwbArray':
      return c.hwbArray();
    case 'cmykArray':
      return c.cmykArray();
    case 'rgbaArray':
      return c.rgbaArray();
    case 'hslaArray':
      return c.hslaArray();
    case 'contrast':
      return c.contrast(a0 as Color);
    case 'level':
      return c.level(a0 as Color);
    case 'light':
      return c.light();
    case 'dark':
      return c.dark();
    case 'toJSON':
      return c.toJSON();
    case 'isValid':
      return c.isValid();
    case 'getValues':
      return c.getValues(a0 as String);
  }
  throw ArgumentError('unknown op $name');
}

Object? _safe(Object? Function() fn) {
  try {
    return fn();
  } catch (_) {
    return const _Throws();
  }
}

class _Throws {
  const _Throws();
  @override
  String toString() => 'throws';
}

Map<String, Object?> _snapshot(Color c) => <String, Object?>{
      'valid': c.valid,
      'values': c.values,
      'rgbString': _safe(() => c.rgbString()),
      'rgbaString': _safe(() => c.rgbaString()),
      'hexString': _safe(() => c.hexString()),
      'hslString': _safe(() => c.hslString()),
      'hslaString': _safe(() => c.hslaString()),
      'hwbString': _safe(() => c.hwbString()),
      'percentString': _safe(() => c.percentString()),
      'keyword': _safe(() => c.keyword()),
      'rgbNumber': _safe(() => c.rgbNumber()),
      'luminosity': _safe(() => c.luminosity()),
      'dark': _safe(() => c.dark()),
      'rgb': _safe(() => c.rgb()),
      'hsl': _safe(() => c.hsl()),
      'hsv': _safe(() => c.hsv()),
      'hwb': _safe(() => c.hwb()),
      'cmyk': _safe(() => c.cmyk()),
    };

bool _closeTo(num a, num e) {
  if (a == e) return true;
  final diff = (a - e).abs();
  return diff <= 1e-9 || diff <= 1e-12 * e.abs();
}

/// Compares a Dart value against the encoded JS value; returns a list of
/// mismatch descriptions.
void _compare(
    Object? actual, Object? expected, String path, List<String> errors) {
  if (expected is Map) {
    if (expected.containsKey(r'$undef')) {
      if (actual != null) errors.add('$path: expected undefined, got $actual');
      return;
    }
    if (expected.containsKey(r'$throws')) {
      if (actual is! _Throws)
        errors.add('$path: expected a throw, got $actual');
      return;
    }
    if (expected.containsKey(r'$num')) {
      final String s = expected[r'$num'] as String;
      final bool ok = actual is num &&
          (s == 'NaN'
              ? actual.isNaN
              : (s == 'Infinity'
                  ? actual == double.infinity
                  : actual == double.negativeInfinity));
      if (!ok) errors.add('$path: expected $s, got $actual');
      return;
    }
    if (expected.containsKey(r'$color')) {
      if (actual is! Color) {
        errors.add('$path: expected a Color, got $actual');
        return;
      }
      _compare(_snapshot(actual), expected[r'$color'], path, errors);
      return;
    }
    if (actual is! Map) {
      errors.add('$path: expected map $expected, got $actual');
      return;
    }
    final expectedKeys = expected.keys.toSet();
    final actualKeys = actual.keys.toSet();
    if (expectedKeys.length != actualKeys.length ||
        !expectedKeys.containsAll(actualKeys)) {
      errors.add('$path: keys $actualKeys != $expectedKeys');
      return;
    }
    for (final k in expected.keys) {
      _compare(actual[k], expected[k], '$path.$k', errors);
    }
    return;
  }
  if (expected is List) {
    if (actual is! List || actual.length != expected.length) {
      errors.add('$path: expected list $expected, got $actual');
      return;
    }
    for (var i = 0; i < expected.length; i++) {
      _compare(actual[i], expected[i], '$path[$i]', errors);
    }
    return;
  }
  if (expected is num) {
    if (actual is! num || !_closeTo(actual, expected)) {
      errors.add('$path: expected $expected, got $actual');
    }
    return;
  }
  if (actual != expected) {
    errors.add('$path: expected ${jsonEncode(expected)}, got $actual');
  }
}

List<num> _numList(Object? v) => List<num>.from(v as List);

Object? _callString(String fn, List<Object?> args) {
  final a0 = _arg(args, 0);
  final num? alpha = _arg(args, 1) as num?;
  switch (fn) {
    case 'getRgba':
      return colorString.getRgba(a0 as String);
    case 'getHsla':
      return colorString.getHsla(a0 as String);
    case 'getHwb':
      return colorString.getHwb(a0 as String);
    case 'getRgb':
      return colorString.getRgb(a0 as String);
    case 'getHsl':
      return colorString.getHsl(a0 as String);
    case 'getAlpha':
      return colorString.getAlpha(a0 as String);
    case 'hexString':
      return colorString.hexString(_numList(a0));
    case 'rgbString':
      return colorString.rgbString(_numList(a0), alpha);
    case 'rgbaString':
      return colorString.rgbaString(_numList(a0), alpha);
    case 'percentString':
      return colorString.percentString(_numList(a0), alpha);
    case 'percentaString':
      return colorString.percentaString(_numList(a0), alpha);
    case 'hslString':
      return colorString.hslString(_numList(a0), alpha);
    case 'hslaString':
      return colorString.hslaString(_numList(a0), alpha);
    case 'hwbString':
      return colorString.hwbString(_numList(a0), alpha);
    case 'keyword':
      return colorString.keyword(_numList(a0), alpha);
  }
  throw ArgumentError('unknown fn $fn');
}

void main() {
  final Map<String, dynamic> data =
      jsonDecode(oracleJson) as Map<String, dynamic>;

  group('Color (oracle: original chartjs-color JS)', () {
    final cases = data['colorCases'] as List;
    for (var n = 0; n < cases.length; n++) {
      final cs = cases[n] as Map<String, dynamic>;
      final ops = (cs['ops'] as List).cast<List>();
      final label = '#$n Color(${jsonEncode(cs['init'])})'
          '${ops.map((op) => '.${op[0]}(${op.skip(1).map(jsonEncode).join(', ')})').join()}';
      test(label, () {
        final c = Color(cs['init']);
        Object? ret;
        for (final op in ops) {
          final args = op.skip(1).map(_decodeArg).toList();
          ret = _applyOp(c, op[0] as String, args);
        }
        expect(cs['threw'], isFalse);
        final errors = <String>[];
        if (cs['ret'] == r'$this') {
          if (!identical(ret, c)) errors.add('ret: expected this, got $ret');
        } else {
          _compare(ret, cs['ret'], 'ret', errors);
        }
        _compare(_snapshot(c), cs['result'], 'result', errors);
        expect(errors, isEmpty);
      });
    }
  });

  group('colorString (oracle)', () {
    final cases = data['stringCases'] as List;
    for (var n = 0; n < cases.length; n++) {
      final cs = cases[n] as Map<String, dynamic>;
      final args = cs['args'] as List<Object?>;
      test('#$n ${cs['fn']}(${args.map(jsonEncode).join(', ')})', () {
        final errors = <String>[];
        _compare(_safe(() => _callString(cs['fn'] as String, args)),
            cs['result'], 'result', errors);
        expect(errors, isEmpty);
      });
    }
  });

  group('convert (oracle)', () {
    final cases = data['convCases'] as List;
    for (var n = 0; n < cases.length; n++) {
      final cs = cases[n] as Map<String, dynamic>;
      final name = '${cs['func']}${cs['raw'] == true ? 'Raw' : ''}';
      test('#$n convert.$name(${jsonEncode(cs['input'])})', () {
        final errors = <String>[];
        final fn = convert.fn(name)!;
        _compare(_safe(() => fn(cs['input'])), cs['result'], 'result', errors);
        expect(errors, isEmpty);
      });
    }
  });
}
