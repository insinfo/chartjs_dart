// Port of Chart.js 2.6.0 `src/core/core.helpers.js`.
//
// `Chart.helpers` is a namespace object in JS; here every helper is a
// top-level function of this library, meant to be imported with a prefix:
//
// ```dart
// import 'core_helpers.dart' as helpers;
// helpers.getValueOrDefault(x, 0);
// ```

/* global window: false */
/* global document: false */

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../color/color.dart';
import '../js_compat.dart';
import 'core_controller.dart';
import 'core_model.dart';
import 'core_scale_service.dart' as scaleService;

/// Objects whose properties can be read/written by name, like a JS object.
///
/// PORT NOTE: Dart-only. Implemented by [Element] so that `helpers.extend(element, config)`
/// (JS `helpers.extend(this, configuration)`) works.
abstract interface class PropertyBag {
  Object? getProperty(String key);
  void setProperty(String key, Object? value);
}

// -- Basic js utility methods

/// JS `helpers.each(loopable, callback, self, reverse)`.
///
/// [loopable] is a `List` (callback receives `(item, index)`) or a `Map`
/// (callback receives `(value, key)`). The callback may declare 0..2 params.
/// PORT NOTE: [self] (the JS `this` of the callback) is passed as a third
/// argument when the callback declares it (see [jsCall]).
void each(Object? loopable, Function callback, [Object? self, bool reverse = false]) {
  // Check to see if null or undefined firstly.
  int i, len;
  if (loopable is List) {
    final call = _invoker2(callback, self);
    len = loopable.length;
    if (reverse) {
      for (i = len - 1; i >= 0; i--) {
        call(loopable[i], i);
      }
    } else {
      for (i = 0; i < len; i++) {
        call(loopable[i], i);
      }
    }
  } else if (loopable is Map) {
    final call = _invoker2(callback, self);
    final keys = loopable.keys.toList();
    len = keys.length;
    for (i = 0; i < len; i++) {
      call(loopable[keys[i]], keys[i]);
    }
  }
}

/// Calls [callback] with `(a, b)` like JS `callback.call(self, a, b)`.
///
/// PORT NOTE (performance): the arity of the callback is resolved once per
/// loop instead of once per item (function type tests are costly in dart2js).
void Function(Object?, Object?) _invoker2(Function callback, Object? self) {
  if (self == null) {
    final arities = functionArities(callback);
    if (arities & 4 != 0) {
      return (a, b) => (callback as dynamic)(a, b);
    }
    if (arities & 2 != 0) {
      return (a, b) => (callback as dynamic)(a);
    }
  }
  return (a, b) => jsCall(callback, [a, b], self);
}

/// JS `helpers.clone(obj)`.
///
/// PORT NOTE: only `Map`s are deep-cloned (into `Map<String, dynamic>`) and
/// `List`s shallow-copied (into `List<dynamic>`). In JS any non-array object
/// (Date, CanvasPattern, ...) would be cloned into a plain object; here
/// other objects are kept by reference.
Map<String, dynamic> clone(Map? obj) {
  final objClone = <String, dynamic>{};
  if (obj == null) {
    return objClone;
  }
  obj.forEach((key, value) {
    if (value is List) {
      objClone[key.toString()] = List<dynamic>.of(value);
    } else if (value is Map) {
      objClone[key.toString()] = clone(value);
    } else {
      objClone[key.toString()] = value;
    }
  });
  return objClone;
}

/// JS `helpers.extend(base, ...sources)`: copies the (own, enumerable) keys of
/// every source into [base] and returns [base].
///
/// [base] is a `Map` or a [PropertyBag] (an [Element]).
T extend<T>(T base, [Map? a, Map? b, Map? c, Map? d]) {
  void setFn(Object? value, Object? key) {
    if (base is Map) {
      base[key] = value;
    } else if (base is PropertyBag) {
      base.setProperty(key.toString(), value);
    }
  }

  for (final source in [a, b, c, d]) {
    if (source != null) {
      each(source, setFn);
    }
  }
  return base;
}

/// JS `helpers.configMerge(_base, ...extensions)`.
/// Need a special merge function to chart configs since they are now grouped
Map<String, dynamic> configMerge(Map? _base, [Map? e1, Map? e2, Map? e3]) {
  final base = clone(_base);
  each([e1, e2, e3].where((e) => e != null).toList(), (Object? extension) {
    each(extension, (Object? value, Object? key) {
      final k = key as String;
      final baseHasProperty = base.containsKey(k);
      final baseVal = baseHasProperty ? base[k] : <String, dynamic>{};

      if (k == 'scales') {
        // Scale config merging is complex. Add our own function here for that
        base[k] = scaleMerge(baseVal as Map?, value as Map?);
      } else if (k == 'scale') {
        // Used in polar area & radar charts since there is only one scale
        base[k] = configMerge(baseVal as Map?,
            scaleService.getScaleDefaults((value as Map?)?['type']), value);
      } else if (baseHasProperty &&
          baseVal is Map &&
          value is Map) {
        // If we are overwriting an object with an object, do a merge of the properties.
        base[k] = configMerge(baseVal, value);
      } else {
        // can just overwrite the value in this case
        base[k] = value;
      }
    });
  });

  return base;
}

/// JS `helpers.scaleMerge(_base, extension)`.
Map<String, dynamic> scaleMerge(Map? _base, Map? extension) {
  final base = clone(_base);

  each(extension, (Object? value, Object? key) {
    final k = key as String;
    if (k == 'xAxes' || k == 'yAxes') {
      // These properties are arrays of items
      if (base.containsKey(k)) {
        each(value, (Object? valueObj, Object? index) {
          final vo = valueObj as Map;
          final i = index as int;
          final axisType = getValueOrDefault(vo['type'], k == 'xAxes' ? 'category' : 'linear');
          final axisDefaults = scaleService.getScaleDefaults(axisType);
          final list = base[k] as List;
          if (i >= list.length || !jsTruthy((list[i] as Map)['type'])) {
            list.add(configMerge(axisDefaults, vo));
          } else if (jsTruthy(vo['type']) && vo['type'] != (list[i] as Map)['type']) {
            // Type changed. Bring in the new defaults before we bring in valueObj so that valueObj can override the correct scale defaults
            list[i] = configMerge(list[i] as Map, axisDefaults, vo);
          } else {
            // Type is the same
            list[i] = configMerge(list[i] as Map, vo);
          }
        });
      } else {
        final list = <dynamic>[];
        base[k] = list;
        each(value, (Object? valueObj) {
          final vo = valueObj as Map;
          final axisType = getValueOrDefault(vo['type'], k == 'xAxes' ? 'category' : 'linear');
          list.add(configMerge(scaleService.getScaleDefaults(axisType), vo));
        });
      }
    } else if (base.containsKey(k) && base[k] is Map && value is Map) {
      // If we are overwriting an object with an object, do a merge of the properties.
      base[k] = configMerge(base[k] as Map, value);
    } else {
      // can just overwrite the value in this case
      base[k] = value;
    }
  });

  return base;
}

/// JS `helpers.getValueAtIndexOrDefault(value, index, defaultValue)`.
dynamic getValueAtIndexOrDefault(Object? value, int index, Object? defaultValue) {
  if (value == null) {
    return defaultValue;
  }

  if (value is List) {
    return index < value.length ? value[index] : defaultValue;
  }

  return value;
}

/// JS `helpers.getValueOrDefault(value, defaultValue)`.
/// PORT NOTE: Dart `null` stands for JS `undefined` (and `null`).
dynamic getValueOrDefault(Object? value, Object? defaultValue) {
  return value ?? defaultValue;
}

/// JS `helpers.indexOf(array, item)` (identity comparison like `===`).
int indexOf(List array, Object? item) {
  for (var i = 0, ilen = array.length; i < ilen; ++i) {
    if (_strictEquals(array[i], item)) {
      return i;
    }
  }
  return -1;
}

bool _strictEquals(Object? a, Object? b) {
  if (a is num && b is num) return a == b;
  if (a is String && b is String) return a == b;
  if (a is bool && b is bool) return a == b;
  return identical(a, b);
}

/// JS `a === b` for values that may be primitives or objects.
bool strictEquals(Object? a, Object? b) => _strictEquals(a, b);

/// JS `helpers.where(collection, filterCallback)`.
List<dynamic> where(Object? collection, bool Function(dynamic item) filterCallback) {
  if (collection is List) {
    return collection.where(filterCallback).toList();
  }
  final filtered = <dynamic>[];

  each(collection, (Object? item) {
    if (filterCallback(item)) {
      filtered.add(item);
    }
  });

  return filtered;
}

/// JS `helpers.findIndex(array, callback, scope)`.
int findIndex(List array, Function callback, [Object? scope]) {
  for (var i = 0, ilen = array.length; i < ilen; ++i) {
    if (jsTruthy(jsCall(callback, [array[i], i, array], scope))) {
      return i;
    }
  }
  return -1;
}

/// JS `helpers.findNextWhere(arrayToSearch, filterCallback, startIndex)`.
dynamic findNextWhere(List arrayToSearch, bool Function(dynamic) filterCallback, [int? startIndex]) {
  // Default to start of the array
  startIndex ??= -1;
  for (var i = startIndex + 1; i < arrayToSearch.length; i++) {
    final currentItem = arrayToSearch[i];
    if (filterCallback(currentItem)) {
      return currentItem;
    }
  }
  return null;
}

/// JS `helpers.findPreviousWhere(arrayToSearch, filterCallback, startIndex)`.
dynamic findPreviousWhere(List arrayToSearch, bool Function(dynamic) filterCallback, [int? startIndex]) {
  // Default to end of the array
  startIndex ??= arrayToSearch.length;
  for (var i = startIndex - 1; i >= 0; i--) {
    final currentItem = arrayToSearch[i];
    if (filterCallback(currentItem)) {
      return currentItem;
    }
  }
  return null;
}

// PORT NOTE: `helpers.inherits` (Backbone-like prototype inheritance used by
// `Chart.Element.extend`, `Chart.DatasetController.extend`, ...) is replaced
// by real Dart class inheritance and is not ported.

/// JS `helpers.noop`.
dynamic noop([Object? a, Object? b, Object? c, Object? d]) => null;

int _uid = 0;

/// JS `helpers.uid()`.
int uid() {
  return _uid++;
}

/// PORT NOTE: Dart-only. JS `array[index]` (returns `null` — JS `undefined` —
/// when out of bounds instead of throwing).
dynamic valueAt(List? list, int index) {
  if (list == null || index < 0 || index >= list.length) {
    return null;
  }
  return list[index];
}

// -- Math methods

/// JS `helpers.isNumber(n)`: `!isNaN(parseFloat(n)) && isFinite(n)`.
bool isNumber(Object? n) {
  return !parseFloat(n is bool ? null : n).isNaN && jsIsFinite(n);
}

/// JS `helpers.almostEquals(x, y, epsilon)`.
bool almostEquals(num x, num y, num epsilon) {
  return (x - y).abs() < epsilon;
}

/// JS `helpers.almostWhole(x, epsilon)`.
bool almostWhole(num x, num epsilon) {
  final rounded = jsRound(x);
  return ((rounded - epsilon) < x) && ((rounded + epsilon) > x);
}

/// JS `helpers.max(array)`.
double max(List array) {
  return array.fold<double>(double.negativeInfinity, (double max, value) {
    if (!jsIsNaN(value)) {
      return math.max(max, jsNumber(value));
    }
    return max;
  });
}

/// JS `helpers.min(array)`.
double min(List array) {
  return array.fold<double>(double.infinity, (double min, value) {
    if (!jsIsNaN(value)) {
      return math.min(min, jsNumber(value));
    }
    return min;
  });
}

/// JS `helpers.sign(x)` (`Math.sign`).
double sign(num x) => jsSign(x);

/// JS `helpers.log10(x)`.
double log10(num x) {
  final d = x.toDouble();
  // Math.log10 returns exact results for powers of 10 (Math.log(x) / Math.LN10 may not).
  final r = math.log(d) / math.ln10;
  final rounded = r.roundToDouble();
  if (rounded == r) return r;
  if ((r - rounded).abs() < 1e-12 && math.pow(10, rounded) == d) return rounded;
  return r;
}

/// JS `helpers.toRadians(degrees)`.
double toRadians(num degrees) {
  return degrees * (math.pi / 180);
}

/// JS `helpers.toDegrees(radians)`.
double toDegrees(num radians) {
  return radians * (180 / math.pi);
}

/// JS `helpers.getAngleFromPoint(centrePoint, anglePoint)`.
/// Gets the angle from vertical upright to the point about a centre.
/// Returns `{angle, distance}`.
Map<String, dynamic> getAngleFromPoint(Map centrePoint, Map anglePoint) {
  final num distanceFromXCenter = (anglePoint['x'] as num) - (centrePoint['x'] as num),
      distanceFromYCenter = (anglePoint['y'] as num) - (centrePoint['y'] as num),
      radialDistanceFromCenter = math.sqrt(
          distanceFromXCenter * distanceFromXCenter + distanceFromYCenter * distanceFromYCenter);

  var angle = math.atan2(distanceFromYCenter, distanceFromXCenter);

  if (angle < (-0.5 * math.pi)) {
    angle += 2.0 * math.pi; // make sure the returned angle is in the range of (-PI/2, 3PI/2]
  }

  return <String, dynamic>{
    'angle': angle,
    'distance': radialDistanceFromCenter,
  };
}

/// JS `helpers.distanceBetweenPoints(pt1, pt2)`.
double distanceBetweenPoints(Map pt1, Map pt2) {
  return math.sqrt(math.pow((pt2['x'] as num) - (pt1['x'] as num), 2) +
      math.pow((pt2['y'] as num) - (pt1['y'] as num), 2));
}

/// JS `helpers.aliasPixel(pixelWidth)`.
double aliasPixel(num pixelWidth) {
  return (jsMod(pixelWidth, 2) == 0) ? 0 : 0.5;
}

/// JS `helpers.splineCurve(firstPoint, middlePoint, afterPoint, t)`.
/// Returns `{previous: {x, y}, next: {x, y}}`.
Map<String, dynamic> splineCurve(Map firstPoint, Map middlePoint, Map afterPoint, num t) {
  // Props to Rob Spencer at scaled innovation for his post on splining between points
  // http://scaledinnovation.com/analytics/splines/aboutSplines.html

  // This function must also respect "skipped" points

  final previous = jsTruthy(firstPoint['skip']) ? middlePoint : firstPoint,
      current = middlePoint,
      next = jsTruthy(afterPoint['skip']) ? middlePoint : afterPoint;

  final num cx = current['x'], cy = current['y'];
  final num px = previous['x'], py = previous['y'];
  final num nx = next['x'], ny = next['y'];

  final d01 = math.sqrt(math.pow(cx - px, 2) + math.pow(cy - py, 2));
  final d12 = math.sqrt(math.pow(nx - cx, 2) + math.pow(ny - cy, 2));

  var s01 = d01 / (d01 + d12);
  var s12 = d12 / (d01 + d12);

  // If all points are the same, s01 & s02 will be inf
  s01 = s01.isNaN ? 0 : s01;
  s12 = s12.isNaN ? 0 : s12;

  final fa = t * s01; // scaling factor for triangle Ta
  final fb = t * s12;

  return <String, dynamic>{
    'previous': <String, dynamic>{
      'x': cx - fa * (nx - px),
      'y': cy - fa * (ny - py),
    },
    'next': <String, dynamic>{
      'x': cx + fb * (nx - px),
      'y': cy + fb * (ny - py),
    },
  };
}

/// [splineCurve] writing the control points straight into [model]
/// (`controlPointPreviousX/Y`, `controlPointNextX/Y`), as the line and radar
/// controllers do with its result.
///
/// PORT NOTE (performance): avoids allocating three maps per point.
void splineCurveInto(Map firstPoint, Map middlePoint, Map afterPoint, num t, Map model) {
  if (firstPoint is ElementModel &&
      middlePoint is ElementModel &&
      afterPoint is ElementModel &&
      model is ElementModel &&
      identical(middlePoint.shape, pointShape) &&
      identical(firstPoint.shape, pointShape) &&
      identical(afterPoint.shape, pointShape) &&
      identical(model.shape, pointShape)) {
    _splineCurvePoints(firstPoint, middlePoint, afterPoint, t, model);
    return;
  }
  final previous = jsTruthy(firstPoint['skip']) ? middlePoint : firstPoint,
      current = middlePoint,
      next = jsTruthy(afterPoint['skip']) ? middlePoint : afterPoint;

  final num cx = current['x'], cy = current['y'];
  final num px = previous['x'], py = previous['y'];
  final num nx = next['x'], ny = next['y'];

  final d01 = math.sqrt((cx - px) * (cx - px) + (cy - py) * (cy - py));
  final d12 = math.sqrt((nx - cx) * (nx - cx) + (ny - cy) * (ny - cy));

  var s01 = d01 / (d01 + d12);
  var s12 = d12 / (d01 + d12);

  // If all points are the same, s01 & s02 will be inf
  s01 = s01.isNaN ? 0 : s01;
  s12 = s12.isNaN ? 0 : s12;

  final fa = t * s01; // scaling factor for triangle Ta
  final fb = t * s12;

  model['controlPointPreviousX'] = cx - fa * (nx - px);
  model['controlPointPreviousY'] = cy - fa * (ny - py);
  model['controlPointNextX'] = cx + fb * (nx - px);
  model['controlPointNextY'] = cy + fb * (ny - py);
}

/// [splineCurveInto] for point models (slot access).
void _splineCurvePoints(ElementModel firstPoint, ElementModel middlePoint, ElementModel afterPoint, num t,
    ElementModel model) {
  final previous = jsTruthy(firstPoint.slot(PointSlots.skip)) ? middlePoint : firstPoint,
      current = middlePoint,
      next = jsTruthy(afterPoint.slot(PointSlots.skip)) ? middlePoint : afterPoint;

  final cx = current.slot(PointSlots.x) as num, cy = current.slot(PointSlots.y) as num;
  final px = previous.slot(PointSlots.x) as num, py = previous.slot(PointSlots.y) as num;
  final nx = next.slot(PointSlots.x) as num, ny = next.slot(PointSlots.y) as num;

  final d01 = math.sqrt((cx - px) * (cx - px) + (cy - py) * (cy - py));
  final d12 = math.sqrt((nx - cx) * (nx - cx) + (ny - cy) * (ny - cy));

  var s01 = d01 / (d01 + d12);
  var s12 = d12 / (d01 + d12);

  // If all points are the same, s01 & s02 will be inf
  s01 = s01.isNaN ? 0 : s01;
  s12 = s12.isNaN ? 0 : s12;

  final fa = t * s01; // scaling factor for triangle Ta
  final fb = t * s12;

  model
    ..setSlot(PointSlots.controlPointPreviousX, cx - fa * (nx - px))
    ..setSlot(PointSlots.controlPointPreviousY, cy - fa * (ny - py))
    ..setSlot(PointSlots.controlPointNextX, cx + fb * (nx - px))
    ..setSlot(PointSlots.controlPointNextY, cy + fb * (ny - py));
}

/// JS `helpers.EPSILON` (`Number.EPSILON || 1e-14`).
const double EPSILON = 2.220446049250313e-16;

/// JS `helpers.splineCurveMonotone(points)`.
///
/// [points] are elements (their `$model` maps are read/written).
void splineCurveMonotone(List? points) {
  // This function calculates Bézier control points in a similar way than |splineCurve|,
  // but preserves monotonicity of the provided data and ensures no local extremums are added
  // between the dataset discrete points due to the interpolation.
  // See : https://en.wikipedia.org/wiki/Monotone_cubic_interpolation

  final pointsWithTangents = (points ?? const []).map((point) {
    return <String, dynamic>{
      'model': (point as dynamic).$model as Map<String, dynamic>,
      'deltaK': 0.0,
      'mK': 0.0,
    };
  }).toList();

  // Calculate slopes (deltaK) and initialize tangents (mK)
  final pointsLen = pointsWithTangents.length;
  int i;
  Map<String, dynamic>? pointBefore, pointCurrent, pointAfter;
  for (i = 0; i < pointsLen; ++i) {
    pointCurrent = pointsWithTangents[i];
    final Map cm = pointCurrent['model'];
    if (jsTruthy(cm['skip'])) {
      continue;
    }

    pointBefore = i > 0 ? pointsWithTangents[i - 1] : null;
    pointAfter = i < pointsLen - 1 ? pointsWithTangents[i + 1] : null;
    if (pointAfter != null && !jsTruthy((pointAfter['model'] as Map)['skip'])) {
      final Map am = pointAfter['model'];
      final num slopeDeltaX = (am['x'] as num) - (cm['x'] as num);

      // In the case of two points that appear at the same x pixel, slopeDeltaX is 0
      pointCurrent['deltaK'] =
          slopeDeltaX != 0 ? ((am['y'] as num) - (cm['y'] as num)) / slopeDeltaX : 0.0;
    }

    if (pointBefore == null || jsTruthy((pointBefore['model'] as Map)['skip'])) {
      pointCurrent['mK'] = pointCurrent['deltaK'];
    } else if (pointAfter == null || jsTruthy((pointAfter['model'] as Map)['skip'])) {
      pointCurrent['mK'] = pointBefore['deltaK'];
    } else if (sign(pointBefore['deltaK'] as num) != sign(pointCurrent['deltaK'] as num)) {
      pointCurrent['mK'] = 0.0;
    } else {
      pointCurrent['mK'] =
          ((pointBefore['deltaK'] as num) + (pointCurrent['deltaK'] as num)) / 2;
    }
  }

  // Adjust tangents to ensure monotonic properties
  num alphaK, betaK, tauK, squaredMagnitude;
  for (i = 0; i < pointsLen - 1; ++i) {
    pointCurrent = pointsWithTangents[i];
    pointAfter = pointsWithTangents[i + 1];
    if (jsTruthy((pointCurrent['model'] as Map)['skip']) ||
        jsTruthy((pointAfter['model'] as Map)['skip'])) {
      continue;
    }

    if (almostEquals(pointCurrent['deltaK'] as num, 0, EPSILON)) {
      pointCurrent['mK'] = pointAfter['mK'] = 0.0;
      continue;
    }

    alphaK = (pointCurrent['mK'] as num) / (pointCurrent['deltaK'] as num);
    betaK = (pointAfter['mK'] as num) / (pointCurrent['deltaK'] as num);
    squaredMagnitude = math.pow(alphaK, 2) + math.pow(betaK, 2);
    if (squaredMagnitude <= 9) {
      continue;
    }

    tauK = 3 / math.sqrt(squaredMagnitude);
    pointCurrent['mK'] = alphaK * tauK * (pointCurrent['deltaK'] as num);
    pointAfter['mK'] = betaK * tauK * (pointCurrent['deltaK'] as num);
  }

  // Compute control points
  num deltaX;
  for (i = 0; i < pointsLen; ++i) {
    pointCurrent = pointsWithTangents[i];
    final Map<String, dynamic> cm = pointCurrent['model'];
    if (jsTruthy(cm['skip'])) {
      continue;
    }

    pointBefore = i > 0 ? pointsWithTangents[i - 1] : null;
    pointAfter = i < pointsLen - 1 ? pointsWithTangents[i + 1] : null;
    final num mK = pointCurrent['mK'];
    if (pointBefore != null && !jsTruthy((pointBefore['model'] as Map)['skip'])) {
      deltaX = ((cm['x'] as num) - ((pointBefore['model'] as Map)['x'] as num)) / 3;
      cm['controlPointPreviousX'] = (cm['x'] as num) - deltaX;
      cm['controlPointPreviousY'] = (cm['y'] as num) - deltaX * mK;
    }
    if (pointAfter != null && !jsTruthy((pointAfter['model'] as Map)['skip'])) {
      deltaX = (((pointAfter['model'] as Map)['x'] as num) - (cm['x'] as num)) / 3;
      cm['controlPointNextX'] = (cm['x'] as num) + deltaX;
      cm['controlPointNextY'] = (cm['y'] as num) + deltaX * mK;
    }
  }
}

/// JS `helpers.nextItem(collection, index, loop)`.
dynamic nextItem(List collection, int index, [bool loop = false]) {
  if (loop) {
    return index >= collection.length - 1 ? valueAt(collection, 0) : valueAt(collection, index + 1);
  }
  return index >= collection.length - 1
      ? valueAt(collection, collection.length - 1)
      : valueAt(collection, index + 1);
}

/// JS `helpers.previousItem(collection, index, loop)`.
dynamic previousItem(List collection, int index, [bool loop = false]) {
  if (loop) {
    return index <= 0 ? valueAt(collection, collection.length - 1) : valueAt(collection, index - 1);
  }
  return index <= 0 ? valueAt(collection, 0) : valueAt(collection, index - 1);
}

/// JS `helpers.niceNum(range, round)`.
/// Implementation of the nice number algorithm used in determining where axis labels will go
double niceNum(num range, bool round) {
  final exponent = log10(range).floorToDouble();
  final fraction = range / math.pow(10, exponent);
  double niceFraction;

  if (round) {
    if (fraction < 1.5) {
      niceFraction = 1;
    } else if (fraction < 3) {
      niceFraction = 2;
    } else if (fraction < 7) {
      niceFraction = 5;
    } else {
      niceFraction = 10;
    }
  } else if (fraction <= 1.0) {
    niceFraction = 1;
  } else if (fraction <= 2) {
    niceFraction = 2;
  } else if (fraction <= 5) {
    niceFraction = 5;
  } else {
    niceFraction = 10;
  }

  return niceFraction * math.pow(10, exponent);
}

/// JS `helpers.easingEffects`.
/// Easing functions adapted from Robert Penner's easing equations
/// http://www.robertpenner.com/easing/
final Map<String, double Function(double t)> easingEffects = <String, double Function(double)>{
  'linear': (double t) {
    return t;
  },
  'easeInQuad': (double t) {
    return t * t;
  },
  'easeOutQuad': (double t) {
    return -1 * t * (t - 2);
  },
  'easeInOutQuad': (double t) {
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * t * t;
    }
    return -1 / 2 * ((--t) * (t - 2) - 1);
  },
  'easeInCubic': (double t) {
    return t * t * t;
  },
  'easeOutCubic': (double t) {
    return 1 * ((t = t / 1 - 1) * t * t + 1);
  },
  'easeInOutCubic': (double t) {
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * t * t * t;
    }
    return 1 / 2 * ((t -= 2) * t * t + 2);
  },
  'easeInQuart': (double t) {
    return t * t * t * t;
  },
  'easeOutQuart': (double t) {
    return -1 * ((t = t / 1 - 1) * t * t * t - 1);
  },
  'easeInOutQuart': (double t) {
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * t * t * t * t;
    }
    return -1 / 2 * ((t -= 2) * t * t * t - 2);
  },
  'easeInQuint': (double t) {
    return 1 * (t /= 1) * t * t * t * t;
  },
  'easeOutQuint': (double t) {
    return 1 * ((t = t / 1 - 1) * t * t * t * t + 1);
  },
  'easeInOutQuint': (double t) {
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * t * t * t * t * t;
    }
    return 1 / 2 * ((t -= 2) * t * t * t * t + 2);
  },
  'easeInSine': (double t) {
    return -1 * math.cos(t / 1 * (math.pi / 2)) + 1;
  },
  'easeOutSine': (double t) {
    return 1 * math.sin(t / 1 * (math.pi / 2));
  },
  'easeInOutSine': (double t) {
    return -1 / 2 * (math.cos(math.pi * t / 1) - 1);
  },
  'easeInExpo': (double t) {
    return (t == 0) ? 1 : 1 * math.pow(2, 10 * (t / 1 - 1)).toDouble();
  },
  'easeOutExpo': (double t) {
    return (t == 1) ? 1 : 1 * (-math.pow(2, -10 * t / 1) + 1);
  },
  'easeInOutExpo': (double t) {
    if (t == 0) {
      return 0;
    }
    if (t == 1) {
      return 1;
    }
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * math.pow(2, 10 * (t - 1));
    }
    return 1 / 2 * (-math.pow(2, -10 * --t) + 2);
  },
  'easeInCirc': (double t) {
    if (t >= 1) {
      return t;
    }
    return -1 * (math.sqrt(1 - (t /= 1) * t) - 1);
  },
  'easeOutCirc': (double t) {
    return 1 * math.sqrt(1 - (t = t / 1 - 1) * t);
  },
  'easeInOutCirc': (double t) {
    if ((t /= 1 / 2) < 1) {
      return -1 / 2 * (math.sqrt(1 - t * t) - 1);
    }
    return 1 / 2 * (math.sqrt(1 - (t -= 2) * t) + 1);
  },
  'easeInElastic': (double t) {
    var s = 1.70158;
    var p = 0.0;
    var a = 1.0;
    if (t == 0) {
      return 0;
    }
    if ((t /= 1) == 1) {
      return 1;
    }
    if (p == 0) {
      p = 1 * 0.3;
    }
    if (a < 1.abs()) {
      a = 1;
      s = p / 4;
    } else {
      s = p / (2 * math.pi) * math.asin(1 / a);
    }
    return -(a * math.pow(2, 10 * (t -= 1)) * math.sin((t * 1 - s) * (2 * math.pi) / p));
  },
  'easeOutElastic': (double t) {
    var s = 1.70158;
    var p = 0.0;
    var a = 1.0;
    if (t == 0) {
      return 0;
    }
    if ((t /= 1) == 1) {
      return 1;
    }
    if (p == 0) {
      p = 1 * 0.3;
    }
    if (a < 1.abs()) {
      a = 1;
      s = p / 4;
    } else {
      s = p / (2 * math.pi) * math.asin(1 / a);
    }
    return a * math.pow(2, -10 * t) * math.sin((t * 1 - s) * (2 * math.pi) / p) + 1;
  },
  'easeInOutElastic': (double t) {
    var s = 1.70158;
    var p = 0.0;
    var a = 1.0;
    if (t == 0) {
      return 0;
    }
    if ((t /= 1 / 2) == 2) {
      return 1;
    }
    if (p == 0) {
      p = 1 * (0.3 * 1.5);
    }
    if (a < 1.abs()) {
      a = 1;
      s = p / 4;
    } else {
      s = p / (2 * math.pi) * math.asin(1 / a);
    }
    if (t < 1) {
      return -0.5 * (a * math.pow(2, 10 * (t -= 1)) * math.sin((t * 1 - s) * (2 * math.pi) / p));
    }
    return a * math.pow(2, -10 * (t -= 1)) * math.sin((t * 1 - s) * (2 * math.pi) / p) * 0.5 + 1;
  },
  'easeInBack': (double t) {
    const s = 1.70158;
    return 1 * (t /= 1) * t * ((s + 1) * t - s);
  },
  'easeOutBack': (double t) {
    const s = 1.70158;
    return 1 * ((t = t / 1 - 1) * t * ((s + 1) * t + s) + 1);
  },
  'easeInOutBack': (double t) {
    var s = 1.70158;
    if ((t /= 1 / 2) < 1) {
      return 1 / 2 * (t * t * (((s *= (1.525)) + 1) * t - s));
    }
    return 1 / 2 * ((t -= 2) * t * (((s *= (1.525)) + 1) * t + s) + 2);
  },
  'easeInBounce': (double t) {
    return 1 - easingEffects['easeOutBounce']!(1 - t);
  },
  'easeOutBounce': (double t) {
    if ((t /= 1) < (1 / 2.75)) {
      return 1 * (7.5625 * t * t);
    } else if (t < (2 / 2.75)) {
      return 1 * (7.5625 * (t -= (1.5 / 2.75)) * t + 0.75);
    } else if (t < (2.5 / 2.75)) {
      return 1 * (7.5625 * (t -= (2.25 / 2.75)) * t + 0.9375);
    }
    return 1 * (7.5625 * (t -= (2.625 / 2.75)) * t + 0.984375);
  },
  'easeInOutBounce': (double t) {
    if (t < 1 / 2) {
      return easingEffects['easeInBounce']!(t * 2) * 0.5;
    }
    return easingEffects['easeOutBounce']!(t * 2 - 1) * 0.5 + 1 * 0.5;
  },
};

/// JS `helpers.requestAnimFrame(callback)`.
/// Request animation polyfill - http://www.paulirish.com/2011/requestanimationframe-for-smart-animating/
int requestAnimFrame(void Function() callback) {
  return web.window.requestAnimationFrame(((JSNumber _) {
    callback();
  }).toJS);
}

// -- DOM methods

/// JS `helpers.getRelativePosition(evt, chart)`. Returns `{x, y}`.
///
/// [evt] is a native `web.Event` (mouse or touch).
Map<String, dynamic> getRelativePosition(web.Event evt, Chart chart) {
  double mouseX, mouseY;
  final e = evt;
  final canvas = (evt.currentTarget ?? evt.srcElement) as web.HTMLCanvasElement;
  final boundingRect = canvas.getBoundingClientRect();

  // PORT NOTE: JS reads `e.touches` (duck typing); `isA<web.TouchEvent>()`
  // would be an `instanceof` check, which fails for events of another frame.
  final touchesProp = (e as JSObject).getProperty<JSAny?>('touches'.toJS);
  final touches = touchesProp != null && touchesProp.typeofEquals('object')
      ? touchesProp as web.TouchList
      : null;
  if (touches != null && touches.length > 0) {
    mouseX = touches.item(0)!.clientX;
    mouseY = touches.item(0)!.clientY;
  } else {
    // PORT NOTE: read as JS numbers (not through the `int` typed
    // `MouseEvent.clientX` getter): the value may be fractional (CSSOM View
    // `double`, or plain objects used as events), which dart2js rejects as `int`.
    final me = e as JSObject;
    mouseX = me.getProperty<JSNumber>('clientX'.toJS).toDartDouble;
    mouseY = me.getProperty<JSNumber>('clientY'.toJS).toDartDouble;
  }

  // Scale mouse coordinates into canvas coordinates
  // by following the pattern laid out by 'jerryj' in the comments of
  // http://www.html5canvastutorials.com/advanced/html5-canvas-mouse-coordinates/
  final paddingLeft = parseFloat(getStyle(canvas, 'padding-left'));
  final paddingTop = parseFloat(getStyle(canvas, 'padding-top'));
  final paddingRight = parseFloat(getStyle(canvas, 'padding-right'));
  final paddingBottom = parseFloat(getStyle(canvas, 'padding-bottom'));
  final width = boundingRect.right - boundingRect.left - paddingLeft - paddingRight;
  final height = boundingRect.bottom - boundingRect.top - paddingTop - paddingBottom;

  // We divide by the current device pixel ratio, because the canvas is scaled up by that amount in each direction. However
  // the backend model is in unscaled coordinates. Since we are going to deal with our model coordinates, we go back here
  mouseX = jsRound((mouseX - boundingRect.left - paddingLeft) /
      (width) *
      canvas.width /
      chart.currentDevicePixelRatio);
  mouseY = jsRound((mouseY - boundingRect.top - paddingTop) /
      (height) *
      canvas.height /
      chart.currentDevicePixelRatio);

  return <String, dynamic>{
    'x': mouseX,
    'y': mouseY,
  };
}

/// JS `helpers.addEvent(node, eventType, method)`.
void addEvent(web.EventTarget node, String eventType, JSFunction method) {
  node.addEventListener(eventType, method);
}

/// JS `helpers.removeEvent(node, eventType, handler)`.
void removeEvent(web.EventTarget node, String eventType, JSFunction handler) {
  node.removeEventListener(eventType, handler, false.toJS);
}

/// Private helper function to convert max-width/max-height values that may be percentages into a number
double _parseMaxStyle(String styleValue, web.Element node, String parentProperty) {
  double valueInPixels;
  valueInPixels = jsParseInt(styleValue, 10);

  if (styleValue.contains('%')) {
    // percentage * size in dimension
    final parent = node.parentNode as web.Element;
    final size = parentProperty == 'clientWidth' ? parent.clientWidth : parent.clientHeight;
    valueInPixels = valueInPixels / 100 * size;
  }

  return valueInPixels;
}

/// Returns if the given value contains an effective constraint.
bool _isConstrainedValue(String? value) {
  return value != null && value != '' && value != 'none';
}

/// Private helper to get a constraint dimension
/// @param domNode : the node to check the constraint on
/// @param maxStyle : the style that defines the maximum for the direction we are using (maxWidth / maxHeight)
/// @param percentageProperty : property of parent to use when calculating width as a percentage
/// @see http://www.nathanaeljones.com/blog/2013/reading-max-width-cross-browser
///
/// Returns a `double` or the string `'none'`.
Object _getConstraintDimension(web.Node domNode, String maxStyle, String percentageProperty) {
  final view = web.window;
  final parentNode = domNode.parentNode;

  // PORT NOTE: local patch present in the rava bundle ("isaque adicionou isso
  // para compatiblidade com canvas2svg.js"): when the node is not a DOM
  // Element, use the canvas found inside the parent node.
  if (!domNode.isA<web.Element>()) {
    domNode = (parentNode as web.Element).querySelector('canvas')!;
  }

  final constrainedNode = view
      .getComputedStyle(domNode as web.Element)
      .getPropertyValue(maxStyle);
  final constrainedContainer = view
      .getComputedStyle(parentNode as web.Element)
      .getPropertyValue(maxStyle);
  final hasCNode = _isConstrainedValue(constrainedNode);
  final hasCContainer = _isConstrainedValue(constrainedContainer);
  const infinity = double.infinity;

  if (hasCNode || hasCContainer) {
    return math.min(
        hasCNode ? _parseMaxStyle(constrainedNode, domNode, percentageProperty) : infinity,
        hasCContainer
            ? _parseMaxStyle(constrainedContainer, parentNode, percentageProperty)
            : infinity);
  }

  return 'none';
}

/// JS `helpers.getConstraintWidth(domNode)`.
/// returns Number or 'none' if no constraint
Object getConstraintWidth(web.Node domNode) {
  return _getConstraintDimension(domNode, 'max-width', 'clientWidth');
}

/// JS `helpers.getConstraintHeight(domNode)`.
/// returns Number or 'none' if no constraint
Object getConstraintHeight(web.Node domNode) {
  return _getConstraintDimension(domNode, 'max-height', 'clientHeight');
}

/// JS `helpers.getMaximumWidth(domNode)`.
double getMaximumWidth(web.Node domNode) {
  final container = domNode.parentNode as web.Element;
  final paddingLeft = jsParseInt(getStyle(container, 'padding-left'), 10);
  final paddingRight = jsParseInt(getStyle(container, 'padding-right'), 10);
  final w = container.clientWidth - paddingLeft - paddingRight;
  final cw = getConstraintWidth(domNode);
  return jsIsNaN(cw) ? w : math.min(w, cw as double);
}

/// JS `helpers.getMaximumHeight(domNode)`.
double getMaximumHeight(web.Node domNode) {
  final container = domNode.parentNode as web.Element;
  final paddingTop = jsParseInt(getStyle(container, 'padding-top'), 10);
  final paddingBottom = jsParseInt(getStyle(container, 'padding-bottom'), 10);
  final h = container.clientHeight - paddingTop - paddingBottom;
  final ch = getConstraintHeight(domNode);
  return jsIsNaN(ch) ? h : math.min(h, ch as double);
}

/// JS `helpers.getStyle(el, property)`.
String getStyle(web.Element el, String property) {
  return web.window.getComputedStyle(el, null).getPropertyValue(property);
}

/// JS `helpers.retinaScale(chart)`.
void retinaScale(Chart chart) {
  final pixelRatio = chart.currentDevicePixelRatio = jsTruthy(web.window.devicePixelRatio)
      ? web.window.devicePixelRatio.toDouble()
      : 1.0;
  if (pixelRatio == 1) {
    return;
  }

  final canvas = chart.canvas!;
  final height = chart.height!;
  final width = chart.width!;

  canvas.height = (height * pixelRatio).toInt();
  canvas.width = (width * pixelRatio).toInt();
  chart.ctx!.scale(pixelRatio, pixelRatio);

  // If no style has been set on the canvas, the render size is used as display size,
  // making the chart visually bigger, so let's enforce it to the "correct" values.
  // See https://github.com/chartjs/Chart.js/issues/3575
  canvas.style.height = '${jsToString(height)}px';
  canvas.style.width = '${jsToString(width)}px';
}

// -- Canvas methods

/// JS `helpers.clear(chart)`.
void clear(Chart chart) {
  chart.ctx!.clearRect(0, 0, chart.width!, chart.height!);
}

/// JS `helpers.fontString(pixelSize, fontStyle, fontFamily)`.
String fontString(Object? pixelSize, Object? fontStyle, Object? fontFamily) {
  return '${jsToString(fontStyle)} ${jsToString(pixelSize)}px ${jsToString(fontFamily)}';
}

/// JS `helpers.longestText(ctx, font, arrayOfThings, cache)`.
///
/// [cache] is a `Map` (`{data, garbageCollect, font}`) kept by the caller.
double longestText(web.CanvasRenderingContext2D ctx, String font, List arrayOfThings,
    [Map<String, dynamic>? cache]) {
  cache = cache ?? <String, dynamic>{};
  var data = (cache['data'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  var gc = (cache['garbageCollect'] ??= <dynamic>[]) as List;

  if (cache['font'] != font) {
    data = cache['data'] = <String, dynamic>{};
    gc = cache['garbageCollect'] = <dynamic>[];
    cache['font'] = font;
  }

  ctx.font = font;
  double longest = 0;
  each(arrayOfThings, (Object? thing) {
    // Undefined strings and arrays should not be measured
    if (thing != null && thing is! List) {
      longest = measureText(ctx, data, gc, longest, thing);
    } else if (thing is List) {
      // if it is an array lets measure each element
      // to do maybe simplify this function a bit so we can do this more recursively?
      each(thing, (Object? nestedThing) {
        // Undefined strings and arrays should not be measured
        if (nestedThing != null && nestedThing is! List) {
          longest = measureText(ctx, data, gc, longest, nestedThing);
        }
      });
    }
  });

  final gcLen = gc.length / 2;
  if (gcLen > arrayOfThings.length) {
    for (var i = 0; i < gcLen; i++) {
      data.remove(jsToString(gc[i]));
    }
    gc.removeRange(0, math.min(gcLen.floor(), gc.length));
  }
  return longest;
}

/// JS `helpers.measureText(ctx, data, gc, longest, string)`.
double measureText(web.CanvasRenderingContext2D ctx, Map<String, dynamic> data, List gc,
    double longest, Object? string) {
  final key = jsToString(string);
  var textWidth = data[key] as num?;
  if (!jsTruthy(textWidth)) {
    textWidth = data[key] = ctx.measureText(key).width;
    gc.add(string);
  }
  if (textWidth! > longest) {
    longest = textWidth.toDouble();
  }
  return longest;
}

/// JS `helpers.numberOfLabelLines(arrayOfThings)`.
int numberOfLabelLines(List arrayOfThings) {
  var numberOfLines = 1;
  each(arrayOfThings, (Object? thing) {
    if (thing is List) {
      if (thing.length > numberOfLines) {
        numberOfLines = thing.length;
      }
    }
  });
  return numberOfLines;
}

/// JS `helpers.drawRoundedRectangle(ctx, x, y, width, height, radius)`.
void drawRoundedRectangle(
    web.CanvasRenderingContext2D ctx, num x, num y, num width, num height, num radius) {
  ctx.beginPath();
  ctx.moveTo(x + radius, y);
  ctx.lineTo(x + width - radius, y);
  ctx.quadraticCurveTo(x + width, y, x + width, y + radius);
  ctx.lineTo(x + width, y + height - radius);
  ctx.quadraticCurveTo(x + width, y + height, x + width - radius, y + height);
  ctx.lineTo(x + radius, y + height);
  ctx.quadraticCurveTo(x, y + height, x, y + height - radius);
  ctx.lineTo(x, y + radius);
  ctx.quadraticCurveTo(x, y, x + radius, y);
  ctx.closePath();
}

/// JS `helpers.color(value)` → chartjs-color `Color`.
Color color(Object? value) {
  /* global CanvasGradient */
  if (isCanvasGradient(value)) {
    value = Chart.defaults['global']['defaultColor'];
  }

  return Color(value);
}

/// JS `helpers.isArray(obj)`.
bool isArray(Object? obj) {
  return obj is List;
}

/// JS `helpers.arrayEquals(a0, a1)`.
/// ! @see http://stackoverflow.com/a/14853974
bool arrayEquals(List? a0, List? a1) {
  int i, ilen;
  Object? v0, v1;

  if (a0 == null || a1 == null || a0.length != a1.length) {
    return false;
  }

  ilen = a0.length;
  for (i = 0; i < ilen; ++i) {
    v0 = a0[i];
    v1 = a1[i];

    if (v0 is List && v1 is List) {
      if (!arrayEquals(v0, v1)) {
        return false;
      }
    } else if (!_strictEquals(v0, v1)) {
      // NOTE: two different object instances will never be equal: {x:20} != {x:20}
      return false;
    }
  }

  return true;
}

/// JS `helpers.callback(fn, args, thisArg)`.
///
/// PORT NOTE: see [jsCall]: [thisArg] is passed as an extra trailing argument.
/// Returns the callback result (the JS version returns `undefined`).
dynamic callback(Object? fn, [List<Object?> args = const [], Object? thisArg]) {
  if (fn is Function) {
    return jsCall(fn, args, thisArg);
  }
  return null;
}

/// JS `helpers.getHoverColor(colorValue)`.
Object? getHoverColor(Object? colorValue) {
  /* global CanvasPattern */
  return isCanvasPattern(colorValue)
      ? colorValue
      : color(colorValue).saturate(0.5).darken(0.1).rgbString();
}

/// Provided for backward compatibility, use Chart.helpers#callback instead.
/// @function Chart.helpers#callCallback
/// @deprecated since version 2.6.0
/// @todo remove at version 3
dynamic callCallback(Object? fn, [List<Object?> args = const [], Object? thisArg]) =>
    callback(fn, args, thisArg);

// -- PORT NOTE: Dart-only canvas interop helpers.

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

/// JS `value instanceof CanvasPattern`.
bool isCanvasPattern(Object? value) {
  return _isJsObject(value) && (value as JSObject).instanceOfString('CanvasPattern');
}

/// JS `value instanceof CanvasGradient`.
bool isCanvasGradient(Object? value) {
  return _isJsObject(value) && (value as JSObject).instanceOfString('CanvasGradient');
}

/// Converts a Chart.js style value (`String`, `CanvasGradient`,
/// `CanvasPattern`, [Color], number) to the `JSAny` expected by
/// `ctx.fillStyle` / `ctx.strokeStyle`.
JSAny toCanvasStyle(Object? value) {
  if (value == null) {
    // JS assigning `undefined` to fillStyle is ignored; use black like the canvas default.
    return '#000000'.toJS;
  }
  if (value is String) {
    return value.toJS;
  }
  if (value is Color) {
    return value.rgbString().toString().toJS;
  }
  if (value is num || value is bool) {
    return jsToString(value).toJS;
  }
  // ignore: invalid_runtime_check_with_js_interop_types
  if (value is JSAny) {
    return value;
  }
  return value.toString().toJS;
}

/// Reads `ctx.fillStyle` / `ctx.strokeStyle` back as a Dart value (`String`
/// for colors, the JS object for gradients/patterns).
Object? fromCanvasStyle(JSAny? value) {
  if (value == null) return null;
  if (value.isA<JSString>()) {
    return (value as JSString).toDart;
  }
  return value;
}

// ---------------------------------------------------------------------------
// PORT NOTE: Dart generic covariance. A user map literal such as
// `{'datasets': [...]}` is inferred as `Map<String, List<...>>`, and writing
// any other value into it (as Chart.js does with `data.labels = []`) throws at
// runtime. These helpers detect containers that accept any value and make a
// shallow `<String, dynamic>` / `<dynamic>` copy only when needed, so the
// identity of well-typed user objects is kept.
//
// The detection probes an empty list created with the container's own
// element type (`take(0).toList()`), so the user's object is never touched.
// ---------------------------------------------------------------------------

final Object _probeValue = Object();

bool _acceptsAnything(List<dynamic> probe, Object? value) {
  try {
    probe.add(value);
    return true;
  } on TypeError {
    return false;
  }
}

/// Whether [map] accepts any `String` key and any value.
bool isWritableMap(Object? map) =>
    map is Map &&
    _acceptsAnything(map.keys.take(0).toList(), '') &&
    _acceptsAnything(map.values.take(0).toList(), _probeValue) &&
    _acceptsAnything(map.values.take(0).toList(), null);

/// Whether [list] accepts any element.
bool isWritableList(Object? list) =>
    list is List &&
    _acceptsAnything(list.take(0).toList(), _probeValue) &&
    _acceptsAnything(list.take(0).toList(), null);

/// Returns [map] itself when it accepts any value, otherwise a shallow
/// `Map<String, dynamic>` copy of it.
Map<String, dynamic> writableMap(Map map) {
  if (map is Map<String, dynamic> && isWritableMap(map)) {
    return map;
  }
  return <String, dynamic>{
    for (final entry in map.entries) '${entry.key}': entry.value,
  };
}

/// Returns [list] itself when it accepts any element, otherwise a shallow
/// `List<dynamic>` copy of it.
List<dynamic> writableList(List list) {
  if (isWritableList(list)) {
    return list;
  }
  return List<dynamic>.of(list);
}

/// Whether [list] can receive [value] (as `list[i] = value`).
bool acceptsValue(List list, Object? value) =>
    _acceptsAnything(list.take(0).toList(), value);
