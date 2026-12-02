// Tests of `core_ticks.dart` (port of `src/core/core.ticks.js`).
//
// Chart.js 2.6.0 has no spec for core.ticks; the expected values are computed
// by running the ORIGINAL JS (core.helpers.js + core.ticks.js) IN THE TEST
// BROWSER (same JS engine, e.g. same `Math.pow`, as the dart2js build of
// the port), see test/ticks/oracle/generate_oracle.js. (Node's V8 computes
// `Math.pow(10, -4)` as 0.00009999999999999999, current Chrome as 0.0001, so a
// node-generated oracle would not match.)
@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:chartjs_dart/src/core/core_ticks.dart';
import 'package:test/test.dart';

import 'ticks/ticks_oracle_data.dart';

@JS('eval')
external JSString _jsEval(JSString code);

/// `undefined` marker of the oracle data.
const Object _undef = Object();

Object? _dec(Object? v) {
  if (v is Map) {
    if (v.containsKey(r'$undef')) return _undef;
    if (v.containsKey(r'$num')) {
      switch (v[r'$num']) {
        case 'NaN':
          return double.nan;
        case 'Infinity':
          return double.infinity;
        case '-Infinity':
          return double.negativeInfinity;
        case '-0':
          return -0.0;
      }
    }
    return <String, dynamic>{for (final e in v.entries) e.key as String: _dec(e.value)};
  }
  if (v is List) return v.map(_dec).toList();
  return v;
}

/// Dart `null` stands for JS `undefined`.
Object? _arg(Object? v) => identical(v, _undef) ? null : v;

Map<String, dynamic> _opts(Map v) =>
    <String, dynamic>{for (final e in v.entries) e.key as String: _arg(e.value)};

void _expectSameValues(List actual, List expected, String reason) {
  expect(actual.length, expected.length, reason: '$reason (length) $actual vs $expected');
  for (var i = 0; i < expected.length; i++) {
    final e = expected[i];
    final a = actual[i];
    if (e is num && e.isNaN) {
      expect(a is num && a.isNaN, isTrue, reason: '$reason [$i]');
    } else {
      expect(a, e, reason: '$reason [$i] $actual vs $expected');
    }
  }
}

void main() {
  final data = _dec(jsonDecode(_jsEval(ticksOracleJs.toJS).toDart)) as Map<String, dynamic>;

  group('Ticks.generators.linear', () {
    final cases = data['linearCases'] as List;
    for (var c = 0; c < cases.length; c++) {
      final tc = cases[c] as Map<String, dynamic>;
      test('case $c ${tc['opts']} ${tc['range']}', () {
        final ticks = Ticks.generators['linear']!(_opts(tc['opts'] as Map), _opts(tc['range'] as Map)) as List;
        _expectSameValues(ticks, tc['ticks'] as List, 'ticks');

        // Ticks.formatters.linear, used as an Array.prototype.map callback
        final labels = <String>[for (var i = 0; i < ticks.length; i++) Ticks.formatters.linear(ticks[i] as num, i, ticks)];
        expect(labels, tc['labels'], reason: 'labels');

        final reversed = ticks.reversed.toList();
        final labelsReversed = <String>[
          for (var i = 0; i < reversed.length; i++) Ticks.formatters.linear(reversed[i] as num, i, reversed)
        ];
        expect(labelsReversed, tc['labelsReversed'], reason: 'labels (reversed)');
      });
    }
  });

  group('Ticks.generators.logarithmic', () {
    final cases = data['logCases'] as List;
    for (var c = 0; c < cases.length; c++) {
      final tc = cases[c] as Map<String, dynamic>;
      test('case $c ${tc['opts']} ${tc['range']}', () {
        final ticks =
            Ticks.generators['logarithmic']!(_opts(tc['opts'] as Map), _opts(tc['range'] as Map)) as List;
        _expectSameValues(ticks, tc['ticks'] as List, 'ticks');

        final labels = <String>[
          for (var i = 0; i < ticks.length; i++) Ticks.formatters.logarithmic(ticks[i] as num, i, ticks)
        ];
        expect(labels, tc['labels'], reason: 'labels');

        final reversed = ticks.reversed.toList();
        final labelsReversed = <String>[
          for (var i = 0; i < reversed.length; i++) Ticks.formatters.logarithmic(reversed[i] as num, i, reversed)
        ];
        expect(labelsReversed, tc['labelsReversed'], reason: 'labels (reversed)');
      });
    }
  });

  group('Ticks.formatters', () {
    test('values', () {
      for (final c in data['valuesCases'] as List) {
        final tc = c as Map<String, dynamic>;
        final input = tc['input'];
        // PORT NOTE: Dart `null` stands for JS `undefined` (`'' + null` is
        // `'null'` in JS but cannot be represented).
        if (input == null) continue;
        expect(Ticks.formatters.values(_arg(input)), tc['output'], reason: 'values($input)');
      }
    });

    test('linear (direct calls)', () {
      for (final c in data['linearFormatCases'] as List) {
        final tc = c as Map<String, dynamic>;
        expect(Ticks.formatters.linear(tc['value'] as num, tc['index'] as int, tc['ticks'] as List), tc['output'],
            reason: 'linear(${tc['value']}, ${tc['index']}, ${tc['ticks']})');
      }
    });

    test('logarithmic (direct calls)', () {
      for (final c in data['logFormatCases'] as List) {
        final tc = c as Map<String, dynamic>;
        expect(
            Ticks.formatters.logarithmic(tc['value'] as num, tc['index'] as int, tc['ticks'] as List), tc['output'],
            reason: 'logarithmic(${tc['value']}, ${tc['index']}, ${tc['ticks']})');
      }
    });

    test('formatters are usable as function values (tear-offs)', () {
      final Function linear = Ticks.formatters.linear;
      final Function values = Ticks.formatters.values;
      expect(Function.apply(linear, [2.5, 1, <dynamic>[0, 2.5, 5]]), '2.5');
      expect(Function.apply(values, ['a']), 'a');
      expect(Function.apply(values, [3, 0, <dynamic>[]]), '3');
    });
  });
}
