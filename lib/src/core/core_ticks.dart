// Port of Chart.js 2.6.0 `src/core/core.ticks.js`.

import 'dart:math' as math;

import '../js_compat.dart';
import 'core_helpers.dart' as helpers;

/// PORT NOTE: reads a numeric property of a range object (`{min, max,
/// minNotZero}`): a `Map` or a scale (any [helpers.PropertyBag]; the JS code
/// passes the scale itself as `dataRange`). The scales store JS `null` in
/// `min`/`max`/`minNotZero` until they are computed, so `null` reads as `0`
/// like in JS arithmetic (`1 - null === 1`, `Math.log10(null) === -Infinity`).
double _rangeValue(Object? range, String key) {
  Object? value;
  if (range is Map) {
    value = range[key];
  } else if (range is helpers.PropertyBag) {
    value = range.getProperty(key);
  }
  return _toNum(value, 0);
}

/// JS numeric coercion of an option value (`+value`), [ifNull] for `null`.
double _toNum(Object? value, [double ifNull = double.nan]) {
  if (value == null) {
    return ifNull;
  }
  if (value is num) {
    return value.toDouble();
  }
  return jsNumber(value);
}

/// JS `Number.prototype.toExponential()` (no argument: as many digits as
/// necessary to represent the value uniquely).
String _toExponential(num value) {
  final d = value.toDouble();
  if (d.isNaN) {
    return 'NaN';
  }
  if (d.isInfinite) {
    return d > 0 ? 'Infinity' : '-Infinity';
  }
  if (d == 0) {
    return '0e+0';
  }
  return d.toStringAsExponential();
}

/// Namespace to hold static tick generation functions
/// @namespace Chart.Ticks
///
/// PORT NOTE: `Chart.Ticks` is a namespace object in JS; here a class with
/// static members (`Ticks.generators['linear']!(...)`,
/// `Ticks.formatters.linear(...)`).
class Ticks {
  Ticks._();

  /// Namespace to hold generators for different types of ticks
  /// @namespace Chart.Ticks.generators
  ///
  /// PORT NOTE: a `Map` because `scale.time` adds the `time` generator.
  /// Every generator has the signature
  /// `List<dynamic> Function(Map<String, dynamic> generationOptions, Object dataRange)`.
  static final Map<String, Function> generators = <String, Function>{
    'linear': linearGenerator,
    'logarithmic': logarithmicGenerator,
  };

  /// Namespace to hold formatters for different types of ticks
  /// @namespace Chart.Ticks.formatters
  static const TickFormatters formatters = TickFormatters();

  /**
   * Interface for the options provided to the numeric tick generator
   * @interface INumericTickGenerationOptions
   */
  /**
   * The maximum number of ticks to display
   * @name INumericTickGenerationOptions#maxTicks
   * @type Number
   */
  /**
   * The distance between each tick.
   * @name INumericTickGenerationOptions#stepSize
   * @type Number
   * @optional
   */
  /**
   * Forced minimum for the ticks. If not specified, the minimum of the data range is used to calculate the tick minimum
   * @name INumericTickGenerationOptions#min
   * @type Number
   * @optional
   */
  /**
   * The maximum value of the ticks. If not specified, the maximum of the data range is used to calculate the tick maximum
   * @name INumericTickGenerationOptions#max
   * @type Number
   * @optional
   */

  /// Generate a set of linear ticks
  /// @method Chart.Ticks.generators.linear
  /// @param generationOptions {INumericTickGenerationOptions} the options used to generate the ticks
  /// @param dataRange {IRange} the range of the data
  /// @returns {Array<Number>} array of tick values
  static List<dynamic> linearGenerator(Map generationOptions, Object? dataRange) {
    final ticks = <dynamic>[];
    // To get a "nice" value for the tick spacing, we will use the appropriately named
    // "nice number" algorithm. See http://stackoverflow.com/questions/8506881/nice-label-algorithm-for-charts-with-minimum-ticks
    // for details.

    final dataMin = _rangeValue(dataRange, 'min');
    final dataMax = _rangeValue(dataRange, 'max');
    final Object? optStepSize = generationOptions['stepSize'];
    final Object? optMin = generationOptions['min'];
    final Object? optMax = generationOptions['max'];

    double spacing;
    if (jsTruthy(optStepSize) && _toNum(optStepSize) > 0) {
      spacing = _toNum(optStepSize);
    } else {
      final niceRange = helpers.niceNum(dataMax - dataMin, false);
      spacing = helpers.niceNum(niceRange / (_toNum(generationOptions['maxTicks']) - 1), true);
    }
    Object niceMin = (dataMin / spacing).floorToDouble() * spacing;
    Object niceMax = (dataMax / spacing).ceilToDouble() * spacing;

    // If min, max and stepSize is set and they make an evenly spaced scale use it.
    if (jsTruthy(optMin) && jsTruthy(optMax) && jsTruthy(optStepSize)) {
      // If very close to our whole number, use it.
      if (helpers.almostWhole(
          (_toNum(optMax) - _toNum(optMin)) / _toNum(optStepSize), spacing / 1000)) {
        niceMin = optMin!;
        niceMax = optMax!;
      }
    }

    final niceMinNum = _toNum(niceMin);
    var numSpaces = (_toNum(niceMax) - niceMinNum) / spacing;
    // If very close to our rounded value, use it.
    if (helpers.almostEquals(numSpaces, jsRound(numSpaces), spacing / 1000)) {
      numSpaces = jsRound(numSpaces);
    } else {
      numSpaces = numSpaces.ceilToDouble();
    }

    // Put the values into the ticks array
    ticks.add(optMin ?? niceMin);
    for (var j = 1; j < numSpaces; ++j) {
      ticks.add(niceMinNum + (j * spacing));
    }
    ticks.add(optMax ?? niceMax);

    return ticks;
  }

  /// Generate a set of logarithmic ticks
  /// @method Chart.Ticks.generators.logarithmic
  /// @param generationOptions {INumericTickGenerationOptions} the options used to generate the ticks
  /// @param dataRange {IRange} the range of the data
  /// @returns {Array<Number>} array of tick values
  static List<dynamic> logarithmicGenerator(Map generationOptions, Object? dataRange) {
    final ticks = <dynamic>[];
    const getValueOrDefault = helpers.getValueOrDefault;

    final dataMin = _rangeValue(dataRange, 'min');
    final dataMax = _rangeValue(dataRange, 'max');

    // Figure out what the max number of ticks we can support it is based on the size of
    // the axis area. For now, we say that the minimum tick spacing in pixels must be 50
    // We also limit the maximum number of ticks to 11 which gives a nice 10 squares on
    // the graph
    Object? tickVal = getValueOrDefault(generationOptions['min'],
        math.pow(10, helpers.log10(dataMin).floorToDouble()).toDouble());

    final endExp = helpers.log10(dataMax).floorToDouble();
    final endSignificand = (dataMax / math.pow(10, endExp)).ceilToDouble();
    double exp;
    double significand;

    if (helpers.strictEquals(tickVal, 0)) {
      final minNotZero = _rangeValue(dataRange, 'minNotZero');
      exp = helpers.log10(minNotZero).floorToDouble();
      significand = (minNotZero / math.pow(10, exp)).floorToDouble();

      ticks.add(tickVal);
      tickVal = significand * math.pow(10, exp);
    } else {
      final t = _toNum(tickVal);
      exp = helpers.log10(t).floorToDouble();
      significand = (t / math.pow(10, exp)).floorToDouble();
    }

    do {
      ticks.add(tickVal);

      ++significand;
      if (significand == 10) {
        significand = 1;
        ++exp;
      }

      tickVal = significand * math.pow(10, exp);
    } while (exp < endExp || (exp == endExp && significand < endSignificand));

    final lastTick = getValueOrDefault(generationOptions['max'], tickVal);
    ticks.add(lastTick);

    return ticks;
  }
}

/// Namespace to hold formatters for different types of ticks
/// @namespace Chart.Ticks.formatters
///
/// PORT NOTE: the formatters are instance methods of this const object so
/// that `Ticks.formatters.linear` can be used as a function value (tear-off),
/// e.g. as the `ticks.callback` option.
class TickFormatters {
  const TickFormatters();

  /// Formatter for value labels
  /// @method Chart.Ticks.formatters.values
  /// @param value the value to display
  /// @return {String|Array} the label to display
  ///
  /// PORT NOTE: [index] and [ticks] (passed by `Array.prototype.map`) are
  /// accepted and ignored, like in JS.
  Object values(Object? value, [Object? index, Object? ticks]) {
    // PORT NOTE: `'' + undefined` is `'undefined'` in JS; Dart `null` stands
    // for `undefined` here.
    return helpers.isArray(value) ? value! : (value == null ? 'undefined' : jsToString(value));
  }

  /// Formatter for linear numeric ticks
  /// @method Chart.Ticks.formatters.linear
  /// @param tickValue {Number} the value to be formatted
  /// @param index {Number} the position of the tickValue parameter in the ticks array
  /// @param ticks {Array<Number>} the list of ticks being converted
  /// @return {String} string representation of the tickValue parameter
  String linear(num tickValue, int index, List ticks) {
    // If we have lots of ticks, don't use the ones
    var delta = ticks.length > 3
        ? _toNum(helpers.valueAt(ticks, 2)) - _toNum(helpers.valueAt(ticks, 1))
        : _toNum(helpers.valueAt(ticks, 1)) - _toNum(helpers.valueAt(ticks, 0));

    // If we have a number like 2.5 as the delta, figure out how many decimal places we need
    if (delta.abs() > 1) {
      if (tickValue != tickValue.toDouble().floorToDouble()) {
        // not an integer
        delta = tickValue - tickValue.toDouble().floorToDouble();
      }
    }

    final logDelta = helpers.log10(delta.abs());
    var tickString = '';

    if (tickValue != 0) {
      var numDecimal = -1 * logDelta.floorToDouble();
      numDecimal = math.max(math.min(numDecimal, 20), 0); // toFixed has a max of 20 decimal places
      // PORT NOTE: `toFixed(NaN)` behaves as `toFixed(0)` in JS.
      tickString = jsToFixed(tickValue, numDecimal.isNaN ? 0 : numDecimal.toInt());
    } else {
      tickString = '0'; // never show decimal places for 0
    }

    return tickString;
  }

  /// Formatter for logarithmic ticks
  /// @method Chart.Ticks.formatters.logarithmic
  String logarithmic(num tickValue, int index, List ticks) {
    final remain = tickValue / (math.pow(10, helpers.log10(tickValue).floorToDouble()));

    if (tickValue == 0) {
      return '0';
    } else if (remain == 1 || remain == 2 || remain == 5 || index == 0 || index == ticks.length - 1) {
      return _toExponential(tickValue);
    }
    return '';
  }
}
