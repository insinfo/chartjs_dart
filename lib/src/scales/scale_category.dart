// Port of Chart.js 2.6.0 `src/scales/scale.category.js`.

import 'dart:math' as math;

import '../core/core_helpers.dart' as helpers;
import '../core/core_scale.dart';
import '../core/core_scale_service.dart' as scaleService;
import '../js_compat.dart';

// Default config for a category scale
final Map<String, dynamic> _defaultConfig = <String, dynamic>{
  'position': 'bottom',
};

/// JS `DatasetScale` (the category scale, registered as `'category'`).
class CategoryScale extends Scale {
  CategoryScale(Map<String, dynamic> configuration) : super(configuration);

  /// Index of the first / last label shown by the scale.
  int minIndex = 0;
  int maxIndex = 0;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'minIndex':
        return minIndex;
      case 'maxIndex':
        return maxIndex;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'minIndex':
        minIndex = (value as num).toInt();
        break;
      case 'maxIndex':
        maxIndex = (value as num).toInt();
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Internal function to get the correct labels. If data.xLabels or data.yLabels are defined, use those
  /// else fall back to data.labels
  /// @private
  List<dynamic> getLabels() {
    final data = chart.data;
    return (jsOr(isHorizontal() ? data['xLabels'] : data['yLabels'], data['labels']) as List?) ??
        const <dynamic>[];
  }

  @override
  void determineDataLimits() {
    final me = this;
    final labels = me.getLabels();
    me.minIndex = 0;
    me.maxIndex = labels.length - 1;
    int findIndex;
    final tickOpts = me.options['ticks'] as Map;

    if (tickOpts['min'] != null) {
      // user specified min value
      findIndex = helpers.indexOf(labels, tickOpts['min']);
      me.minIndex = findIndex != -1 ? findIndex : me.minIndex;
    }

    if (tickOpts['max'] != null) {
      // user specified max value
      findIndex = helpers.indexOf(labels, tickOpts['max']);
      me.maxIndex = findIndex != -1 ? findIndex : me.maxIndex;
    }

    me.min = helpers.valueAt(labels, me.minIndex);
    me.max = helpers.valueAt(labels, me.maxIndex);
  }

  @override
  void buildTicks() {
    final me = this;
    final labels = me.getLabels();
    // If we are viewing some subset of labels, slice the original array
    me.ticks = (me.minIndex == 0 && me.maxIndex == labels.length - 1)
        ? labels
        : jsSlice(labels, me.minIndex, me.maxIndex + 1);
  }

  @override
  dynamic getLabelForIndex(int index, int datasetIndex) {
    final me = this;
    final data = me.chart.data;
    final isHorizontal = me.isHorizontal();

    if (jsTruthy(data['yLabels']) && !isHorizontal) {
      final dataset = (data['datasets'] as List)[datasetIndex] as Map;
      return me.getRightValue(helpers.valueAt(dataset['data'] as List?, index));
    }
    return helpers.valueAt(me.ticks, index - me.minIndex);
  }

  // Used to get data value locations.  Value can either be an index or a numerical value
  @override
  num getPixelForValue(Object? value, [int? index, int? datasetIndex, bool? includeOffset]) {
    final me = this;
    final gridLines = me.options['gridLines'] as Map;
    // 1 is added because we need the length but we have the indexes
    final offsetAmt =
        math.max((me.maxIndex + 1 - me.minIndex - ((jsTruthy(gridLines['offsetGridLines'])) ? 0 : 1)), 1);

    // If value is a data object, then index is the index in the data array,
    // not the index of the scale. We need to change that.
    Object? valueCategory;
    if (value != null) {
      valueCategory = me.isHorizontal() ? jsProperty(value, 'x') : jsProperty(value, 'y');
    }
    // PORT NOTE: `index` is a number or `undefined` (Dart `null`, `isNaN(undefined) === true`).
    num? idxValue = index;
    if (valueCategory != null || (value != null && jsIsNaN(index))) {
      final labels = me.getLabels();
      value = jsOr(valueCategory, value);
      final idx = helpers.indexOf(labels, value);
      idxValue = idx != -1 ? idx : idxValue;
    }
    final double i = idxValue == null ? double.nan : idxValue.toDouble();

    if (me.isHorizontal()) {
      final valueWidth = me.width / offsetAmt;
      var widthOffset = (valueWidth * (i - me.minIndex));

      if (jsTruthy(gridLines['offsetGridLines']) && includeOffset == true ||
          me.maxIndex == me.minIndex && includeOffset == true) {
        widthOffset += (valueWidth / 2);
      }

      return me.left + jsRound(widthOffset);
    }
    final valueHeight = me.height / offsetAmt;
    var heightOffset = (valueHeight * (i - me.minIndex));

    if (jsTruthy(gridLines['offsetGridLines']) && includeOffset == true) {
      heightOffset += (valueHeight / 2);
    }

    return me.top + jsRound(heightOffset);
  }

  @override
  num getPixelForTick(int index, [bool? includeOffset]) {
    return getPixelForValue(helpers.valueAt(ticks, index), index + minIndex, null, includeOffset);
  }

  @override
  dynamic getValueForPixel(num pixel) {
    final me = this;
    double value;
    final gridLines = me.options['gridLines'] as Map;
    final offsetAmt =
        math.max((me.ticks.length - ((jsTruthy(gridLines['offsetGridLines'])) ? 0 : 1)), 1);
    final horz = me.isHorizontal();
    final valueDimension = (horz ? me.width : me.height) / offsetAmt;

    pixel -= horz ? me.left : me.top;

    if (jsTruthy(gridLines['offsetGridLines'])) {
      pixel -= (valueDimension / 2);
    }

    if (pixel <= 0) {
      value = 0;
    } else {
      value = jsRound(pixel / valueDimension);
    }

    return value;
  }

  @override
  num getBasePixel() {
    return bottom;
  }
}

/// Registers the category scale (module side effect of `scale.category.js`).
void initScaleCategory() {
  scaleService.registerScaleType('category', CategoryScale.new, _defaultConfig);
}
