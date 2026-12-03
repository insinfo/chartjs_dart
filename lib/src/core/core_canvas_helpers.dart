// Port of Chart.js 2.6.0 `src/core/core.canvasHelpers.js`.
//
// Global Chart canvas helpers object for drawing items to canvas
//
// PORT NOTE: JS `Chart.canvasHelpers` (also aliased as `Chart.helpers.canvas`)
// is a namespace object; here each helper is a top-level function of this
// library, meant to be imported with a prefix:
//
// ```dart
// import 'core_canvas_helpers.dart' as canvasHelpers;
// canvasHelpers.drawPoint(ctx, 'circle', 3, x, y);
// ```

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import 'core_helpers.dart' as helpers;
import 'core_model.dart';

/// JS `typeof x === 'object'` for a value that may be a JS (DOM) object.
bool _isJsObject(Object? value) {
  if (value == null ||
      value is String ||
      value is num ||
      value is bool ||
      value is Map ||
      value is List ||
      value is Function) {
    return false;
  }
  // ignore: invalid_runtime_check_with_js_interop_types
  return value is JSObject;
}

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// JS `helpers.drawPoint(ctx, pointStyle, radius, x, y)`.
///
/// [pointStyle] is a style name (`'circle'`, `'triangle'`, `'rect'`,
/// `'rectRounded'`, `'rectRot'`, `'cross'`, `'crossRot'`, `'star'`, `'line'`,
/// `'dash'`) or an image (`HTMLImageElement` / `HTMLCanvasElement`).
///
/// PORT NOTE: [radius] is nullable because JS callers may pass `undefined`
/// (treated as `NaN`, so nothing is drawn).
void drawPoint(web.CanvasRenderingContext2D ctx, Object? pointStyle, num? radius, num x, num y) {
  String type;
  double edgeLength, xOffset, yOffset, height, size;

  if (_isJsObject(pointStyle)) {
    // PORT NOTE: JS `pointStyle.toString()`; called on the JS object so that
    // the check also works across frames (no `instanceof`).
    final jsStyle = pointStyle as JSObject;
    type = (jsStyle.callMethod<JSAny?>('toString'.toJS) as JSString).toDart;
    if (type == '[object HTMLImageElement]' || type == '[object HTMLCanvasElement]') {
      final width = (jsStyle.getProperty<JSNumber>('width'.toJS)).toDartDouble;
      final heightImg = (jsStyle.getProperty<JSNumber>('height'.toJS)).toDartDouble;
      ctx.drawImage(jsStyle, x - width / 2, y - heightImg / 2, width, heightImg);
      return;
    }
  }

  final r = radius == null ? double.nan : radius.toDouble();
  if (r.isNaN || r <= 0) {
    return;
  }

  switch (pointStyle) {
    case 'triangle':
      ctx.beginPath();
      edgeLength = 3 * r / math.sqrt(3);
      height = edgeLength * math.sqrt(3) / 2;
      ctx.moveTo(x - edgeLength / 2, y + height / 3);
      ctx.lineTo(x + edgeLength / 2, y + height / 3);
      ctx.lineTo(x, y - 2 * height / 3);
      ctx.closePath();
      ctx.fill();
      break;
    case 'rect':
      size = 1 / math.sqrt2 * r;
      ctx.beginPath();
      ctx.fillRect(x - size, y - size, 2 * size, 2 * size);
      ctx.strokeRect(x - size, y - size, 2 * size, 2 * size);
      break;
    case 'rectRounded':
      final offset = r / math.sqrt2;
      final leftX = x - offset;
      final topY = y - offset;
      final sideSize = math.sqrt2 * r;
      helpers.drawRoundedRectangle(ctx, leftX, topY, sideSize, sideSize, r / 2);
      ctx.fill();
      break;
    case 'rectRot':
      size = 1 / math.sqrt2 * r;
      ctx.beginPath();
      ctx.moveTo(x - size, y);
      ctx.lineTo(x, y + size);
      ctx.lineTo(x + size, y);
      ctx.lineTo(x, y - size);
      ctx.closePath();
      ctx.fill();
      break;
    case 'cross':
      ctx.beginPath();
      ctx.moveTo(x, y + r);
      ctx.lineTo(x, y - r);
      ctx.moveTo(x - r, y);
      ctx.lineTo(x + r, y);
      ctx.closePath();
      break;
    case 'crossRot':
      ctx.beginPath();
      xOffset = math.cos(math.pi / 4) * r;
      yOffset = math.sin(math.pi / 4) * r;
      ctx.moveTo(x - xOffset, y - yOffset);
      ctx.lineTo(x + xOffset, y + yOffset);
      ctx.moveTo(x - xOffset, y + yOffset);
      ctx.lineTo(x + xOffset, y - yOffset);
      ctx.closePath();
      break;
    case 'star':
      ctx.beginPath();
      ctx.moveTo(x, y + r);
      ctx.lineTo(x, y - r);
      ctx.moveTo(x - r, y);
      ctx.lineTo(x + r, y);
      xOffset = math.cos(math.pi / 4) * r;
      yOffset = math.sin(math.pi / 4) * r;
      ctx.moveTo(x - xOffset, y - yOffset);
      ctx.lineTo(x + xOffset, y + yOffset);
      ctx.moveTo(x - xOffset, y + yOffset);
      ctx.lineTo(x + xOffset, y - yOffset);
      ctx.closePath();
      break;
    case 'line':
      ctx.beginPath();
      ctx.moveTo(x - r, y);
      ctx.lineTo(x + r, y);
      ctx.closePath();
      break;
    case 'dash':
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.lineTo(x + r, y);
      ctx.closePath();
      break;
    // Default includes circle
    default:
      ctx.beginPath();
      ctx.arc(x, y, r, 0, math.pi * 2);
      ctx.closePath();
      ctx.fill();
      break;
  }

  ctx.stroke();
}

/// JS `helpers.clipArea(ctx, clipArea)`; [clipArea] is `{left, top, right, bottom}`.
void clipArea(web.CanvasRenderingContext2D ctx, Map clipArea) {
  final left = _num(clipArea['left']);
  final top = _num(clipArea['top']);
  ctx.save();
  ctx.beginPath();
  ctx.rect(left, top, _num(clipArea['right']) - left, _num(clipArea['bottom']) - top);
  ctx.clip();
}

/// JS `helpers.unclipArea(ctx)`.
void unclipArea(web.CanvasRenderingContext2D ctx) {
  ctx.restore();
}

/// JS `helpers.lineTo(ctx, previous, target, flip)`.
///
/// [previous] and [target] are element views (`{x, y, steppedLine, tension,
/// controlPointPreviousX, ...}`).
/// PORT NOTE (performance): point models are read by slot (see
/// [modelValue]); [previous] and [target] can also be plain maps.
double _pointNum(Map point, int slot) => _num(modelValue(point, pointShape, slot));

void lineTo(web.CanvasRenderingContext2D ctx, Map previous, Map target, [bool? flip]) {
  final steppedLine = modelValue(target, pointShape, PointSlots.steppedLine);
  final targetX = _pointNum(target, PointSlots.x);
  final targetY = _pointNum(target, PointSlots.y);
  if (jsTruthy(steppedLine)) {
    if (steppedLine == 'after') {
      ctx.lineTo(_pointNum(previous, PointSlots.x), targetY);
    } else {
      ctx.lineTo(targetX, _pointNum(previous, PointSlots.y));
    }
    ctx.lineTo(targetX, targetY);
    return;
  }

  if (!jsTruthy(modelValue(target, pointShape, PointSlots.tension))) {
    ctx.lineTo(targetX, targetY);
    return;
  }

  final f = flip == true;
  ctx.bezierCurveTo(
      f ? _pointNum(previous, PointSlots.controlPointPreviousX) : _pointNum(previous, PointSlots.controlPointNextX),
      f ? _pointNum(previous, PointSlots.controlPointPreviousY) : _pointNum(previous, PointSlots.controlPointNextY),
      f ? _pointNum(target, PointSlots.controlPointNextX) : _pointNum(target, PointSlots.controlPointPreviousX),
      f ? _pointNum(target, PointSlots.controlPointNextY) : _pointNum(target, PointSlots.controlPointPreviousY),
      targetX,
      targetY);
}

// PORT NOTE: `Chart.helpers.canvas = helpers;` (alias of this namespace) has
// no Dart equivalent: import this library instead.

/// PORT NOTE: Dart-only helper. JS code assigns arbitrary values to context
/// properties, including `undefined` (`ctx.lineWidth = vm.borderWidth`,
/// `ctx.fillStyle = vm.backgroundColor`), which the canvas ignores (invalid
/// value) but which is still an assignment (recorded by mock contexts). The
/// typed `package:web` setters cannot receive `undefined`, so this sets the
/// property [name] of [ctx] to [value] as-is: `null` (JS `undefined`) is
/// passed as JS `null` (also ignored by the canvas), numbers/bools as JS
/// primitives and styles through [helpers.toCanvasStyle].
void setContextProperty(web.CanvasRenderingContext2D ctx, String name, Object? value) {
  final JSAny? jsValue;
  if (value == null) {
    jsValue = null;
  } else if (value is num) {
    jsValue = value.toJS;
  } else if (value is bool) {
    jsValue = value.toJS;
  } else {
    jsValue = helpers.toCanvasStyle(value);
  }
  (ctx as JSObject).setProperty(name.toJS, jsValue);
}
