// Port of Chart.js 2.6.0 `src/elements/element.line.js`.

import 'dart:js_interop';

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../js_compat.dart';

/// PORT NOTE (performance): reads [slot] of a point view or model, by
/// index when it is an [ElementModel] (see [modelValue]).
Object? _slot(Map model, int slot) => modelValue(model, pointShape, slot);

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// JS module init: `Chart.defaults.global.elements.line`.
void initElementLine() {
  final globalDefaults = Chart.defaults['global'] as Map;

  (globalDefaults['elements'] as Map)['line'] = <String, dynamic>{
    'tension': 0.4,
    'backgroundColor': globalDefaults['defaultColor'],
    'borderWidth': 3,
    'borderColor': globalDefaults['defaultColor'],
    'borderCapStyle': 'butt',
    'borderDash': <dynamic>[],
    'borderDashOffset': 0.0,
    'borderJoinStyle': 'miter',
    'capBezierPoints': true,
    'fill': true, // do we fill in the area between the line and its base axis
  };
}

/// JS `Chart.elements.Line`.
class Line extends Element {
  Line([Map<String, dynamic>? configuration]) : super(configuration);

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final me = this;
    final vm = me.$view!;
    final ctx = me.$chart!.ctx!;
    final spanGaps = vm['spanGaps'];
    final points = List<Element>.of(me.$children!); // clone array
    final globalDefaults = Chart.defaults['global'] as Map;
    final globalOptionLineElements = (globalDefaults['elements'] as Map)['line'] as Map;
    var lastDrawnIndex = -1;
    int index;
    Element current;
    Element? previous;
    Map<String, dynamic> currentVM;

    // If we are looping, adding the first point again
    if (me.$loop == true && points.isNotEmpty) {
      points.add(points[0]);
    }

    ctx.save();

    // Stroke Line Options
    ctx.lineCap = jsToString(jsOr(vm['borderCapStyle'], globalOptionLineElements['borderCapStyle']));

    // IE 9 and 10 do not support line dash
    // PORT NOTE: `if (ctx.setLineDash)` is always true in supported browsers.
    final borderDash = jsOr(vm['borderDash'], globalOptionLineElements['borderDash']) as List;
    ctx.setLineDash(borderDash.map((e) => _num(e).toJS).toList().toJS);

    ctx.lineDashOffset = _num(jsOr(vm['borderDashOffset'], globalOptionLineElements['borderDashOffset']));
    ctx.lineJoin = jsToString(jsOr(vm['borderJoinStyle'], globalOptionLineElements['borderJoinStyle']));
    ctx.lineWidth = _num(jsOr(vm['borderWidth'], globalOptionLineElements['borderWidth']));
    ctx.strokeStyle = helpers.toCanvasStyle(jsOr(vm['borderColor'], globalDefaults['defaultColor']));

    // Stroke Line
    ctx.beginPath();
    lastDrawnIndex = -1;

    for (index = 0; index < points.length; ++index) {
      current = points[index];
      previous = helpers.previousItem(points, index) as Element?;
      currentVM = current.$view!;

      // First point moves to it's starting position no matter what
      if (index == 0) {
        if (!jsTruthy(_slot(currentVM, PointSlots.skip))) {
          ctx.moveTo(_num(_slot(currentVM, PointSlots.x)), _num(_slot(currentVM, PointSlots.y)));
          lastDrawnIndex = index;
        }
      } else {
        previous = lastDrawnIndex == -1 ? previous : points[lastDrawnIndex];

        if (!jsTruthy(_slot(currentVM, PointSlots.skip))) {
          if ((lastDrawnIndex != (index - 1) && !jsTruthy(spanGaps)) || lastDrawnIndex == -1) {
            // There was a gap and this is the first point after the gap
            ctx.moveTo(_num(_slot(currentVM, PointSlots.x)), _num(_slot(currentVM, PointSlots.y)));
          } else {
            // Line to next point
            canvasHelpers.lineTo(ctx, previous!.$view!, current.$view!);
          }
          lastDrawnIndex = index;
        }
      }
    }

    ctx.stroke();
    ctx.restore();
  }
}
