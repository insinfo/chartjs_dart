// Port of Chart.js 2.6.0 `src/elements/element.point.js`.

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

/// JS module-level `defaultColor = globalOpts.defaultColor`, captured when
/// the module is initialized (like the JS closure variable).
Object? _defaultColor;

/// JS module init: `Chart.defaults.global.elements.point`.
void initElementPoint() {
  final globalOpts = Chart.defaults['global'] as Map;
  _defaultColor = globalOpts['defaultColor'];
  final defaultColor = _defaultColor;

  (globalOpts['elements'] as Map)['point'] = <String, dynamic>{
    'radius': 3,
    'pointStyle': 'circle',
    'backgroundColor': defaultColor,
    'borderWidth': 1,
    'borderColor': defaultColor,
    // Hover
    'hitRadius': 1,
    'hoverRadius': 4,
    'hoverBorderWidth': 1,
  };
}

/// JS `Chart.elements.Point`.
class Point extends Element {
  Point([Map<String, dynamic>? configuration]) : super(configuration);

  bool _xRange(num mouseX) {
    final vm = $view;
    return vm != null
        ? (math.pow(mouseX - _num(vm['x']), 2) < math.pow(_num(vm['radius']) + _num(vm['hitRadius']), 2))
        : false;
  }

  bool _yRange(num mouseY) {
    final vm = $view;
    return vm != null
        ? (math.pow(mouseY - _num(vm['y']), 2) < math.pow(_num(vm['radius']) + _num(vm['hitRadius']), 2))
        : false;
  }

  @override
  bool inRange(num mouseX, num mouseY) {
    final vm = $view;
    return vm != null
        ? ((math.pow(mouseX - _num(vm['x']), 2) + math.pow(mouseY - _num(vm['y']), 2)) <
            math.pow(_num(vm['hitRadius']) + _num(vm['radius']), 2))
        : false;
  }

  @override
  bool inLabelRange(num mouseX, [num? mouseY]) => _xRange(mouseX);

  @override
  bool inXRange(num mouseX) => _xRange(mouseX);

  @override
  bool inYRange(num mouseY) => _yRange(mouseY);

  @override
  Map<String, dynamic> getCenterPoint() {
    final vm = $view!;
    return <String, dynamic>{
      'x': vm['x'],
      'y': vm['y'],
    };
  }

  @override
  double getArea() {
    return math.pi * math.pow(_num($view!['radius']), 2);
  }

  @override
  Map<String, dynamic> tooltipPosition() {
    final vm = $view!;
    return <String, dynamic>{
      'x': vm['x'],
      'y': vm['y'],
      'padding': _num(vm['radius']) + _num(vm['borderWidth']),
    };
  }

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final vm = $view!;
    final model = $model;
    final ctx = $chart!.ctx!;
    final pointStyle = vm['pointStyle'];
    final radius = vm['radius'] as num?;
    final x = _num(vm['x']);
    final y = _num(vm['y']);
    final color = helpers.color;
    const errMargin = 1.01; // 1.01 is margin for Accumulated error. (Especially Edge, IE.)
    double ratio = 0;

    if (jsTruthy(vm['skip'])) {
      return;
    }

    final globalOpts = Chart.defaults['global'] as Map;
    // PORT NOTE: the JS code reads `ctx.strokeStyle` / `ctx.fillStyle` back
    // below; here the assigned values are kept instead.
    final strokeStyle = jsOr(vm['borderColor'], _defaultColor);
    final fillStyle = jsOr(vm['backgroundColor'], _defaultColor);
    ctx.strokeStyle = helpers.toCanvasStyle(strokeStyle);
    canvasHelpers.setContextProperty(ctx, 'lineWidth', helpers.getValueOrDefault(
        vm['borderWidth'], ((globalOpts['elements'] as Map)['point'] as Map)['borderWidth']));
    ctx.fillStyle = helpers.toCanvasStyle(fillStyle);

    // Cliping for Points.
    // going out from inner charArea?
    if (chartArea != null) {
      final modelX = _num(model!['x']);
      final modelY = _num(model['y']);
      final left = _num(chartArea['left']);
      final right = _num(chartArea['right']);
      final top = _num(chartArea['top']);
      final bottom = _num(chartArea['bottom']);
      if ((modelX < left) || (right * errMargin < modelX) || (modelY < top) || (bottom * errMargin < modelY)) {
        // Point fade out
        if (modelX < left) {
          ratio = (x - modelX) / (left - modelX);
        } else if (right * errMargin < modelX) {
          ratio = (modelX - x) / (modelX - right);
        } else if (modelY < top) {
          ratio = (y - modelY) / (top - modelY);
        } else if (bottom * errMargin < modelY) {
          ratio = (modelY - y) / (modelY - bottom);
        }
        ratio = jsRound(ratio * 100) / 100;
        ctx.strokeStyle = helpers.toCanvasStyle((color(strokeStyle).alpha(ratio) as dynamic).rgbString());
        ctx.fillStyle = helpers.toCanvasStyle((color(fillStyle).alpha(ratio) as dynamic).rgbString());
      }
    }

    canvasHelpers.drawPoint(ctx, pointStyle, radius, x, y);
  }
}
