// Port of Chart.js 2.6.0 `src/controllers/controller.radar.js`.

import 'dart:math' as math;

import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../elements/element_line.dart';
import '../elements/element_point.dart';
import '../js_compat.dart';
import '../scales/scale_radial_linear.dart';

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.radar` and `Chart.controllers.radar`.
void initControllerRadar() {
  Chart.defaults['radar'] = <String, dynamic>{
    'aspectRatio': 1,
    'scale': <String, dynamic>{
      'type': 'radialLinear',
    },
    'elements': <String, dynamic>{
      'line': <String, dynamic>{
        'tension': 0, // no bezier in radar
      },
    },
  };

  Chart.controllers['radar'] = RadarController.new;
}

/// JS `Chart.controllers.radar`.
class RadarController extends DatasetController {
  RadarController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get datasetElementType => Line.new;

  @override
  ElementFactory? get dataElementType => Point.new;

  /// JS `linkScales: helpers.noop`.
  @override
  void linkScales() {}

  @override
  void update([bool reset = false]) {
    final me = this;
    final meta = me.getMeta();
    final line = meta.dataset!;
    final points = meta.data;
    final custom = line.custom ?? const <String, dynamic>{};
    final dataset = me.getDataset();
    final lineElementOptions = (me.chart.options['elements'] as Map)['line'] as Map;
    final scale = me.chart.scale;

    // Compatibility: If the properties are defined with only the old name, use those values
    if ((dataset['tension'] != null) && (dataset['lineTension'] == null)) {
      dataset['lineTension'] = dataset['tension'];
    }

    // Utility
    line.$datasetIndex = me.index;
    line.$scale = scale;
    // Data
    line.$children = points;
    line.$loop = true;
    // Model
    line.$model = <String, dynamic>{
      // Appearance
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
      'fill': jsTruthy(custom['fill'])
          ? custom['fill']
          // PORT NOTE: JS `getValueOrDefault(dataset.fill, ...)` only defaults
          // `undefined`: an explicit `fill: null` (key present) is kept (no fill).
          : ((dataset['fill'] != null || dataset.containsKey('fill')) ? dataset['fill'] : lineElementOptions['fill']),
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
    };

    meta.dataset!.pivot();

    // Update Points
    helpers.each(points, (Object? point, Object? index) {
      me.updateElement(point as Element, index as int, reset);
    });

    // Update bezier control points
    me.updateBezierControlPoints();
  }

  @override
  void updateElement(Element point, int index, [bool reset = false]) {
    final me = this;
    final custom = point.custom ?? const <String, dynamic>{};
    final dataset = me.getDataset();
    final scale = me.chart.scale as RadialLinearScale;
    final pointElementOptions = (me.chart.options['elements'] as Map)['point'] as Map;
    final Map pointPosition = scale.getPointPositionForValue(index, helpers.valueAt(dataset['data'] as List?, index));

    // Compatibility: If the properties are defined with only the old name, use those values
    if ((dataset['radius'] != null) && (dataset['pointRadius'] == null)) {
      dataset['pointRadius'] = dataset['radius'];
    }
    if ((dataset['hitRadius'] != null) && (dataset['pointHitRadius'] == null)) {
      dataset['pointHitRadius'] = dataset['hitRadius'];
    }

    // Utility
    point.$datasetIndex = me.index;
    point.$index = index;
    point.$scale = scale;

    // Desired view properties
    point.$model = ElementModel(pointShape)
      // value not used in dataset scale, but we want a consistent API between scales
      ..setSlot(PointSlots.x, reset ? scale.xCenter : pointPosition['x'])
      ..setSlot(PointSlots.y, reset ? scale.yCenter : pointPosition['y'])
      // Appearance
      ..setSlot(
          PointSlots.tension,
          jsTruthy(custom['tension'])
              ? custom['tension']
              : helpers.getValueOrDefault(
                  dataset['lineTension'], ((me.chart.options['elements'] as Map)['line'] as Map)['tension']))
      ..setSlot(
          PointSlots.radius,
          jsTruthy(custom['radius'])
              ? custom['radius']
              : helpers.getValueAtIndexOrDefault(dataset['pointRadius'], index, pointElementOptions['radius']))
      ..setSlot(
          PointSlots.backgroundColor,
          jsTruthy(custom['backgroundColor'])
              ? custom['backgroundColor']
              : helpers.getValueAtIndexOrDefault(
                  dataset['pointBackgroundColor'], index, pointElementOptions['backgroundColor']))
      ..setSlot(
          PointSlots.borderColor,
          jsTruthy(custom['borderColor'])
              ? custom['borderColor']
              : helpers.getValueAtIndexOrDefault(
                  dataset['pointBorderColor'], index, pointElementOptions['borderColor']))
      ..setSlot(
          PointSlots.borderWidth,
          jsTruthy(custom['borderWidth'])
              ? custom['borderWidth']
              : helpers.getValueAtIndexOrDefault(
                  dataset['pointBorderWidth'], index, pointElementOptions['borderWidth']))
      ..setSlot(
          PointSlots.pointStyle,
          jsTruthy(custom['pointStyle'])
              ? custom['pointStyle']
              : helpers.getValueAtIndexOrDefault(dataset['pointStyle'], index, pointElementOptions['pointStyle']))
      // Tooltip
      ..setSlot(
          PointSlots.hitRadius,
          jsTruthy(custom['hitRadius'])
              ? custom['hitRadius']
              : helpers.getValueAtIndexOrDefault(dataset['pointHitRadius'], index, pointElementOptions['hitRadius']));

    point.$model!['skip'] =
        jsTruthy(custom['skip']) ? custom['skip'] : (jsIsNaN(point.$model!['x']) || jsIsNaN(point.$model!['y']));
  }

  void updateBezierControlPoints() {
    final chartArea = chart.chartArea!;
    final meta = getMeta();
    final num left = chartArea['left'], right = chartArea['right'];
    final num top = chartArea['top'], bottom = chartArea['bottom'];

    helpers.each(meta.data, (Object? point, Object? index) {
      final element = point as Element;
      final model = element.$model!;
      final controlPoints = helpers.splineCurve(
        (helpers.previousItem(meta.data, index as int, true) as Element).$model!,
        model,
        (helpers.nextItem(meta.data, index, true) as Element).$model!,
        model['tension'],
      );
      final previous = controlPoints['previous'] as Map;
      final next = controlPoints['next'] as Map;

      // Prevent the bezier going outside of the bounds of the graph
      model['controlPointPreviousX'] = math.max(math.min(previous['x'] as num, right), left);
      model['controlPointPreviousY'] = math.max(math.min(previous['y'] as num, bottom), top);

      model['controlPointNextX'] = math.max(math.min(next['x'] as num, right), left);
      model['controlPointNextY'] = math.max(math.min(next['y'] as num, bottom), top);

      // Now pivot the point for animation
      element.pivot();
    });
  }

  @override
  void setHoverStyle(Element point) {
    // Point
    final dataset = (chart.data['datasets'] as List)[point.$datasetIndex!] as Map;
    final custom = point.custom ?? const <String, dynamic>{};
    final index = point.$index!;
    final model = point.$model!;

    model['radius'] = jsTruthy(custom['hoverRadius'])
        ? custom['hoverRadius']
        : helpers.getValueAtIndexOrDefault(
            dataset['pointHoverRadius'], index, ((chart.options['elements'] as Map)['point'] as Map)['hoverRadius']);
    model['backgroundColor'] = jsTruthy(custom['hoverBackgroundColor'])
        ? custom['hoverBackgroundColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['pointHoverBackgroundColor'], index, helpers.getHoverColor(model['backgroundColor']));
    model['borderColor'] = jsTruthy(custom['hoverBorderColor'])
        ? custom['hoverBorderColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['pointHoverBorderColor'], index, helpers.getHoverColor(model['borderColor']));
    model['borderWidth'] = jsTruthy(custom['hoverBorderWidth'])
        ? custom['hoverBorderWidth']
        : helpers.getValueAtIndexOrDefault(dataset['pointHoverBorderWidth'], index, model['borderWidth']);
  }

  @override
  void removeHoverStyle(Element point, [Map? elementOpts]) {
    final dataset = (chart.data['datasets'] as List)[point.$datasetIndex!] as Map;
    final custom = point.custom ?? const <String, dynamic>{};
    final index = point.$index!;
    final model = point.$model!;
    final pointElementOptions = (chart.options['elements'] as Map)['point'] as Map;

    model['radius'] = jsTruthy(custom['radius'])
        ? custom['radius']
        : helpers.getValueAtIndexOrDefault(dataset['pointRadius'], index, pointElementOptions['radius']);
    model['backgroundColor'] = jsTruthy(custom['backgroundColor'])
        ? custom['backgroundColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['pointBackgroundColor'], index, pointElementOptions['backgroundColor']);
    model['borderColor'] = jsTruthy(custom['borderColor'])
        ? custom['borderColor']
        : helpers.getValueAtIndexOrDefault(dataset['pointBorderColor'], index, pointElementOptions['borderColor']);
    model['borderWidth'] = jsTruthy(custom['borderWidth'])
        ? custom['borderWidth']
        : helpers.getValueAtIndexOrDefault(dataset['pointBorderWidth'], index, pointElementOptions['borderWidth']);
  }
}
