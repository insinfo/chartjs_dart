// Port of Chart.js 2.6.0 `src/controllers/controller.bubble.js`.

import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../elements/element_point.dart';
import '../js_compat.dart';

/// PORT NOTE: Dart-only. JS `typeof value === 'object'` for a value read from
/// a data array: Dart `null` stands for the JS `null` stored in the array
/// (`typeof null === 'object'`).
bool _isObject(Object? value) {
  return value == null || (value is! num && value is! String && value is! bool && value is! Function);
}

/// PORT NOTE: Dart-only. JS `a + b` where both operands may be numbers or
/// strings (string concatenation), `undefined` giving `NaN`.
Object _jsAdd(Object? a, Object? b) {
  if (a is String || b is String) {
    return '${a == null ? 'undefined' : jsToString(a)}${b == null ? 'undefined' : jsToString(b)}';
  }
  if (a == null || b == null) {
    return double.nan;
  }
  return jsNumber(a) + jsNumber(b);
}

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.bubble` and `Chart.controllers.bubble`.
void initControllerBubble() {
  Chart.defaults['bubble'] = <String, dynamic>{
    'hover': <String, dynamic>{
      'mode': 'single',
    },
    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear', // bubble should probably use a linear scale by default
          'position': 'bottom',
          'id': 'x-axis-0', // need an ID so datasets can reference the scale
        },
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear',
          'position': 'left',
          'id': 'y-axis-0',
        },
      ],
    },
    'tooltips': <String, dynamic>{
      'callbacks': <String, dynamic>{
        'title': () {
          // Title doesn't make sense for scatter since we format the data as a point
          return '';
        },
        'label': (dynamic tooltipItem, dynamic data) {
          final item = tooltipItem as Map;
          final dataset = ((data as Map)['datasets'] as List)[(item['datasetIndex'] as num).toInt()] as Map;
          final datasetLabel = jsOr(dataset['label'], '');
          final dataPoint = helpers.valueAt(dataset['data'] as List?, (item['index'] as num).toInt());
          // PORT NOTE: JS reads `dataPoint.r` (undefined for primitive values).
          final r = dataPoint is Map ? dataPoint['r'] : null;
          return '${jsToString(datasetLabel)}: (${jsToString(item['xLabel'])}, '
              '${jsToString(item['yLabel'])}, ${r == null ? 'undefined' : jsToString(r)})';
        },
      },
    },
  };

  Chart.controllers['bubble'] = BubbleController.new;
}

/// JS `Chart.controllers.bubble`.
class BubbleController extends DatasetController {
  BubbleController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get dataElementType => Point.new;

  @override
  void update([bool reset = false]) {
    final me = this;
    final meta = me.getMeta();
    final points = meta.data;

    // Update Points
    helpers.each(points, (Object? point, Object? index) {
      me.updateElement(point as Element, index as int, reset);
    });
  }

  @override
  void updateElement(Element point, int index, [bool reset = false]) {
    final me = this;
    final meta = me.getMeta();
    final xScale = me.getScaleForId(meta.xAxisID)!;
    final yScale = me.getScaleForId(meta.yAxisID)!;

    final custom = point.custom ?? const <String, dynamic>{};
    final dataset = me.getDataset();
    final data = helpers.valueAt(dataset['data'] as List?, index);
    final pointElementOptions = (me.chart.options['elements'] as Map)['point'] as Map;
    final dsIndex = me.index;

    // Utility
    point.$xScale = xScale;
    point.$yScale = yScale;
    point.$datasetIndex = dsIndex;
    point.$index = index;

    // Desired view properties
    point.$model = ElementModel(pointShape)
      ..setSlot(
          PointSlots.x,
          reset
              ? xScale.getPixelForDecimal(0.5)
              : xScale.getPixelForValue(_isObject(data) ? data : double.nan, index, dsIndex, me.chart.isCombo))
      ..setSlot(PointSlots.y, reset ? yScale.getBasePixel() : yScale.getPixelForValue(data, index, dsIndex))
      // Appearance
      ..setSlot(
          PointSlots.radius,
          reset
              ? 0
              : jsTruthy(custom['radius'])
                  ? custom['radius']
                  : me.getRadius(data))
      // Tooltip
      ..setSlot(
          PointSlots.hitRadius,
          jsTruthy(custom['hitRadius'])
              ? custom['hitRadius']
              : helpers.getValueAtIndexOrDefault(dataset['hitRadius'], index, pointElementOptions['hitRadius']));

    // Trick to reset the styles of the point
    super.removeHoverStyle(point, pointElementOptions);

    final model = point.$model!;
    model['skip'] = jsTruthy(custom['skip']) ? custom['skip'] : (jsIsNaN(model['x']) || jsIsNaN(model['y']));

    point.pivot();
  }

  /// PORT NOTE: JS `value.r` throws when `value` is `null`/`undefined`; here
  /// any non-`Map` value has no `r` (like a number in JS).
  Object? getRadius(Object? value) {
    return jsOr(value is Map ? value['r'] : null, ((chart.options['elements'] as Map)['point'] as Map)['radius']);
  }

  @override
  void setHoverStyle(Element point) {
    final me = this;
    super.setHoverStyle(point);

    // Radius
    final dataset = (me.chart.data['datasets'] as List)[point.$datasetIndex!] as Map;
    final index = point.$index!;
    final custom = point.custom ?? const <String, dynamic>{};
    final model = point.$model!;
    model['radius'] = jsTruthy(custom['hoverRadius'])
        ? custom['hoverRadius']
        : _jsAdd(
            helpers.getValueAtIndexOrDefault(
                dataset['hoverRadius'], index, ((me.chart.options['elements'] as Map)['point'] as Map)['hoverRadius']),
            me.getRadius(helpers.valueAt(dataset['data'] as List?, index)));
  }

  @override
  void removeHoverStyle(Element point, [Map? elementOpts]) {
    final me = this;
    super.removeHoverStyle(point, (me.chart.options['elements'] as Map)['point'] as Map);

    final dataVal = helpers.valueAt(
        ((me.chart.data['datasets'] as List)[point.$datasetIndex!] as Map)['data'] as List?, point.$index!);
    final custom = point.custom ?? const <String, dynamic>{};
    final model = point.$model!;

    model['radius'] = jsTruthy(custom['radius']) ? custom['radius'] : me.getRadius(dataVal);
  }
}
