// Port of Chart.js 2.6.0 `src/scales/scale.logarithmic.js`.

import 'dart:math' as math;

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_scale.dart';
import '../core/core_scale_service.dart' as scaleService;
import '../core/core_ticks.dart';
import '../js_compat.dart';
import 'scale_linear.dart' show stackKey;

final Map<String, dynamic> _defaultConfig = <String, dynamic>{
  'position': 'left',

  // label settings
  'ticks': <String, dynamic>{
    'callback': Ticks.formatters.logarithmic,
  },
};

/// JS `LogarithmicScale` (registered as `'logarithmic'`).
class LogarithmicScale extends Scale {
  LogarithmicScale(Map<String, dynamic> configuration) : super(configuration);

  /// Smallest non zero data value (JS `null` until computed).
  num? minNotZero;

  /// The numeric tick values (set by `convertTicksToLabels`).
  List<dynamic>? tickValues;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'minNotZero':
        return minNotZero;
      case 'tickValues':
        return tickValues;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'minNotZero':
        minNotZero = value as num?;
        break;
      case 'tickValues':
        tickValues = value as List<dynamic>?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void determineDataLimits() {
    final me = this;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;
    final chart = me.chart;
    final data = chart.data;
    final datasets = (data['datasets'] as List?) ?? const <dynamic>[];
    const getValueOrDefault = helpers.getValueOrDefault;
    final isHorizontal = me.isHorizontal();
    bool IDMatches(ChartMeta meta) {
      return isHorizontal ? meta.xAxisID == me.id : meta.yAxisID == me.id;
    }

    // Calculate Range
    me.min = null;
    me.max = null;
    me.minNotZero = null;

    var hasStacks = opts['stacked'];
    if (hasStacks == null) {
      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        if (jsTruthy(hasStacks)) {
          continue;
        }

        final meta = chart.getDatasetMeta(datasetIndex);
        if (chart.isDatasetVisible(datasetIndex) && IDMatches(meta) && meta.stack != null) {
          hasStacks = true;
        }
      }
    }

    if (jsTruthy(opts['stacked']) || jsTruthy(hasStacks)) {
      final valuesPerStack = <String, List<dynamic>>{};

      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        final dataset = datasets[datasetIndex] as Map;
        final meta = chart.getDatasetMeta(datasetIndex);
        final key = stackKey(
          meta.type,
          // we have a separate stack for stack=undefined datasets when the opts.stacked is undefined
          ((opts['stacked'] == null && meta.stack == null) ? datasetIndex : ''),
          meta.stack,
        );

        if (chart.isDatasetVisible(datasetIndex) && IDMatches(meta)) {
          if (valuesPerStack[key] == null) {
            valuesPerStack[key] = <dynamic>[];
          }

          final rawValues = (dataset['data'] as List?) ?? const <dynamic>[];
          for (var index = 0; index < rawValues.length; index++) {
            final values = valuesPerStack[key]!;
            final value = unaryPlus(me.getRightValue(rawValues[index]));
            if (value.isNaN || meta.data[index].hidden) {
              continue;
            }

            final current = helpers.valueAt(values, index);
            setAt(values, index, jsTruthy(current) ? current : 0);

            if (jsTruthy(opts['relativePoints'])) {
              values[index] = 100;
            } else {
              // Don't need to split positive and negative since the log scale can't handle a 0 crossing
              values[index] = (values[index] as num) + value;
            }
          }
        }
      }

      for (final valuesForType in valuesPerStack.values) {
        final minVal = helpers.min(valuesForType);
        final maxVal = helpers.max(valuesForType);
        me.min = me.min == null ? minVal : math.min(me.min as num, minVal);
        me.max = me.max == null ? maxVal : math.max(me.max as num, maxVal);
      }
    } else {
      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        final dataset = datasets[datasetIndex] as Map;
        final meta = chart.getDatasetMeta(datasetIndex);
        if (chart.isDatasetVisible(datasetIndex) && IDMatches(meta)) {
          final rawValues = (dataset['data'] as List?) ?? const <dynamic>[];
          for (var index = 0; index < rawValues.length; index++) {
            final value = unaryPlus(me.getRightValue(rawValues[index]));
            if (value.isNaN || meta.data[index].hidden) {
              continue;
            }

            if (me.min == null) {
              me.min = value;
            } else if (value < (me.min as num)) {
              me.min = value;
            }

            if (me.max == null) {
              me.max = value;
            } else if (value > (me.max as num)) {
              me.max = value;
            }

            if (value != 0 && (me.minNotZero == null || value < me.minNotZero!)) {
              me.minNotZero = value;
            }
          }
        }
      }
    }

    me.min = getValueOrDefault(tickOpts['min'], me.min);
    me.max = getValueOrDefault(tickOpts['max'], me.max);

    if (helpers.strictEquals(me.min, me.max)) {
      if (!helpers.strictEquals(me.min, 0) && me.min != null) {
        me.min = math.pow(10, helpers.log10(unaryPlus(me.min)).floorToDouble() - 1).toDouble();
        me.max = math.pow(10, helpers.log10(unaryPlus(me.max)).floorToDouble() + 1).toDouble();
      } else {
        me.min = 1;
        me.max = 10;
      }
    }
  }

  @override
  void buildTicks() {
    final me = this;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;

    final generationOptions = <String, dynamic>{
      'min': tickOpts['min'],
      'max': tickOpts['max'],
    };
    final ticks = me.ticks =
        Ticks.generators['logarithmic']!(generationOptions, me) as List<dynamic>;

    if (!me.isHorizontal()) {
      // We are in a vertical orientation. The top value is the highest. So reverse the array
      reverseInPlace(ticks);
    }

    // At this point, we need to update our max and min given the tick values since we have expanded the
    // range of the scale
    me.max = helpers.max(ticks);
    me.min = helpers.min(ticks);

    if (jsTruthy(tickOpts['reverse'])) {
      reverseInPlace(ticks);

      me.start = me.max as num;
      me.end = me.min as num;
    } else {
      me.start = me.min as num;
      me.end = me.max as num;
    }
  }

  @override
  void convertTicksToLabels() {
    tickValues = List<dynamic>.of(ticks);

    super.convertTicksToLabels();
  }

  // Get the correct tooltip label
  @override
  dynamic getLabelForIndex(int index, int datasetIndex) {
    final dataset = (chart.data['datasets'] as List)[datasetIndex] as Map;
    return unaryPlus(getRightValue(helpers.valueAt(dataset['data'] as List?, index)));
  }

  @override
  num getPixelForTick(int index, [bool? includeOffset]) {
    return getPixelForValue(helpers.valueAt(tickValues, index));
  }

  @override
  num getPixelForValue(Object? value, [int? index, int? datasetIndex, bool? includeOffset]) {
    final me = this;
    double innerDimension;
    double pixel;

    final start = me.start ?? double.nan;
    final end = me.end ?? double.nan;
    // PORT NOTE: `minNotZero` is JS `null` (→ 0 in arithmetic) when not computed.
    final double minNotZero = (me.minNotZero ?? 0).toDouble();
    final newVal = unaryPlus(me.getRightValue(value));
    double range;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;

    if (me.isHorizontal()) {
      range = helpers.log10(end) - helpers.log10(start); // todo: if start === 0
      if (newVal == 0) {
        pixel = me.left;
      } else {
        innerDimension = me.width;
        pixel = me.left + (innerDimension / range * (helpers.log10(newVal) - helpers.log10(start)));
      }
    } else {
      // Bottom - top since pixels increase downward on a screen
      innerDimension = me.height;
      if (start == 0 && !jsTruthy(tickOpts['reverse'])) {
        range = helpers.log10(end) - helpers.log10(minNotZero);
        if (newVal == start) {
          pixel = me.bottom;
        } else if (me.minNotZero != null && newVal == minNotZero) {
          pixel = me.bottom - innerDimension * 0.02;
        } else {
          pixel = me.bottom -
              innerDimension * 0.02 -
              (innerDimension * 0.98 / range * (helpers.log10(newVal) - helpers.log10(minNotZero)));
        }
      } else if (end == 0 && jsTruthy(tickOpts['reverse'])) {
        range = helpers.log10(start) - helpers.log10(minNotZero);
        if (newVal == end) {
          pixel = me.top;
        } else if (me.minNotZero != null && newVal == minNotZero) {
          pixel = me.top + innerDimension * 0.02;
        } else {
          pixel = me.top +
              innerDimension * 0.02 +
              (innerDimension * 0.98 / range * (helpers.log10(newVal) - helpers.log10(minNotZero)));
        }
      } else if (newVal == 0) {
        pixel = jsTruthy(tickOpts['reverse']) ? me.top : me.bottom;
      } else {
        range = helpers.log10(end) - helpers.log10(start);
        innerDimension = me.height;
        pixel = me.bottom - (innerDimension / range * (helpers.log10(newVal) - helpers.log10(start)));
      }
    }
    return pixel;
  }

  @override
  dynamic getValueForPixel(num pixel) {
    final me = this;
    final double start = (me.start ?? double.nan).toDouble();
    final range = helpers.log10(me.end ?? double.nan) - helpers.log10(start);
    double value, innerDimension;

    if (me.isHorizontal()) {
      innerDimension = me.width;
      value = start * math.pow(10, (pixel - me.left) * range / innerDimension);
    } else {
      // todo: if start === 0
      innerDimension = me.height;
      value = math.pow(10, (me.bottom - pixel) * range / innerDimension) / start;
    }
    return value;
  }
}

/// Registers the logarithmic scale (module side effect of `scale.logarithmic.js`).
void initScaleLogarithmic() {
  scaleService.registerScaleType('logarithmic', LogarithmicScale.new, _defaultConfig);
}
