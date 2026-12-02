// Helpers shared by the ported scale specs (test/specs/scale_*_test.dart).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

/// PORT NOTE: the JS specs build scales with a fake chart (`chart: {data: mockData}`).
/// `Scale.chart` is a [Chart] in Dart: a real chart without canvas is used
/// instead (`new Chart(null, {data})` stops right after setting `config`,
/// `data` and `options`, like in JS when the context can't be acquired; it
/// logs "Failed to create chart" in the console).
Chart fakeChart(Map<String, dynamic> data) {
  return Chart(null, <String, dynamic>{'data': data});
}

/// Jasmine `toBeCloseTo(expected, precision)`:
/// `Math.abs(expected - actual) < Math.pow(10, -precision) / 2`.
Matcher jasmineCloseTo(num expected, [num precision = 2]) {
  final delta = math.pow(10, -precision) / 2;
  return predicate((Object? actual) {
    return actual is num && (expected - actual).abs() < delta;
  }, 'close to $expected (precision $precision)');
}
