// Element models with a fixed shape (not in Chart.js).
//
// PORT NOTE (performance): Chart.js keeps the state of each data element in
// small object literals (`_model`, `_view`, `_start`), which V8 stores with a
// hidden class. Ported as `Map<String, dynamic>`, every point of every update
// paid a hash table insertion per key (dart2js keeps the tables of
// `LinkedHashMap` in dictionary mode), and every read a hash lookup.
//
// [ElementModel] is still a `Map<String, dynamic>` (code that reads or writes
// models by key keeps working, unknown keys included), but the keys of its
// [ModelShape] live in a fixed-size array: creating, copying and
// interpolating a model does no hashing, and hot code reads and writes the
// slots by index ([slot] / [setSlot], with the constants of [PointSlots],
// [RectangleSlots] and [ArcSlots]).

import 'dart:collection';

import '../color/color.dart';
import 'core_helpers.dart' as helpers;

/// The keys of a kind of [ElementModel], and their slot index.
class ModelShape {
  /// A shape with the given [keys] (slot `i` holds `keys[i]`).
  ///
  /// [slotOf] returns the slot of a key, or -1; by default it looks the key
  /// up in a map. The built-in shapes use a `switch` on the key instead
  /// (string literals compare by identity first, faster than hashing them).
  ModelShape(this.name, List<String> keys, [int Function(Object? key)? slotOf])
      : keys = List<String>.unmodifiable(keys),
        length = keys.length,
        slotOf = slotOf ?? _mapLookup(keys) {
    assert(length <= 30, 'at most 30 slots (presence bit mask)');
    assert(() {
      for (var i = 0; i < length; ++i) {
        if (this.slotOf(keys[i]) != i) {
          return false;
        }
      }
      return true;
    }(), 'slotOf does not match keys');
  }

  static int Function(Object? key) _mapLookup(List<String> keys) {
    final slots = <String, int>{for (var i = 0; i < keys.length; ++i) keys[i]: i};
    return (key) => slots[key] ?? -1;
  }

  /// Name of the shape (for debugging).
  final String name;

  /// Slot index -> key.
  final List<String> keys;

  /// Key -> slot index (-1 when the key is not in the shape).
  final int Function(Object? key) slotOf;

  /// Number of slots.
  final int length;

  @override
  String toString() => 'ModelShape($name)';
}

/// Slots of the models of points (line, radar, bubble and scatter charts).
abstract final class PointSlots {
  static const int x = 0;
  static const int y = 1;
  static const int skip = 2;
  static const int radius = 3;
  static const int pointStyle = 4;
  static const int backgroundColor = 5;
  static const int borderColor = 6;
  static const int borderWidth = 7;
  static const int tension = 8;
  static const int steppedLine = 9;
  static const int hitRadius = 10;
  static const int controlPointPreviousX = 11;
  static const int controlPointPreviousY = 12;
  static const int controlPointNextX = 13;
  static const int controlPointNextY = 14;
}

/// Shape of the models of points.
final ModelShape pointShape = ModelShape(
    'point',
    const <String>[
      'x',
      'y',
      'skip',
      'radius',
      'pointStyle',
      'backgroundColor',
      'borderColor',
      'borderWidth',
      'tension',
      'steppedLine',
      'hitRadius',
      'controlPointPreviousX',
      'controlPointPreviousY',
      'controlPointNextX',
      'controlPointNextY',
    ],
    _pointSlot);

int _pointSlot(Object? key) => switch (key) {
      'x' => PointSlots.x,
      'y' => PointSlots.y,
      'skip' => PointSlots.skip,
      'radius' => PointSlots.radius,
      'pointStyle' => PointSlots.pointStyle,
      'backgroundColor' => PointSlots.backgroundColor,
      'borderColor' => PointSlots.borderColor,
      'borderWidth' => PointSlots.borderWidth,
      'tension' => PointSlots.tension,
      'steppedLine' => PointSlots.steppedLine,
      'hitRadius' => PointSlots.hitRadius,
      'controlPointPreviousX' => PointSlots.controlPointPreviousX,
      'controlPointPreviousY' => PointSlots.controlPointPreviousY,
      'controlPointNextX' => PointSlots.controlPointNextX,
      'controlPointNextY' => PointSlots.controlPointNextY,
      _ => -1,
    };

/// Slots of the models of bars.
abstract final class RectangleSlots {
  static const int datasetLabel = 0;
  static const int label = 1;
  static const int borderSkipped = 2;
  static const int backgroundColor = 3;
  static const int borderColor = 4;
  static const int borderWidth = 5;
  static const int horizontal = 6;
  static const int base = 7;
  static const int x = 8;
  static const int y = 9;
  static const int width = 10;
  static const int height = 11;
}

/// Shape of the models of bars.
final ModelShape rectangleShape = ModelShape(
    'rectangle',
    const <String>[
      'datasetLabel',
      'label',
      'borderSkipped',
      'backgroundColor',
      'borderColor',
      'borderWidth',
      'horizontal',
      'base',
      'x',
      'y',
      'width',
      'height',
    ],
    _rectangleSlot);

int _rectangleSlot(Object? key) => switch (key) {
      'datasetLabel' => RectangleSlots.datasetLabel,
      'label' => RectangleSlots.label,
      'borderSkipped' => RectangleSlots.borderSkipped,
      'backgroundColor' => RectangleSlots.backgroundColor,
      'borderColor' => RectangleSlots.borderColor,
      'borderWidth' => RectangleSlots.borderWidth,
      'horizontal' => RectangleSlots.horizontal,
      'base' => RectangleSlots.base,
      'x' => RectangleSlots.x,
      'y' => RectangleSlots.y,
      'width' => RectangleSlots.width,
      'height' => RectangleSlots.height,
      _ => -1,
    };

/// Slots of the models of arcs (doughnut, pie and polar area charts).
abstract final class ArcSlots {
  static const int x = 0;
  static const int y = 1;
  static const int startAngle = 2;
  static const int endAngle = 3;
  static const int circumference = 4;
  static const int outerRadius = 5;
  static const int innerRadius = 6;
  static const int label = 7;
  static const int backgroundColor = 8;
  static const int borderColor = 9;
  static const int borderWidth = 10;
}

/// Shape of the models of arcs.
final ModelShape arcShape = ModelShape(
    'arc',
    const <String>[
      'x',
      'y',
      'startAngle',
      'endAngle',
      'circumference',
      'outerRadius',
      'innerRadius',
      'label',
      'backgroundColor',
      'borderColor',
      'borderWidth',
    ],
    _arcSlot);

int _arcSlot(Object? key) => switch (key) {
      'x' => ArcSlots.x,
      'y' => ArcSlots.y,
      'startAngle' => ArcSlots.startAngle,
      'endAngle' => ArcSlots.endAngle,
      'circumference' => ArcSlots.circumference,
      'outerRadius' => ArcSlots.outerRadius,
      'innerRadius' => ArcSlots.innerRadius,
      'label' => ArcSlots.label,
      'backgroundColor' => ArcSlots.backgroundColor,
      'borderColor' => ArcSlots.borderColor,
      'borderWidth' => ArcSlots.borderWidth,
      _ => -1,
    };

/// A `Map<String, dynamic>` whose [shape] keys are stored in slots.
///
/// Like a JS object, a key is either present (possibly with a `null` value,
/// JS `undefined`) or absent; absent keys read as `null`. Keys outside the
/// shape are kept in a regular map.
class ElementModel extends MapBase<String, dynamic> {
  /// An empty model of the given [shape].
  ElementModel(this.shape) : _values = List<Object?>.filled(shape.length, null);

  ElementModel._copy(ElementModel other)
      : shape = other.shape,
        _values = List<Object?>.of(other._values, growable: false),
        _present = other._present,
        _extra = other._extra == null ? null : Map<String, dynamic>.of(other._extra!);

  /// The keys stored in slots.
  final ModelShape shape;

  final List<Object?> _values;

  /// Bit `i` set when slot `i` is present.
  int _present = 0;

  /// Keys outside the shape.
  Map<String, dynamic>? _extra;

  /// The value of slot [index] (`null` when absent).
  Object? slot(int index) => _values[index];

  /// Sets slot [index] (and makes it present).
  void setSlot(int index, Object? value) {
    _values[index] = value;
    _present |= 1 << index;
  }

  /// Whether slot [index] is present.
  bool hasSlot(int index) => _present & (1 << index) != 0;

  /// A shallow copy (like `helpers.clone`, nested maps and lists are copied).
  ElementModel copy() {
    final result = ElementModel._copy(this);
    for (var i = 0; i < result._values.length; ++i) {
      final v = result._values[i];
      if (v is Map || v is List) {
        result._values[i] = _cloneValue(v);
      }
    }
    final extra = result._extra;
    if (extra != null) {
      for (final key in extra.keys.toList()) {
        extra[key] = _cloneValue(extra[key]);
      }
    }
    return result;
  }

  static Object? _cloneValue(Object? v) {
    if (v is Map) {
      return <String, dynamic>{for (final e in v.entries) '${e.key}': _cloneValue(e.value)};
    }
    if (v is List) {
      return List<dynamic>.of(v);
    }
    return v;
  }

  /// An empty model of the same shape.
  ElementModel emptyLike() => ElementModel(shape);

  /// Interpolates `start -> this` into [view] (`Element.transition`), for
  /// models of the same shape; returns false when they don't match. Keys
  /// outside the shape are passed to [generic] (the map-based interpolation).
  bool interpolateInto(
      Map<String, dynamic> start,
      Map<String, dynamic> view,
      double ease,
      void Function(Map<String, dynamic> start, Map<String, dynamic> view, Map<String, dynamic> model, double ease)
          generic) {
    if (start is! ElementModel ||
        view is! ElementModel ||
        !identical(start.shape, shape) ||
        !identical(view.shape, shape)) {
      return false;
    }
    final mv = _values, vv = view._values, sv = start._values;
    final present = _present;
    for (var i = 0; i < mv.length; ++i) {
      final bit = 1 << i;
      if (present & bit == 0) {
        continue;
      }
      final target = mv[i];

      // if a value is added to the model after pivot() has been called, the
      // view doesn't contain it, so let's initialize the view to the target.
      if (view._present & bit == 0) {
        vv[i] = target;
        view._present |= bit;
      }

      final actual = vv[i];
      if (helpers.strictEquals(actual, target)) {
        continue;
      }

      if (start._present & bit == 0) {
        sv[i] = actual;
        start._present |= bit;
      }
      final origin = sv[i];

      if (target is String && origin is String) {
        final c0 = Color(origin);
        if (c0.valid) {
          final c1 = Color(target);
          if (c1.valid) {
            vv[i] = c1.mix(c0, ease).rgbString();
            continue;
          }
        }
      } else if (target is num && origin is num && origin.isFinite && target.isFinite) {
        vv[i] = origin + (target - origin) * ease;
        continue;
      }
      vv[i] = target;
    }
    final extra = _extra;
    if (extra != null && extra.isNotEmpty) {
      // Keys outside the shape: through the map interface.
      generic(start, view, extra, ease);
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Map interface
  // ---------------------------------------------------------------------------

  @override
  Object? operator [](Object? key) {
    final i = shape.slotOf(key);
    if (i >= 0) {
      return _values[i];
    }
    return _extra?[key];
  }

  @override
  void operator []=(String key, Object? value) {
    final i = shape.slotOf(key);
    if (i >= 0) {
      _values[i] = value;
      _present |= 1 << i;
    } else {
      (_extra ??= <String, dynamic>{})[key] = value;
    }
  }

  @override
  bool containsKey(Object? key) {
    final i = shape.slotOf(key);
    if (i >= 0) {
      return _present & (1 << i) != 0;
    }
    return _extra?.containsKey(key) ?? false;
  }

  @override
  Object? remove(Object? key) {
    final i = shape.slotOf(key);
    if (i >= 0) {
      final old = _values[i];
      _values[i] = null;
      _present &= ~(1 << i);
      return old;
    }
    return _extra?.remove(key);
  }

  @override
  void clear() {
    _values.fillRange(0, _values.length, null);
    _present = 0;
    _extra = null;
  }

  @override
  Iterable<String> get keys => <String>[
        for (var i = 0; i < _values.length; ++i)
          if (_present & (1 << i) != 0) shape.keys[i],
        ...?_extra?.keys,
      ];

  @override
  int get length {
    var count = 0;
    for (var bits = _present; bits != 0; bits &= bits - 1) {
      count++;
    }
    return count + (_extra?.length ?? 0);
  }

  @override
  bool get isEmpty => _present == 0 && (_extra?.isEmpty ?? true);

  @override
  bool get isNotEmpty => !isEmpty;
}

/// The value of [slot] of [model]: read from the slot when [model] is an
/// [ElementModel] of the given [shape], by key otherwise (hot code: elements
/// reading their view, which can also be a plain map).
Object? modelValue(Map model, ModelShape shape, int slot) {
  if (model is ElementModel && identical(model.shape, shape)) {
    return model._values[slot];
  }
  return model[shape.keys[slot]];
}
