// Port of Chart.js 2.6.0 `src/elements/element.rectangle.js`.

import 'dart:math' as math;

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_model.dart';
import '../js_compat.dart';

/// PORT NOTE (performance): reads [slot] of a rectangle view or model, by
/// index when it is an [ElementModel] (see [modelValue]).
Object? _slot(Map model, int slot) => modelValue(model, rectangleShape, slot);

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// JS module init: `Chart.defaults.global.elements.rectangle`.
void initElementRectangle() {
  final globalOpts = Chart.defaults['global'] as Map;

  (globalOpts['elements'] as Map)['rectangle'] = <String, dynamic>{
    'backgroundColor': globalOpts['defaultColor'],
    'borderWidth': 0,
    'borderColor': globalOpts['defaultColor'],
    'borderSkipped': 'bottom',
  };
}

/// PORT NOTE: JS `bar._view.width !== undefined`; Dart `null` stands for
/// `undefined` (the bar controller sets `width: undefined` on horizontal bars).
bool _isVertical(Element bar) {
  return _slot(bar.$view!, RectangleSlots.width) != null;
}

/// Helper function to get the bounds of the bar regardless of the orientation
/// @private
/// @param bar {Chart.Element.Rectangle} the bar
/// @return {Bounds} bounds of the bar
Map<String, dynamic> _getBarBounds(Element bar) {
  final vm = bar.$view!;
  double x1, x2, y1, y2;

  if (_isVertical(bar)) {
    // vertical
    final halfWidth = _num(_slot(vm, RectangleSlots.width)) / 2;
    x1 = _num(_slot(vm, RectangleSlots.x)) - halfWidth;
    x2 = _num(_slot(vm, RectangleSlots.x)) + halfWidth;
    y1 = math.min(_num(_slot(vm, RectangleSlots.y)), _num(_slot(vm, RectangleSlots.base)));
    y2 = math.max(_num(_slot(vm, RectangleSlots.y)), _num(_slot(vm, RectangleSlots.base)));
  } else {
    // horizontal bar
    final halfHeight = _num(_slot(vm, RectangleSlots.height)) / 2;
    x1 = math.min(_num(_slot(vm, RectangleSlots.x)), _num(_slot(vm, RectangleSlots.base)));
    x2 = math.max(_num(_slot(vm, RectangleSlots.x)), _num(_slot(vm, RectangleSlots.base)));
    y1 = _num(_slot(vm, RectangleSlots.y)) - halfHeight;
    y2 = _num(_slot(vm, RectangleSlots.y)) + halfHeight;
  }

  return <String, dynamic>{
    'left': x1,
    'top': y1,
    'right': x2,
    'bottom': y2,
  };
}

/// JS `Chart.elements.Rectangle`.
class Rectangle extends Element {
  Rectangle([Map<String, dynamic>? configuration]) : super(configuration);

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final ctx = $chart!.ctx!;
    final vm = $view!;
    double left, right, top, bottom, signX, signY;
    Object? borderSkipped;
    Object? borderWidth = _slot(vm, RectangleSlots.borderWidth);

    if (!jsTruthy(_slot(vm, RectangleSlots.horizontal))) {
      // bar
      left = _num(_slot(vm, RectangleSlots.x)) - _num(_slot(vm, RectangleSlots.width)) / 2;
      right = _num(_slot(vm, RectangleSlots.x)) + _num(_slot(vm, RectangleSlots.width)) / 2;
      top = _num(_slot(vm, RectangleSlots.y));
      bottom = _num(_slot(vm, RectangleSlots.base));
      signX = 1;
      signY = bottom > top ? 1 : -1;
      borderSkipped = jsOr(_slot(vm, RectangleSlots.borderSkipped), 'bottom');
    } else {
      // horizontal bar
      left = _num(_slot(vm, RectangleSlots.base));
      right = _num(_slot(vm, RectangleSlots.x));
      top = _num(_slot(vm, RectangleSlots.y)) - _num(_slot(vm, RectangleSlots.height)) / 2;
      bottom = _num(_slot(vm, RectangleSlots.y)) + _num(_slot(vm, RectangleSlots.height)) / 2;
      signX = right > left ? 1 : -1;
      signY = 1;
      borderSkipped = jsOr(_slot(vm, RectangleSlots.borderSkipped), 'left');
    }

    // Canvas doesn't allow us to stroke inside the width so we can
    // adjust the sizes to fit if we're setting a stroke on the line
    if (jsTruthy(borderWidth)) {
      // borderWidth shold be less than bar width and bar height.
      final barSize = math.min((left - right).abs(), (top - bottom).abs());
      borderWidth = _num(borderWidth) > barSize ? barSize : borderWidth;
      final halfStroke = _num(borderWidth) / 2;
      // Adjust borderWidth when bar top position is near vm.base(zero).
      final borderLeft = left + (borderSkipped != 'left' ? halfStroke * signX : 0);
      final borderRight = right + (borderSkipped != 'right' ? -halfStroke * signX : 0);
      final borderTop = top + (borderSkipped != 'top' ? halfStroke * signY : 0);
      final borderBottom = bottom + (borderSkipped != 'bottom' ? -halfStroke * signY : 0);
      // not become a vertical line?
      if (borderLeft != borderRight) {
        top = borderTop;
        bottom = borderBottom;
      }
      // not become a horizontal line?
      if (borderTop != borderBottom) {
        left = borderLeft;
        right = borderRight;
      }
    }

    ctx.beginPath();
    // PORT NOTE: the values may be `undefined` (see setContextProperty).
    canvasHelpers.setContextProperty(ctx, 'fillStyle', _slot(vm, RectangleSlots.backgroundColor));
    canvasHelpers.setContextProperty(ctx, 'strokeStyle', _slot(vm, RectangleSlots.borderColor));
    canvasHelpers.setContextProperty(ctx, 'lineWidth', borderWidth);

    // Corner points, from bottom-left to bottom-right clockwise
    // | 1 2 |
    // | 0 3 |
    final corners = <List<double>>[
      <double>[left, bottom],
      <double>[left, top],
      <double>[right, top],
      <double>[right, bottom],
    ];

    // Find first (starting) corner with fallback to 'bottom'
    final borders = <String>['bottom', 'left', 'top', 'right'];
    var startCorner = borders.indexOf(borderSkipped is String ? borderSkipped : '', 0);
    if (startCorner == -1) {
      startCorner = 0;
    }

    List<double> cornerAt(int index) {
      return corners[(startCorner + index) % 4];
    }

    // Draw rectangle from 'startCorner'
    var corner = cornerAt(0);
    ctx.moveTo(corner[0], corner[1]);

    for (var i = 1; i < 4; i++) {
      corner = cornerAt(i);
      ctx.lineTo(corner[0], corner[1]);
    }

    ctx.fill();
    if (jsTruthy(borderWidth)) {
      ctx.stroke();
    }
  }

  /// JS `height()`.
  double height() {
    final vm = $view!;
    return _num(_slot(vm, RectangleSlots.base)) - _num(_slot(vm, RectangleSlots.y));
  }

  @override
  bool inRange(num mouseX, num mouseY) {
    var inRange = false;

    if ($view != null) {
      final bounds = _getBarBounds(this);
      inRange = mouseX >= (bounds['left'] as double) &&
          mouseX <= (bounds['right'] as double) &&
          mouseY >= (bounds['top'] as double) &&
          mouseY <= (bounds['bottom'] as double);
    }

    return inRange;
  }

  @override
  bool inLabelRange(num mouseX, [num? mouseY]) {
    final me = this;
    if (me.$view == null) {
      return false;
    }

    var inRange = false;
    final bounds = _getBarBounds(me);

    if (_isVertical(me)) {
      inRange = mouseX >= (bounds['left'] as double) && mouseX <= (bounds['right'] as double);
    } else {
      // PORT NOTE: JS `undefined >= n` is false.
      final y = mouseY ?? double.nan;
      inRange = y >= (bounds['top'] as double) && y <= (bounds['bottom'] as double);
    }

    return inRange;
  }

  @override
  bool inXRange(num mouseX) {
    final bounds = _getBarBounds(this);
    return mouseX >= (bounds['left'] as double) && mouseX <= (bounds['right'] as double);
  }

  @override
  bool inYRange(num mouseY) {
    final bounds = _getBarBounds(this);
    return mouseY >= (bounds['top'] as double) && mouseY <= (bounds['bottom'] as double);
  }

  @override
  Map<String, dynamic> getCenterPoint() {
    final vm = $view!;
    Object? x, y;
    if (_isVertical(this)) {
      x = _slot(vm, RectangleSlots.x);
      y = (_num(_slot(vm, RectangleSlots.y)) + _num(_slot(vm, RectangleSlots.base))) / 2;
    } else {
      x = (_num(_slot(vm, RectangleSlots.x)) + _num(_slot(vm, RectangleSlots.base))) / 2;
      y = _slot(vm, RectangleSlots.y);
    }

    return <String, dynamic>{'x': x, 'y': y};
  }

  @override
  double getArea() {
    final vm = $view!;
    return _num(_slot(vm, RectangleSlots.width)) *
        (_num(_slot(vm, RectangleSlots.y)) - _num(_slot(vm, RectangleSlots.base))).abs();
  }

  @override
  Map<String, dynamic> tooltipPosition() {
    final vm = $view!;
    return <String, dynamic>{
      'x': _slot(vm, RectangleSlots.x),
      'y': _slot(vm, RectangleSlots.y),
    };
  }
}
