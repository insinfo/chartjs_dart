// Port of Chart.js 2.6.0 `src/scales/scale.linear.js`.

import 'dart:math' as math;

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_scale.dart';
import '../core/core_scale_service.dart' as scaleService;
import '../core/core_ticks.dart';
import '../js_compat.dart';
import 'scale_linearbase.dart';

final Map<String, dynamic> _defaultConfig = <String, dynamic>{
  'position': 'left',
  'ticks': <String, dynamic>{
    'callback': Ticks.formatters.linear,
  },
};

/// JS `[meta.type, stackPart, meta.stack].join('.')` (`undefined`/`null` → `''`).
String stackKey(Object? type, Object? stackPart, Object? stack) {
  String part(Object? v) => v == null ? '' : jsToString(v);
  return '${part(type)}.${part(stackPart)}.${part(stack)}';
}

/// JS `LinearScale` (registered as `'linear'`).
class LinearScale extends LinearScaleBase {
  LinearScale(Map<String, dynamic> configuration) : super(configuration);

  @override
  void determineDataLimits() {
    final me = this;
    final opts = me.options;
    final chart = me.chart;
    final data = chart.data;
    final datasets = (data['datasets'] as List?) ?? const <dynamic>[];
    final isHorizontal = me.isHorizontal();
    const DEFAULT_MIN = 0;
    const DEFAULT_MAX = 1;

    bool IDMatches(ChartMeta meta) {
      return isHorizontal ? meta.xAxisID == me.id : meta.yAxisID == me.id;
    }

    // First Calculate the range
    me.min = null;
    me.max = null;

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
      final valuesPerStack = <String, Map<String, List<dynamic>>>{};

      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        final dataset = datasets[datasetIndex] as Map;
        final meta = chart.getDatasetMeta(datasetIndex);
        final key = stackKey(
          meta.type,
          // we have a separate stack for stack=undefined datasets when the opts.stacked is undefined
          ((opts['stacked'] == null && meta.stack == null) ? datasetIndex : ''),
          meta.stack,
        );

        if (valuesPerStack[key] == null) {
          valuesPerStack[key] = <String, List<dynamic>>{
            'positiveValues': <dynamic>[],
            'negativeValues': <dynamic>[],
          };
        }

        // Store these per type
        final positiveValues = valuesPerStack[key]!['positiveValues']!;
        final negativeValues = valuesPerStack[key]!['negativeValues']!;

        if (chart.isDatasetVisible(datasetIndex) && IDMatches(meta)) {
          final values = (dataset['data'] as List?) ?? const <dynamic>[];
          for (var index = 0; index < values.length; index++) {
            final value = unaryPlus(me.getRightValue(values[index]));
            if (value.isNaN || meta.data[index].hidden) {
              continue;
            }

            setAt(positiveValues, index, _orZero(helpers.valueAt(positiveValues, index)));
            setAt(negativeValues, index, _orZero(helpers.valueAt(negativeValues, index)));

            if (jsTruthy(opts['relativePoints'])) {
              positiveValues[index] = 100;
            } else if (value < 0) {
              negativeValues[index] = (negativeValues[index] as num) + value;
            } else {
              positiveValues[index] = (positiveValues[index] as num) + value;
            }
          }
        }
      }

      for (final valuesForType in valuesPerStack.values) {
        final values = <dynamic>[
          ...valuesForType['positiveValues']!,
          ...valuesForType['negativeValues']!,
        ];
        final minVal = helpers.min(values);
        final maxVal = helpers.max(values);
        me.min = me.min == null ? minVal : math.min(me.min as num, minVal);
        me.max = me.max == null ? maxVal : math.max(me.max as num, maxVal);
      }
    } else {
      for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
        final dataset = datasets[datasetIndex] as Map;
        final meta = chart.getDatasetMeta(datasetIndex);
        if (chart.isDatasetVisible(datasetIndex) && IDMatches(meta)) {
          final values = (dataset['data'] as List?) ?? const <dynamic>[];
          for (var index = 0; index < values.length; index++) {
            final value = unaryPlus(me.getRightValue(values[index]));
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
          }
        }
      }
    }

    // PORT NOTE: `isFinite(null) === true` in JS, so a `null` min/max (no data)
    // is kept as is here.
    me.min = (me.min == null || jsIsFinite(me.min)) ? me.min : DEFAULT_MIN;
    me.max = (me.max == null || jsIsFinite(me.max)) ? me.max : DEFAULT_MAX;

    // Common base implementation to handle ticks.min, ticks.max, ticks.beginAtZero
    handleTickRangeOptions();
  }

  @override
  num getTickLimit() {
    num maxTicks;
    final me = this;
    final tickOpts = me.options['ticks'] as Map;

    if (me.isHorizontal()) {
      maxTicks = math.min(
          jsTruthy(tickOpts['maxTicksLimit']) ? tickOpts['maxTicksLimit'] as num : 11,
          (me.width / 50).ceilToDouble());
    } else {
      // The factor of 2 used to scale the font size has been experimentally determined.
      final tickFontSize = helpers.getValueOrDefault(
          tickOpts['fontSize'], (Chart.defaults['global'] as Map)['defaultFontSize']) as num;
      maxTicks = math.min(
          jsTruthy(tickOpts['maxTicksLimit']) ? tickOpts['maxTicksLimit'] as num : 11,
          (me.height / (2 * tickFontSize)).ceilToDouble());
    }

    return maxTicks;
  }

  // Called after the ticks are built. We need
  @override
  void handleDirectionalChanges() {
    if (!isHorizontal()) {
      // We are in a vertical orientation. The top value is the highest. So reverse the array
      reverseInPlace(ticks);
    }
  }

  @override
  dynamic getLabelForIndex(int index, int datasetIndex) {
    final dataset = (chart.data['datasets'] as List)[datasetIndex] as Map;
    return unaryPlus(getRightValue(helpers.valueAt(dataset['data'] as List?, index)));
  }

  // Utils
  @override
  num getPixelForValue(Object? value, [int? index, int? datasetIndex, bool? includeOffset]) {
    // This must be called after fit has been run so that
    // this.left, this.top, this.right, and this.bottom have been defined
    final me = this;
    final start = me.start ?? double.nan;

    final rightValue = unaryPlus(me.getRightValue(value));
    double pixel;
    final range = (me.end ?? double.nan) - start;

    if (me.isHorizontal()) {
      pixel = me.left + (me.width / range * (rightValue - start));
      return jsRound(pixel);
    }

    pixel = me.bottom - (me.height / range * (rightValue - start));
    return jsRound(pixel);
  }

  @override
  dynamic getValueForPixel(num pixel) {
    final me = this;
    final isHorizontal = me.isHorizontal();
    final innerDimension = isHorizontal ? me.width : me.height;
    final offset = (isHorizontal ? pixel - me.left : me.bottom - pixel) / innerDimension;
    final start = me.start ?? double.nan;
    return start + (((me.end ?? double.nan) - start) * offset);
  }

  @override
  num getPixelForTick(int index, [bool? includeOffset]) {
    return getPixelForValue(helpers.valueAt(ticksAsNumbers, index));
  }
}

/// JS `x || 0`.
Object _orZero(Object? value) => jsTruthy(value) ? value! : 0;

/// Registers the linear scale (module side effect of `scale.linear.js`).
void initScaleLinear() {
  scaleService.registerScaleType('linear', LinearScale.new, _defaultConfig);
}
