// Port of Chart.js 2.6.0 `src/scales/scale.time.js`.

/* global window: false */

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_scale.dart';
import '../core/core_scale_service.dart' as scaleService;
import '../core/core_ticks.dart';
import '../js_compat.dart';
import '../moment/moment.dart';

// PORT NOTE: `var moment = require('moment')` / `window.moment`: the Dart
// port of moment (`lib/src/moment/moment.dart`) is always available.

final Map<String, Map<String, dynamic>> _interval = <String, Map<String, dynamic>>{
  'millisecond': <String, dynamic>{
    'size': 1,
    'steps': <num>[1, 2, 5, 10, 20, 50, 100, 250, 500],
  },
  'second': <String, dynamic>{
    'size': 1000,
    'steps': <num>[1, 2, 5, 10, 30],
  },
  'minute': <String, dynamic>{
    'size': 60000,
    'steps': <num>[1, 2, 5, 10, 30],
  },
  'hour': <String, dynamic>{
    'size': 3600000,
    'steps': <num>[1, 2, 3, 6, 12],
  },
  'day': <String, dynamic>{
    'size': 86400000,
    'steps': <num>[1, 2, 5],
  },
  'week': <String, dynamic>{
    'size': 604800000,
    'maxStep': 4,
  },
  'month': <String, dynamic>{
    'size': 2.628e9,
    'maxStep': 3,
  },
  'quarter': <String, dynamic>{
    'size': 7.884e9,
    'maxStep': 4,
  },
  'year': <String, dynamic>{
    'size': 3.154e10,
    'maxStep': false,
  },
};

final Map<String, dynamic> _defaultConfig = <String, dynamic>{
  'position': 'bottom',

  'time': <String, dynamic>{
    'parser': false, // false == a pattern string from http://momentjs.com/docs/#/parsing/string-format/ or a custom callback that converts its argument to a moment
    'format': false, // DEPRECATED false == date objects, moment object, callback or a pattern string from http://momentjs.com/docs/#/parsing/string-format/
    'unit': false, // false == automatic or override with week, month, year, etc.
    'round': false, // none, or override with week, month, year, etc.
    'displayFormat': false, // DEPRECATED
    'isoWeekday': false, // override week start day - see http://momentjs.com/docs/#/get-set/iso-weekday/
    'minUnit': 'millisecond',

    // defaults to unit's corresponding unitFormat below or override using pattern string from http://momentjs.com/docs/#/displaying/format/
    'displayFormats': <String, dynamic>{
      'millisecond': 'h:mm:ss.SSS a', // 11:20:01.123 AM,
      'second': 'h:mm:ss a', // 11:20:01 AM
      'minute': 'h:mm:ss a', // 11:20:01 AM
      'hour': 'MMM D, hA', // Sept 4, 5PM
      'day': 'll', // Sep 4 2015
      'week': 'll', // Week 46, or maybe "[W]WW - YYYY" ?
      'month': 'MMM YYYY', // Sept 2015
      'quarter': '[Q]Q - YYYY', // Q3
      'year': 'YYYY', // 2015
    },
  },
  'ticks': <String, dynamic>{
    'autoSkip': false,
  },
};

/// JS `x.valueOf()` on a moment (or on a number, returned as is).
Object? _valueOf(Object? value) {
  if (value is Moment) {
    return value.valueOf();
  }
  if (value is num || value == null) {
    return value;
  }
  return (value as dynamic).valueOf();
}

/// PORT NOTE: JS `moment#startOf(timeOpts.round)` accepts any value; a
/// non-string unit (e.g. `round: true`) normalizes to `undefined`, which makes
/// `startOf` a no-op. `Moment.startOf` takes a `String?` in Dart.
String? _roundUnits(Object? round) => round is String ? round : null;

/// JS `m.isValid()` on a moment returned by `parseTime` (possibly by a user parser).
bool _isValid(Object? m) {
  if (m is Moment) {
    return m.isValid();
  }
  return jsTruthy((m as dynamic).isValid());
}

/// Helper function to parse time to a moment object
/// @param axis {TimeAxis} the time axis
/// @param label {Date|string|number|Moment} The thing to parse
/// @return {Moment} parsed time
dynamic _parseTime(TimeScale axis, Object? label) {
  final timeOpts = axis.options['time'] as Map;
  final parser = timeOpts['parser'];
  if (parser is String) {
    return moment(label, parser);
  }
  if (parser is Function) {
    return jsCall(parser, [label]);
  }
  if (label == null) {
    // PORT NOTE: `label.getMonth` throws a TypeError in JS for `undefined`/`null`.
    throw ArgumentError.value(label, 'label', "Cannot read property 'getMonth' of undefined");
  }
  if (label is DateTime || label is num) {
    // Date objects
    return moment(label);
  }
  if (label is Moment && label.isValid()) {
    // Moment support
    return label;
  }
  final format = timeOpts['format'];
  if (format is! String && format is Function) {
    // Custom parsing (return an instance of moment)
    web.console.warn('options.time.format is deprecated and replaced by options.time.parser.'.toJS);
    return jsCall(format, [label]);
  }
  // Moment format parsing
  return moment(label, format);
}

/// Figure out which is the best unit for the scale
/// @param minUnit {String} minimum unit to use
/// @param min {Number} scale minimum
/// @param max {Number} scale maximum
/// @return {String} the unit to use
String? _determineUnit(Object? minUnit, num min, num max, num maxTicks) {
  final units = _interval.keys.toList();
  String? unit;
  final numUnits = units.length;

  for (var i = units.indexOf(minUnit as String); i < numUnits; i++) {
    // PORT NOTE: JS reads `units[-1]` (undefined) for an unknown `minUnit` and
    // then throws a TypeError; here `units[-1]` throws a RangeError.
    unit = units[i];
    final unitDetails = _interval[unit]!;
    final steps = unitDetails['steps'] as List?;
    final Object? stepsValue =
        jsOr(steps != null ? helpers.valueAt(steps, steps.length - 1) : null, unitDetails['maxStep']);
    // PORT NOTE: `false * size` is 0 in JS.
    if (stepsValue == null ||
        ((max - min) / (unaryPlus(stepsValue) * (unitDetails['size'] as num))).ceilToDouble() <=
            maxTicks) {
      break;
    }
  }

  return unit;
}

/// Determines how we scale the unit
/// @param min {Number} the scale minimum
/// @param max {Number} the scale maximum
/// @param unit {String} the unit determined by the {@see determineUnit} method
/// @return {Number} the axis step size as a multiple of unit
num _determineStepSize(num min, num max, Object? unit, num maxTicks) {
  // Using our unit, figoure out what we need to scale as
  final unitDefinition = _interval[unit]!;
  final unitSizeInMilliSeconds = unitDefinition['size'] as num;
  var sizeInUnits = ((max - min) / unitSizeInMilliSeconds).ceilToDouble();
  num multiplier = 1;
  final range = max - min;

  final steps = unitDefinition['steps'] as List?;
  if (steps != null) {
    // Have an array of steps
    final numSteps = steps.length;
    for (var i = 0; i < numSteps && sizeInUnits > maxTicks; i++) {
      multiplier = steps[i] as num;
      sizeInUnits = (range / (unitSizeInMilliSeconds * multiplier)).ceilToDouble();
    }
  } else {
    while (sizeInUnits > maxTicks && maxTicks > 0) {
      ++multiplier;
      sizeInUnits = (range / (unitSizeInMilliSeconds * multiplier)).ceilToDouble();
    }
  }

  return multiplier;
}

/// Helper for generating axis labels.
/// @param options {ITimeGeneratorOptions} the options for generation
/// @param dataRange {IRange} the data range
/// @param niceRange {IRange} the pretty range to display
/// @return {Number[]} ticks
List<dynamic> _generateTicks(Map options, Map dataRange, Map niceRange) {
  final ticks = <dynamic>[];
  if (jsTruthy(options['maxTicks'])) {
    final stepSize = options['stepSize'];
    ticks.add(options['min'] ?? niceRange['min']);
    final cur = moment(niceRange['min']);
    while (cur.add(stepSize, options['unit']).valueOf() < unaryPlus(niceRange['max'])) {
      ticks.add(cur.valueOf());
    }
    final realMax = jsOr(options['max'], niceRange['max']);
    if (!helpers.strictEquals(ticks[ticks.length - 1], realMax)) {
      ticks.add(realMax);
    }
  }
  return ticks;
}

/// @function Chart.Ticks.generators.time
/// @param options {ITimeGeneratorOptions} the options for generation
/// @param dataRange {IRange} the data range
/// @return {Number[]} ticks
List<dynamic> _timeGenerator(Map options, Map dataRange) {
  Object? niceMin;
  dynamic niceMax;
  final isoWeekday = options['isoWeekday'];
  final unit = options['unit'] is String ? options['unit'] as String : null;
  // PORT NOTE: `moment#isoWeekday(undefined)` is the getter (returns a
  // number), exactly like in JS when `isoWeekday` is undefined.
  if (options['unit'] == 'week' && isoWeekday != false) {
    niceMin = _valueOf(moment(dataRange['min']).startOf('isoWeek').isoWeekday(isoWeekday));
    niceMax = moment(dataRange['max']).startOf('isoWeek').isoWeekday(isoWeekday);
    if (unaryPlus(dataRange['max']) - unaryPlus(_valueOf(niceMax)) > 0) {
      niceMax.add(1, 'week');
    }
    niceMax = _valueOf(niceMax);
  } else {
    niceMin = moment(dataRange['min']).startOf(unit).valueOf();
    niceMax = moment(dataRange['max']).startOf(unit);
    if (unaryPlus(dataRange['max']) - unaryPlus(_valueOf(niceMax)) > 0) {
      niceMax.add(1, options['unit']);
    }
    niceMax = _valueOf(niceMax);
  }
  return _generateTicks(options, dataRange, <String, dynamic>{
    'min': niceMin,
    'max': niceMax,
  });
}

/// JS `TimeScale` (registered as `'time'`).
class TimeScale extends Scale {
  TimeScale(Map<String, dynamic> configuration) : super(configuration);

  /// Data range as unix millisecond timestamps.
  num dataMin = 0;
  num dataMax = 0;

  /// JS `_parsedData`: `{labels: [timestamps], datasets: [[timestamps]]}`.
  Map<String, dynamic>? $parsedData;

  /// The moment display format of the ticks.
  Object? displayFormat;

  /// The tick timestamps (set by `convertTicksToLabels`).
  List<dynamic>? ticksAsTimestamps;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'dataMin':
        return dataMin;
      case 'dataMax':
        return dataMax;
      case '_parsedData':
        return $parsedData;
      case 'displayFormat':
        return displayFormat;
      case 'ticksAsTimestamps':
        return ticksAsTimestamps;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'dataMin':
        dataMin = value as num;
        break;
      case 'dataMax':
        dataMax = value as num;
        break;
      case '_parsedData':
        $parsedData = value as Map<String, dynamic>?;
        break;
      case 'displayFormat':
        displayFormat = value;
        break;
      case 'ticksAsTimestamps':
        ticksAsTimestamps = value as List<dynamic>?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void initialize([Map<String, dynamic>? configuration]) {
    // PORT NOTE: JS throws when `moment` could not be found; the Dart port of
    // moment is always available.
    super.initialize(configuration);
  }

  @override
  void determineDataLimits() {
    final me = this;
    final timeOpts = me.options['time'] as Map;

    // We store the data range as unix millisecond timestamps so dataMin and dataMax will always be integers.
    num dataMin = 9007199254740991; // Number.MAX_SAFE_INTEGER
    num dataMax = -9007199254740991; // Number.MIN_SAFE_INTEGER

    final chartData = me.chart.data;
    final parsedLabels = <dynamic>[];
    final parsedDatasets = <dynamic>[];
    final parsedData = <String, dynamic>{
      'labels': parsedLabels,
      'datasets': parsedDatasets,
    };

    num timestamp;

    final labels = chartData['labels'];
    if (labels is List) {
      for (var labelIndex = 0; labelIndex < labels.length; labelIndex++) {
        final labelMoment = _parseTime(me, labels[labelIndex]);

        if (_isValid(labelMoment)) {
          // We need to round the time
          if (jsTruthy(timeOpts['round'])) {
            labelMoment.startOf(_roundUnits(timeOpts['round']));
          }

          timestamp = _valueOf(labelMoment) as num;
          dataMin = math.min(timestamp, dataMin);
          dataMax = math.max(timestamp, dataMax);

          // Store this value for later
          setAt(parsedLabels, labelIndex, timestamp);
        }
      }
    }

    final datasets = chartData['datasets'];
    if (datasets is List) {
      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        final dataset = datasets[datasetIndex] as Map;
        final data = (dataset['data'] as List?) ?? const <dynamic>[];
        var timestamps = <dynamic>[];

        final first = helpers.valueAt(data, 0);
        if (jsTypeOf(first) == 'object' && first != null && me.chart.isDatasetVisible(datasetIndex)) {
          // We have potential point data, so we need to parse this
          for (var dataIndex = 0; dataIndex < data.length; dataIndex++) {
            final dataMoment = _parseTime(me, me.getRightValue(data[dataIndex]));

            if (_isValid(dataMoment)) {
              if (jsTruthy(timeOpts['round'])) {
                dataMoment.startOf(_roundUnits(timeOpts['round']));
              }

              timestamp = _valueOf(dataMoment) as num;
              dataMin = math.min(timestamp, dataMin);
              dataMax = math.max(timestamp, dataMax);
              setAt(timestamps, dataIndex, timestamp);
            }
          }
        } else {
          // We have no x coordinates, so use the ones from the labels
          timestamps = List<dynamic>.of(parsedLabels);
        }

        setAt(parsedDatasets, datasetIndex, timestamps);
      }
    }

    me.dataMin = dataMin;
    me.dataMax = dataMax;
    me.$parsedData = parsedData;
  }

  @override
  void buildTicks() {
    final me = this;
    final timeOpts = me.options['time'] as Map;

    Object? minTimestamp;
    Object? maxTimestamp;
    final dataMin = me.dataMin;
    final dataMax = me.dataMax;

    if (jsTruthy(timeOpts['min'])) {
      final minMoment = _parseTime(me, timeOpts['min']);
      if (jsTruthy(timeOpts['round'])) {
        // PORT NOTE: moment has no `round` method: this throws, like in JS.
        minMoment.round(timeOpts['round']);
      }
      minTimestamp = _valueOf(minMoment);
    }

    if (jsTruthy(timeOpts['max'])) {
      maxTimestamp = _valueOf(_parseTime(me, timeOpts['max']));
    }

    final minValue = unaryPlus(jsOr(minTimestamp, dataMin));
    final maxValue = unaryPlus(jsOr(maxTimestamp, dataMax));
    final maxTicks = me.getLabelCapacity(minValue);
    final Object? unit = jsTruthy(timeOpts['unit'])
        ? timeOpts['unit']
        : _determineUnit(timeOpts['minUnit'], minValue, maxValue, maxTicks);
    me.displayFormat = (timeOpts['displayFormats'] as Map)[unit];

    final Object? stepSize = jsTruthy(timeOpts['stepSize'])
        ? timeOpts['stepSize']
        : _determineStepSize(minValue, maxValue, unit, maxTicks);
    me.ticks = Ticks.generators['time']!(<String, dynamic>{
      'maxTicks': maxTicks,
      'min': minTimestamp,
      'max': maxTimestamp,
      'stepSize': stepSize,
      'unit': unit,
      'isoWeekday': timeOpts['isoWeekday'],
    }, <String, dynamic>{
      'min': dataMin,
      'max': dataMax,
    }) as List<dynamic>;

    // At this point, we need to update our max and min given the tick values since we have expanded the
    // range of the scale
    me.max = helpers.max(me.ticks);
    me.min = helpers.min(me.ticks);
  }

  // Get tooltip label
  @override
  dynamic getLabelForIndex(int index, int datasetIndex) {
    final me = this;
    final labels = me.chart.data['labels'] as List?;
    Object? label = labels != null && index < labels.length ? labels[index] : '';
    final dataset = (me.chart.data['datasets'] as List)[datasetIndex] as Map;
    final value = helpers.valueAt(dataset['data'] as List?, index);

    if (value != null && jsTypeOf(value) == 'object') {
      label = me.getRightValue(value);
    }

    // Format nicely
    final timeOpts = me.options['time'] as Map;
    if (jsTruthy(timeOpts['tooltipFormat'])) {
      label = _parseTime(me, label).format(timeOpts['tooltipFormat']);
    }

    return label;
  }

  // Function to format an individual tick mark
  dynamic tickFormatFunction(Moment tick, int index, List ticks) {
    final formattedTick = tick.format(displayFormat is String ? displayFormat as String : null);
    final tickOpts = options['ticks'] as Map;
    final callback = helpers.getValueOrDefault(tickOpts['callback'], tickOpts['userCallback']);

    if (jsTruthy(callback)) {
      return jsCall(callback, [formattedTick, index, ticks]);
    }
    return formattedTick;
  }

  @override
  void convertTicksToLabels() {
    final me = this;
    me.ticksAsTimestamps = me.ticks;
    final moments = me.ticks.map((tick) {
      return moment(tick);
    }).toList();
    final labels = <dynamic>[];
    for (var i = 0; i < moments.length; i++) {
      labels.add(me.tickFormatFunction(moments[i], i, moments));
    }
    me.ticks = labels;
  }

  num getPixelForOffset(Object? offset) {
    final me = this;
    final min = unaryPlus(me.min);
    final epochWidth = unaryPlus(me.max) - min;
    final decimal = jsTruthy(epochWidth) ? (unaryPlus(offset) - min) / epochWidth : 0;

    if (me.isHorizontal()) {
      final valueOffset = (me.width * decimal);
      return me.left + jsRound(valueOffset);
    }

    final heightOffset = (me.height * decimal);
    return me.top + jsRound(heightOffset);
  }

  /// PORT NOTE: returns `NaN` where JS returns `undefined` (value that can
  /// not be parsed).
  @override
  num getPixelForValue(Object? value, [int? index, int? datasetIndex, bool? includeOffset]) {
    final me = this;
    // PORT NOTE: JS distinguishes `offset === null` (not looked up) from an
    // `undefined` offset (hole in the parsed data); [hasOffset] tracks the former.
    Object? offset;
    var hasOffset = false;
    if (index != null && datasetIndex != null) {
      final datasets = me.$parsedData?['datasets'] as List?;
      offset = helpers.valueAt(helpers.valueAt(datasets, datasetIndex) as List?, index);
      hasOffset = true;
    }

    if (!hasOffset) {
      if (!jsTruthy(value) || value is! Moment) {
        // not already a moment object
        value = _parseTime(me, me.getRightValue(value));
      }

      if (value != null && _hasIsValid(value) && _isValid(value)) {
        offset = _valueOf(value);
        hasOffset = true;
      }
    }

    if (hasOffset) {
      return me.getPixelForOffset(offset);
    }
    return double.nan;
  }

  @override
  num getPixelForTick(int index, [bool? includeOffset]) {
    return getPixelForOffset(helpers.valueAt(ticksAsTimestamps, index));
  }

  @override
  dynamic getValueForPixel(num pixel) {
    final me = this;
    final innerDimension = me.isHorizontal() ? me.width : me.height;
    final offset = (pixel - (me.isHorizontal() ? me.left : me.top)) / innerDimension;
    final min = unaryPlus(me.min);
    return moment(min + (offset * (unaryPlus(me.max) - min)));
  }

  // Crude approximation of what the label width might be
  num getLabelWidth(Object? label) {
    final me = this;
    final ticks = me.options['ticks'] as Map;

    final tickLabelWidth = me.ctx!.measureText(textOf(label)).width;
    final cosRotation = math.cos(helpers.toRadians(unaryPlus(ticks['maxRotation'])));
    final sinRotation = math.sin(helpers.toRadians(unaryPlus(ticks['maxRotation'])));
    final tickFontSize = helpers.getValueOrDefault(
        ticks['fontSize'], (Chart.defaults['global'] as Map)['defaultFontSize']);
    return (tickLabelWidth * cosRotation) + (unaryPlus(tickFontSize) * sinRotation);
  }

  num getLabelCapacity(Object? exampleTime) {
    final me = this;

    me.displayFormat = ((me.options['time'] as Map)['displayFormats'] as Map)['millisecond']; // Pick the longest format for guestimation
    final exampleLabel = me.tickFormatFunction(moment(exampleTime), 0, const <dynamic>[]);
    final tickLabelWidth = me.getLabelWidth(exampleLabel);

    final innerWidth = me.isHorizontal() ? me.width : me.height;
    final labelCapacity = innerWidth / tickLabelWidth;
    return labelCapacity;
  }
}

/// JS `value.isValid` (truthy when the value has an `isValid` method).
bool _hasIsValid(Object? value) => value is Moment;

/// Registers the time scale and its ticks generator (module side effects of `scale.time.js`).
void initScaleTime() {
  Ticks.generators['time'] = _timeGenerator;
  scaleService.registerScaleType('time', TimeScale.new, _defaultConfig);
}
