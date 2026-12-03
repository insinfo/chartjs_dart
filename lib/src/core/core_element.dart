// Port of Chart.js 2.6.0 `src/core/core.element.js`.

import '../color/color.dart';
import '../js_compat.dart';
import 'core_controller.dart';
import 'core_helpers.dart' as helpers;
import 'core_model.dart';
import 'core_scale.dart';

void _interpolate(Map<String, dynamic> start, Map<String, dynamic> view,
    Map<String, dynamic> model, double ease) {
  // PORT NOTE: models of a known shape are interpolated slot by slot.
  if (model is ElementModel && model.interpolateInto(start, view, ease, _interpolateMap)) {
    return;
  }
  _interpolateMap(start, view, model, ease);
}

void _interpolateMap(Map<String, dynamic> start, Map<String, dynamic> view,
    Map<String, dynamic> model, double ease) {
  final keys = model.keys.toList();
  int i, ilen;
  String key;
  Object? actual, origin, target;
  Color c0, c1;

  ilen = keys.length;
  for (i = 0; i < ilen; ++i) {
    key = keys[i];

    target = model[key];

    // if a value is added to the model after pivot() has been called, the view
    // doesn't contain it, so let's initialize the view to the target value.
    if (!view.containsKey(key)) {
      view[key] = target;
    }

    actual = view[key];

    if (helpers.strictEquals(actual, target) || (key.isNotEmpty && key[0] == '_')) {
      continue;
    }

    if (!start.containsKey(key)) {
      start[key] = actual;
    }

    origin = start[key];

    if (target is String && origin is String) {
      c0 = Color(origin);
      if (c0.valid) {
        c1 = Color(target);
        if (c1.valid) {
          view[key] = c1.mix(c0, ease).rgbString();
          continue;
        }
      }
    } else if (target is num && origin is num && origin.isFinite && target.isFinite) {
      view[key] = origin + (target - origin) * ease;
      continue;
    }

    view[key] = target;
  }
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return value;
  return Map<String, dynamic>.from(value as Map);
}

List<Element>? _asList(Object? value) {
  if (value == null) return null;
  if (value is List<Element>) return value;
  return List<Element>.from(value as List);
}

/// JS `Chart.Element`.
///
/// Base class of everything drawn on a chart (elements, scales, tooltip,
/// legend, title) and of `Chart.Animation`.
///
/// PORT NOTE: `Chart.Element.extend({...})` (prototype inheritance through
/// `helpers.inherits`) becomes Dart subclassing. The JS constructor copies
/// every key of `configuration` onto the instance (`helpers.extend(this,
/// configuration)`); here each key goes through [setProperty]: the known
/// keys (`_chart`, `_model`, `_datasetIndex`...) map to the `$`-prefixed
/// fields, unknown keys are kept in [extra]. Subclasses with their own
/// fields override [setProperty]/[getProperty].
class Element implements helpers.PropertyBag {
  Element([Map<String, dynamic>? configuration]) {
    if (configuration != null) {
      helpers.extend(this, configuration);
    }
    initialize(configuration);
  }

  /// JS `_chart`.
  Chart? $chart;

  /// JS `_datasetIndex`.
  int? $datasetIndex;

  /// JS `_index`.
  int? $index;

  /// JS `_model`: the target state (set by controllers on update).
  Map<String, dynamic>? $model;

  /// JS `_view`: the current (animated) state used for drawing.
  Map<String, dynamic>? $view;

  /// JS `_start`: the state at the beginning of the transition.
  Map<String, dynamic>? $start;

  /// JS `_xScale` (bar/line/bubble data elements).
  Scale? $xScale;

  /// JS `_yScale` (bar/line/bubble data elements).
  Scale? $yScale;

  /// JS `_scale` (line dataset element of radar/line charts).
  Scale? $scale;

  /// JS `_children` (line dataset element: its points).
  List<Element>? $children;

  /// JS `_loop` (line dataset element of radar charts).
  bool? $loop;

  /// JS `hidden`.
  bool hidden = false;

  /// JS `custom`: per-element style overrides set by the user.
  Map<String, dynamic>? custom;

  /// PORT NOTE: properties set dynamically that have no declared field.
  final Map<String, dynamic> extra = <String, dynamic>{};

  @override
  Object? getProperty(String key) {
    switch (key) {
      case '_chart':
        return $chart;
      case '_datasetIndex':
        return $datasetIndex;
      case '_index':
        return $index;
      case '_model':
        return $model;
      case '_view':
        return $view;
      case '_start':
        return $start;
      case '_xScale':
        return $xScale;
      case '_yScale':
        return $yScale;
      case '_scale':
        return $scale;
      case '_children':
        return $children;
      case '_loop':
        return $loop;
      case 'hidden':
        return hidden;
      case 'custom':
        return custom;
      default:
        return extra[key];
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case '_chart':
        $chart = value as Chart?;
        break;
      case '_datasetIndex':
        $datasetIndex = (value as num?)?.toInt();
        break;
      case '_index':
        $index = (value as num?)?.toInt();
        break;
      case '_model':
        $model = _asMap(value);
        break;
      case '_view':
        $view = _asMap(value);
        break;
      case '_start':
        $start = _asMap(value);
        break;
      case '_xScale':
        $xScale = value as Scale?;
        break;
      case '_yScale':
        $yScale = value as Scale?;
        break;
      case '_scale':
        $scale = value as Scale?;
        break;
      case '_children':
        $children = _asList(value);
        break;
      case '_loop':
        $loop = value as bool?;
        break;
      case 'hidden':
        hidden = jsTruthy(value);
        break;
      case 'custom':
        custom = _asMap(value);
        break;
      default:
        extra[key] = value;
    }
  }

  /// JS `initialize()` (receives the constructor arguments).
  void initialize([Map<String, dynamic>? configuration]) {
    hidden = false;
  }

  /// JS `pivot()`.
  Element pivot() {
    final me = this;
    final model = me.$model;
    if (model is ElementModel) {
      me.$view ??= model.copy();
      me.$start = model.emptyLike();
    } else {
      me.$view ??= helpers.clone(model);
      me.$start = <String, dynamic>{};
    }
    return me;
  }

  /// JS `transition(ease)`.
  Element transition(num ease) {
    final me = this;
    final model = me.$model;
    var start = me.$start;
    var view = me.$view;

    // No animation -> No Transition
    if (model == null || ease == 1) {
      me.$view = model;
      me.$start = null;
      return me;
    }

    if (view == null) {
      view = me.$view = model is ElementModel ? model.emptyLike() : <String, dynamic>{};
    }

    if (start == null) {
      start = me.$start = model is ElementModel ? model.emptyLike() : <String, dynamic>{};
    }

    _interpolate(start, view, model, ease.toDouble());

    return me;
  }

  /// JS `tooltipPosition()`. Returns `{x, y}` (some elements add `padding`).
  Map<String, dynamic> tooltipPosition() {
    return <String, dynamic>{
      'x': $model!['x'],
      'y': $model!['y'],
    };
  }

  /// JS `hasValue()`.
  bool hasValue() {
    return helpers.isNumber($model!['x']) && helpers.isNumber($model!['y']);
  }

  // ---------------------------------------------------------------------
  // PORT NOTE: the members below are not defined on the JS `Chart.Element`
  // prototype; each element type (`Arc`, `Line`, `Point`, `Rectangle`,
  // `Scale`, ...) defines its own. They are declared here (with neutral
  // implementations) so that code iterating over generic elements
  // (interaction modes, tooltip, controllers) is statically typed.

  /// Draws the element. [chartArea] is `{left, top, right, bottom}` (only
  /// used by some elements).
  void draw([Map<String, dynamic>? chartArea]) {}

  /// Whether the point `(mouseX, mouseY)` is inside the element.
  bool inRange(num mouseX, num mouseY) => false;

  /// Whether the event is in the "label" range of the element.
  bool inLabelRange(num mouseX, [num? mouseY]) => false;

  /// Whether `mouseX` is in the horizontal range of the element.
  bool inXRange(num mouseX) => false;

  /// Whether `mouseY` is in the vertical range of the element.
  bool inYRange(num mouseY) => false;

  /// Center point `{x, y}` of the element.
  Map<String, dynamic> getCenterPoint() {
    return <String, dynamic>{
      'x': $view!['x'],
      'y': $view!['y'],
    };
  }

  /// Area of the element.
  double getArea() => 0;
}
