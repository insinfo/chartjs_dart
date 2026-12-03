// Port of Chart.js 2.6.0 `src/controllers/controller.line.js`.

import 'dart:math' as math;

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../elements/element_line.dart';
import '../elements/element_point.dart';
import '../js_compat.dart';

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.line` and `Chart.controllers.line`.
void initControllerLine() {
  Chart.defaults['line'] = <String, dynamic>{
    'showLines': true,
    'spanGaps': false,
    'hover': <String, dynamic>{
      'mode': 'label',
    },
    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{
          'type': 'category',
          'id': 'x-axis-0',
        },
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear',
          'id': 'y-axis-0',
        },
      ],
    },
  };

  Chart.controllers['line'] = LineController.new;
}

Object? _lineEnabled(Map dataset, Map options) {
  return helpers.getValueOrDefault(dataset['showLine'], options['showLines']);
}

/// PORT NOTE: Dart-only. JS `isNaN(value)` where `value` may be `undefined`
/// (Dart `null`: `true`) or an array (converted through its string form:
/// `isNaN([2]) === false`, `isNaN([1, 2]) === true`).
bool _isNaN(Object? value) {
  if (value is List) {
    return jsIsNaN(value.map((e) => e == null ? '' : jsToString(e)).join(','));
  }
  return jsIsNaN(value);
}

/// PORT NOTE: Dart-only. JS `typeof value === 'object'` for a value read from
/// a data array: Dart `null` stands for the JS `null` stored in the array
/// (`typeof null === 'object'`).
bool _isObject(Object? value) {
  return value == null || (value is! num && value is! String && value is! bool && value is! Function);
}

/// PORT NOTE: Dart-only. JS `Math.max(Math.min(pt, max), min)` with `pt`
/// possibly `undefined` (gives `NaN`).
double _capControlPoint(Object? pt, Object? min, Object? max) {
  final p = pt == null ? double.nan : jsNumber(pt);
  return math.max(math.min(p, jsNumber(max)), jsNumber(min));
}

/// JS `Chart.controllers.line`.
class LineController extends DatasetController {
  LineController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get datasetElementType => Line.new;

  @override
  ElementFactory? get dataElementType => Point.new;

  @override
  void update([bool reset = false]) {
    final me = this;
    final meta = me.getMeta();
    final line = meta.dataset!;
    final points = meta.data;
    final options = me.chart.options;
    final lineElementOptions = (options['elements'] as Map)['line'] as Map;
    final scale = me.getScaleForId(meta.yAxisID);
    int i, ilen;
    Map custom;
    final dataset = me.getDataset();
    final showLine = _lineEnabled(dataset, options);

    // Update Line
    if (jsTruthy(showLine)) {
      custom = line.custom ?? const <String, dynamic>{};

      // Compatibility: If the properties are defined with only the old name, use those values
      if ((dataset['tension'] != null) && (dataset['lineTension'] == null)) {
        dataset['lineTension'] = dataset['tension'];
      }

      // Utility
      line.$scale = scale;
      line.$datasetIndex = me.index;
      // Data
      line.$children = points;
      // Model
      line.$model = <String, dynamic>{
        // Appearance
        // The default behavior of lines is to break at null values, according
        // to https://github.com/chartjs/Chart.js/issues/2435#issuecomment-216718158
        // This option gives lines the ability to span gaps
        'spanGaps': jsTruthy(dataset['spanGaps']) ? dataset['spanGaps'] : options['spanGaps'],
        'tension': jsTruthy(custom['tension'])
            ? custom['tension']
            : helpers.getValueOrDefault(dataset['lineTension'], lineElementOptions['tension']),
        'backgroundColor': jsTruthy(custom['backgroundColor'])
            ? custom['backgroundColor']
            : jsOr(dataset['backgroundColor'], lineElementOptions['backgroundColor']),
        'borderWidth': jsTruthy(custom['borderWidth'])
            ? custom['borderWidth']
            : jsOr(dataset['borderWidth'], lineElementOptions['borderWidth']),
        'borderColor': jsTruthy(custom['borderColor'])
            ? custom['borderColor']
            : jsOr(dataset['borderColor'], lineElementOptions['borderColor']),
        'borderCapStyle': jsTruthy(custom['borderCapStyle'])
            ? custom['borderCapStyle']
            : jsOr(dataset['borderCapStyle'], lineElementOptions['borderCapStyle']),
        'borderDash': jsTruthy(custom['borderDash'])
            ? custom['borderDash']
            : jsOr(dataset['borderDash'], lineElementOptions['borderDash']),
        'borderDashOffset': jsTruthy(custom['borderDashOffset'])
            ? custom['borderDashOffset']
            : jsOr(dataset['borderDashOffset'], lineElementOptions['borderDashOffset']),
        'borderJoinStyle': jsTruthy(custom['borderJoinStyle'])
            ? custom['borderJoinStyle']
            : jsOr(dataset['borderJoinStyle'], lineElementOptions['borderJoinStyle']),
        'fill': jsTruthy(custom['fill'])
            ? custom['fill']
            // PORT NOTE: JS `getValueOrDefault(dataset.fill, ...)` only defaults
            // `undefined`: an explicit `fill: null` (key present) is kept (no fill).
            : ((dataset['fill'] != null || dataset.containsKey('fill')) ? dataset['fill'] : lineElementOptions['fill']),
        'steppedLine': jsTruthy(custom['steppedLine'])
            ? custom['steppedLine']
            : helpers.getValueOrDefault(dataset['steppedLine'], lineElementOptions['stepped']),
        'cubicInterpolationMode': jsTruthy(custom['cubicInterpolationMode'])
            ? custom['cubicInterpolationMode']
            : helpers.getValueOrDefault(
                dataset['cubicInterpolationMode'], lineElementOptions['cubicInterpolationMode']),
      };

      line.pivot();
    }

    // Update Points
    ilen = points.length;
    for (i = 0; i < ilen; ++i) {
      me.updateElement(points[i], i, reset);
    }

    if (jsTruthy(showLine) && line.$model!['tension'] != 0) {
      me.updateBezierControlPoints();
    }

    // Now pivot the point for animation
    ilen = points.length;
    for (i = 0; i < ilen; ++i) {
      points[i].pivot();
    }
  }

  Object? getPointBackgroundColor(Element point, int index) {
    var backgroundColor = ((chart.options['elements'] as Map)['point'] as Map)['backgroundColor'];
    final dataset = getDataset();
    final custom = point.custom ?? const <String, dynamic>{};

    if (jsTruthy(custom['backgroundColor'])) {
      backgroundColor = custom['backgroundColor'];
    } else if (jsTruthy(dataset['pointBackgroundColor'])) {
      backgroundColor = helpers.getValueAtIndexOrDefault(dataset['pointBackgroundColor'], index, backgroundColor);
    } else if (jsTruthy(dataset['backgroundColor'])) {
      backgroundColor = dataset['backgroundColor'];
    }

    return backgroundColor;
  }

  Object? getPointBorderColor(Element point, int index) {
    var borderColor = ((chart.options['elements'] as Map)['point'] as Map)['borderColor'];
    final dataset = getDataset();
    final custom = point.custom ?? const <String, dynamic>{};

    if (jsTruthy(custom['borderColor'])) {
      borderColor = custom['borderColor'];
    } else if (jsTruthy(dataset['pointBorderColor'])) {
      borderColor = helpers.getValueAtIndexOrDefault(dataset['pointBorderColor'], index, borderColor);
    } else if (jsTruthy(dataset['borderColor'])) {
      borderColor = dataset['borderColor'];
    }

    return borderColor;
  }

  Object? getPointBorderWidth(Element point, int index) {
    var borderWidth = ((chart.options['elements'] as Map)['point'] as Map)['borderWidth'];
    final dataset = getDataset();
    final custom = point.custom ?? const <String, dynamic>{};

    if (!_isNaN(custom['borderWidth'])) {
      borderWidth = custom['borderWidth'];
    } else if (!_isNaN(dataset['pointBorderWidth'])) {
      borderWidth = helpers.getValueAtIndexOrDefault(dataset['pointBorderWidth'], index, borderWidth);
    } else if (!_isNaN(dataset['borderWidth'])) {
      borderWidth = dataset['borderWidth'];
    }

    return borderWidth;
  }

  @override
  void updateElement(Element point, int index, [bool reset = false]) {
    final me = this;
    final meta = me.getMeta();
    final custom = point.custom ?? const <String, dynamic>{};
    final dataset = me.getDataset();
    final datasetIndex = me.index;
    final value = helpers.valueAt(dataset['data'] as List?, index);
    final yScale = me.getScaleForId(meta.yAxisID)!;
    final xScale = me.getScaleForId(meta.xAxisID)!;
    final pointOptions = (me.chart.options['elements'] as Map)['point'] as Map;
    Object? x, y;
    final labels = (me.chart.data['labels'] as List?) ?? const <dynamic>[];
    final includeOffset = (labels.length == 1 || (dataset['data'] as List).length == 1) || me.chart.isCombo;

    // Compatibility: If the properties are defined with only the old name, use those values
    if ((dataset['radius'] != null) && (dataset['pointRadius'] == null)) {
      dataset['pointRadius'] = dataset['radius'];
    }
    if ((dataset['hitRadius'] != null) && (dataset['pointHitRadius'] == null)) {
      dataset['pointHitRadius'] = dataset['hitRadius'];
    }

    x = xScale.getPixelForValue(_isObject(value) ? value : double.nan, index, datasetIndex, includeOffset);
    y = reset ? yScale.getBasePixel() : me.calculatePointY(value, index, datasetIndex);

    // Utility
    point.$xScale = xScale;
    point.$yScale = yScale;
    point.$datasetIndex = datasetIndex;
    point.$index = index;

    // Desired view properties
    // PORT NOTE (performance): an ElementModel instead of a map literal.
    final datasetModel = meta.dataset!.$model;
    point.$model = ElementModel(pointShape)
      ..setSlot(PointSlots.x, x)
      ..setSlot(PointSlots.y, y)
      ..setSlot(PointSlots.skip, jsTruthy(custom['skip']) ? custom['skip'] : (jsIsNaN(x) || jsIsNaN(y)))
      // Appearance
      ..setSlot(
          PointSlots.radius,
          jsOr(custom['radius'],
              helpers.getValueAtIndexOrDefault(dataset['pointRadius'], index, pointOptions['radius'])))
      ..setSlot(
          PointSlots.pointStyle,
          jsOr(custom['pointStyle'],
              helpers.getValueAtIndexOrDefault(dataset['pointStyle'], index, pointOptions['pointStyle'])))
      ..setSlot(PointSlots.backgroundColor, me.getPointBackgroundColor(point, index))
      ..setSlot(PointSlots.borderColor, me.getPointBorderColor(point, index))
      ..setSlot(PointSlots.borderWidth, me.getPointBorderWidth(point, index))
      ..setSlot(PointSlots.tension, datasetModel != null ? datasetModel['tension'] : 0)
      ..setSlot(PointSlots.steppedLine, datasetModel != null ? datasetModel['steppedLine'] : false)
      // Tooltip
      ..setSlot(
          PointSlots.hitRadius,
          jsOr(custom['hitRadius'],
              helpers.getValueAtIndexOrDefault(dataset['pointHitRadius'], index, pointOptions['hitRadius'])));
  }

  Object? calculatePointY(Object? value, int index, int datasetIndex) {
    final me = this;
    final chart = me.chart;
    final meta = me.getMeta();
    final yScale = me.getScaleForId(meta.yAxisID)!;
    double sumPos = 0;
    double sumNeg = 0;
    int i;
    Map ds;
    ChartMeta dsMeta;

    if (jsTruthy(yScale.options['stacked'])) {
      for (i = 0; i < datasetIndex; i++) {
        ds = (chart.data['datasets'] as List)[i] as Map;
        dsMeta = chart.getDatasetMeta(i);
        if (dsMeta.type == 'line' && dsMeta.yAxisID == yScale.id && chart.isDatasetVisible(i)) {
          final stackedRightValue = jsNumber(yScale.getRightValue(helpers.valueAt(ds['data'] as List?, index)));
          if (stackedRightValue < 0) {
            sumNeg += stackedRightValue.isNaN ? 0 : stackedRightValue;
          } else {
            sumPos += stackedRightValue.isNaN ? 0 : stackedRightValue;
          }
        }
      }

      final rightValue = jsNumber(yScale.getRightValue(value));
      if (rightValue < 0) {
        return yScale.getPixelForValue(sumNeg + rightValue);
      }
      return yScale.getPixelForValue(sumPos + rightValue);
    }

    return yScale.getPixelForValue(value);
  }

  void updateBezierControlPoints() {
    final me = this;
    final meta = me.getMeta();
    final area = me.chart.chartArea!;
    var points = meta.data;
    int i, ilen;
    Element point;
    Map<String, dynamic> model;
    final num tension = meta.dataset!.$model!['tension'];

    // Only consider points that are drawn in case the spanGaps option is used
    if (jsTruthy(meta.dataset!.$model!['spanGaps'])) {
      points = points.where((Element pt) {
        return !jsTruthy(pt.$model!['skip']);
      }).toList();
    }

    if (meta.dataset!.$model!['cubicInterpolationMode'] == 'monotone') {
      helpers.splineCurveMonotone(points);
    } else {
      ilen = points.length;
      for (i = 0; i < ilen; ++i) {
        point = points[i];
        model = point.$model!;
        // PORT NOTE (performance): same as helpers.splineCurve() followed by
        // the four assignments of the JS, without the intermediate maps.
        helpers.splineCurveInto(
          (helpers.previousItem(points, i) as Element).$model!,
          model,
          (helpers.nextItem(points, i) as Element).$model!,
          tension,
          model,
        );
      }
    }

    if (jsTruthy(((me.chart.options['elements'] as Map)['line'] as Map)['capBezierPoints'])) {
      ilen = points.length;
      for (i = 0; i < ilen; ++i) {
        model = points[i].$model!;
        model['controlPointPreviousX'] = _capControlPoint(model['controlPointPreviousX'], area['left'], area['right']);
        model['controlPointPreviousY'] = _capControlPoint(model['controlPointPreviousY'], area['top'], area['bottom']);
        model['controlPointNextX'] = _capControlPoint(model['controlPointNextX'], area['left'], area['right']);
        model['controlPointNextY'] = _capControlPoint(model['controlPointNextY'], area['top'], area['bottom']);
      }
    }
  }

  @override
  void draw([num? easingValue]) {
    final me = this;
    final chart = me.chart;
    final meta = me.getMeta();
    final points = meta.data;
    final area = chart.chartArea;
    final ilen = points.length;
    var i = 0;

    canvasHelpers.clipArea(chart.ctx!, area!);

    if (jsTruthy(_lineEnabled(me.getDataset(), chart.options))) {
      meta.dataset!.draw();
    }

    canvasHelpers.unclipArea(chart.ctx!);

    // Draw the points
    for (; i < ilen; ++i) {
      points[i].draw(area);
    }
  }

  @override
  void setHoverStyle(Element point) {
    // Point
    final dataset = (chart.data['datasets'] as List)[point.$datasetIndex!] as Map;
    final index = point.$index!;
    final custom = point.custom ?? const <String, dynamic>{};
    final model = point.$model!;

    model['radius'] = jsOr(
        custom['hoverRadius'],
        helpers.getValueAtIndexOrDefault(
            dataset['pointHoverRadius'], index, ((chart.options['elements'] as Map)['point'] as Map)['hoverRadius']));
    model['backgroundColor'] = jsOr(
        custom['hoverBackgroundColor'],
        helpers.getValueAtIndexOrDefault(
            dataset['pointHoverBackgroundColor'], index, helpers.getHoverColor(model['backgroundColor'])));
    model['borderColor'] = jsOr(
        custom['hoverBorderColor'],
        helpers.getValueAtIndexOrDefault(
            dataset['pointHoverBorderColor'], index, helpers.getHoverColor(model['borderColor'])));
    model['borderWidth'] = jsOr(custom['hoverBorderWidth'],
        helpers.getValueAtIndexOrDefault(dataset['pointHoverBorderWidth'], index, model['borderWidth']));
  }

  @override
  void removeHoverStyle(Element point, [Map? elementOpts]) {
    final me = this;
    final dataset = (me.chart.data['datasets'] as List)[point.$datasetIndex!] as Map;
    final index = point.$index!;
    final custom = point.custom ?? const <String, dynamic>{};
    final model = point.$model!;

    // Compatibility: If the properties are defined with only the old name, use those values
    if ((dataset['radius'] != null) && (dataset['pointRadius'] == null)) {
      dataset['pointRadius'] = dataset['radius'];
    }

    model['radius'] = jsOr(
        custom['radius'],
        helpers.getValueAtIndexOrDefault(
            dataset['pointRadius'], index, ((me.chart.options['elements'] as Map)['point'] as Map)['radius']));
    model['backgroundColor'] = me.getPointBackgroundColor(point, index);
    model['borderColor'] = me.getPointBorderColor(point, index);
    model['borderWidth'] = me.getPointBorderWidth(point, index);
  }
}
