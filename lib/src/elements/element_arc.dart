// Port of Chart.js 2.6.0 `src/elements/element.arc.js`.

import 'dart:math' as math;

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../js_compat.dart';

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// JS module init: `Chart.defaults.global.elements.arc`.
void initElementArc() {
  final globalOpts = Chart.defaults['global'] as Map;

  (globalOpts['elements'] as Map)['arc'] = <String, dynamic>{
    'backgroundColor': globalOpts['defaultColor'],
    'borderColor': '#fff',
    'borderWidth': 2,
  };
}

/// JS `Chart.elements.Arc`.
class Arc extends Element {
  Arc([Map<String, dynamic>? configuration]) : super(configuration);

  @override
  bool inLabelRange(num mouseX, [num? mouseY]) {
    final vm = $view;

    if (vm != null) {
      return (math.pow(mouseX - _num(vm['x']), 2) <
          math.pow(_num(vm['radius']) + _num(vm['hoverRadius']), 2));
    }
    return false;
  }

  @override
  bool inRange(num chartX, num chartY) {
    final vm = $view;

    if (vm != null) {
      final pointRelativePosition = helpers.getAngleFromPoint(vm, <String, dynamic>{
        'x': chartX,
        'y': chartY,
      });
      var angle = (pointRelativePosition['angle'] as num).toDouble();
      final distance = (pointRelativePosition['distance'] as num).toDouble();

      // Sanitise angle range
      final startAngle = _num(vm['startAngle']);
      var endAngle = _num(vm['endAngle']);
      while (endAngle < startAngle) {
        endAngle += 2.0 * math.pi;
      }
      while (angle > endAngle) {
        angle -= 2.0 * math.pi;
      }
      while (angle < startAngle) {
        angle += 2.0 * math.pi;
      }

      // Check if within the range of the open/close angle
      final betweenAngles = (angle >= startAngle && angle <= endAngle),
          withinRadius = (distance >= _num(vm['innerRadius']) && distance <= _num(vm['outerRadius']));

      return (betweenAngles && withinRadius);
    }
    return false;
  }

  @override
  Map<String, dynamic> getCenterPoint() {
    final vm = $view!;
    final halfAngle = (_num(vm['startAngle']) + _num(vm['endAngle'])) / 2;
    final halfRadius = (_num(vm['innerRadius']) + _num(vm['outerRadius'])) / 2;
    return <String, dynamic>{
      'x': _num(vm['x']) + math.cos(halfAngle) * halfRadius,
      'y': _num(vm['y']) + math.sin(halfAngle) * halfRadius,
    };
  }

  @override
  double getArea() {
    final vm = $view!;
    return math.pi *
        ((_num(vm['endAngle']) - _num(vm['startAngle'])) / (2 * math.pi)) *
        (math.pow(_num(vm['outerRadius']), 2) - math.pow(_num(vm['innerRadius']), 2));
  }

  @override
  Map<String, dynamic> tooltipPosition() {
    final vm = $view!;

    final centreAngle = _num(vm['startAngle']) + ((_num(vm['endAngle']) - _num(vm['startAngle'])) / 2),
        rangeFromCentre =
            (_num(vm['outerRadius']) - _num(vm['innerRadius'])) / 2 + _num(vm['innerRadius']);
    return <String, dynamic>{
      'x': _num(vm['x']) + (math.cos(centreAngle) * rangeFromCentre),
      'y': _num(vm['y']) + (math.sin(centreAngle) * rangeFromCentre),
    };
  }

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final ctx = $chart!.ctx!,
        vm = $view!,
        sA = _num(vm['startAngle']),
        eA = _num(vm['endAngle']);

    ctx.beginPath();

    ctx.arc(_num(vm['x']), _num(vm['y']), _num(vm['outerRadius']), sA, eA);
    ctx.arc(_num(vm['x']), _num(vm['y']), _num(vm['innerRadius']), eA, sA, true);

    ctx.closePath();
    // PORT NOTE: the values may be `undefined` (see setContextProperty).
    canvasHelpers.setContextProperty(ctx, 'strokeStyle', vm['borderColor']);
    canvasHelpers.setContextProperty(ctx, 'lineWidth', vm['borderWidth']);

    canvasHelpers.setContextProperty(ctx, 'fillStyle', vm['backgroundColor']);

    ctx.fill();
    ctx.lineJoin = 'bevel';

    if (jsTruthy(vm['borderWidth'])) {
      ctx.stroke();
    }
  }
}
