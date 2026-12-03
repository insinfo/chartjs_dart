// Port of Chart.js 2.6.0 `src/elements/element.arc.js`.

import 'dart:math' as math;

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../js_compat.dart';

/// PORT NOTE (performance): reads [slot] of a arc view or model, by
/// index when it is an [ElementModel] (see [modelValue]).
Object? _slot(Map model, int slot) => modelValue(model, arcShape, slot);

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
      return (math.pow(mouseX - _num(_slot(vm, ArcSlots.x)), 2) <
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
      final startAngle = _num(_slot(vm, ArcSlots.startAngle));
      var endAngle = _num(_slot(vm, ArcSlots.endAngle));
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
          withinRadius =
              (distance >= _num(_slot(vm, ArcSlots.innerRadius)) && distance <= _num(_slot(vm, ArcSlots.outerRadius)));

      return (betweenAngles && withinRadius);
    }
    return false;
  }

  @override
  Map<String, dynamic> getCenterPoint() {
    final vm = $view!;
    final halfAngle = (_num(_slot(vm, ArcSlots.startAngle)) + _num(_slot(vm, ArcSlots.endAngle))) / 2;
    final halfRadius = (_num(_slot(vm, ArcSlots.innerRadius)) + _num(_slot(vm, ArcSlots.outerRadius))) / 2;
    return <String, dynamic>{
      'x': _num(_slot(vm, ArcSlots.x)) + math.cos(halfAngle) * halfRadius,
      'y': _num(_slot(vm, ArcSlots.y)) + math.sin(halfAngle) * halfRadius,
    };
  }

  @override
  double getArea() {
    final vm = $view!;
    return math.pi *
        ((_num(_slot(vm, ArcSlots.endAngle)) - _num(_slot(vm, ArcSlots.startAngle))) / (2 * math.pi)) *
        (math.pow(_num(_slot(vm, ArcSlots.outerRadius)), 2) - math.pow(_num(_slot(vm, ArcSlots.innerRadius)), 2));
  }

  @override
  Map<String, dynamic> tooltipPosition() {
    final vm = $view!;

    final centreAngle = _num(_slot(vm, ArcSlots.startAngle)) +
            ((_num(_slot(vm, ArcSlots.endAngle)) - _num(_slot(vm, ArcSlots.startAngle))) / 2),
        rangeFromCentre = (_num(_slot(vm, ArcSlots.outerRadius)) - _num(_slot(vm, ArcSlots.innerRadius))) / 2 +
            _num(_slot(vm, ArcSlots.innerRadius));
    return <String, dynamic>{
      'x': _num(_slot(vm, ArcSlots.x)) + (math.cos(centreAngle) * rangeFromCentre),
      'y': _num(_slot(vm, ArcSlots.y)) + (math.sin(centreAngle) * rangeFromCentre),
    };
  }

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final ctx = $chart!.ctx!,
        vm = $view!,
        sA = _num(_slot(vm, ArcSlots.startAngle)),
        eA = _num(_slot(vm, ArcSlots.endAngle));

    ctx.beginPath();

    ctx.arc(_num(_slot(vm, ArcSlots.x)), _num(_slot(vm, ArcSlots.y)), _num(_slot(vm, ArcSlots.outerRadius)), sA, eA);
    ctx.arc(
        _num(_slot(vm, ArcSlots.x)), _num(_slot(vm, ArcSlots.y)), _num(_slot(vm, ArcSlots.innerRadius)), eA, sA, true);

    ctx.closePath();
    // PORT NOTE: the values may be `undefined` (see setContextProperty).
    canvasHelpers.setContextProperty(ctx, 'strokeStyle', _slot(vm, ArcSlots.borderColor));
    canvasHelpers.setContextProperty(ctx, 'lineWidth', _slot(vm, ArcSlots.borderWidth));

    canvasHelpers.setContextProperty(ctx, 'fillStyle', _slot(vm, ArcSlots.backgroundColor));

    ctx.fill();
    ctx.lineJoin = 'bevel';

    if (jsTruthy(_slot(vm, ArcSlots.borderWidth))) {
      ctx.stroke();
    }
  }
}
