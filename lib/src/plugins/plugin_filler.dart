// Port of Chart.js 2.6.0 `src/plugins/plugin.filler.js`.

/// Plugin based on discussion from the following Chart.js issues:
/// @see https://github.com/chartjs/Chart.js/issues/2380#issuecomment-279961569
/// @see https://github.com/chartjs/Chart.js/issues/2440#issuecomment-256461897
library;

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_plugin.dart';
import '../elements/element_line.dart';
import '../scales/scale_radial_linear.dart';

/// A mapper: returns, for the given (source) point, the matching point of the
/// fill target (or `null`).
///
/// PORT NOTE: JS mappers are called as `mapper(point, index, view)` and each
/// one declares only the parameters it uses.
typedef _FillMapper = Map<String, dynamic>? Function(
    Map<String, dynamic>? point, int i, Map<String, dynamic> view);

final Map<String, _FillMapper? Function(Map<String, dynamic> source)> _mappers =
    <String, _FillMapper? Function(Map<String, dynamic> source)>{
  'dataset': (Map<String, dynamic> source) {
    final index = (source['fill'] as num).toInt();
    final chart = source['chart'] as Chart;
    final meta = chart.getDatasetMeta(index);
    final visible = chart.isDatasetVisible(index);
    // PORT NOTE: JS `(visible && meta.dataset._children) || []` throws when the
    // target dataset has no dataset element (e.g. a bar dataset); here it
    // yields no points (no fill).
    final List<Element> points = (visible ? meta.dataset?.$children : null) ?? <Element>[];

    return points.isEmpty
        ? null
        : (Map<String, dynamic>? point, int i, Map<String, dynamic> view) {
            return points[i].$view;
          };
  },

  'boundary': (Map<String, dynamic> source) {
    final boundary = source['boundary'] as Map?;
    final x = boundary != null ? boundary['x'] : null;
    final y = boundary != null ? boundary['y'] : null;

    return (Map<String, dynamic>? point, int i, Map<String, dynamic> view) {
      return <String, dynamic>{
        'x': x == null ? point!['x'] : x,
        'y': y == null ? point!['y'] : y,
      };
    };
  },
};

// @todo if (fill[0] === '#')
/// Returns `false`, a dataset index (`int`) or a boundary name
/// (`'origin'`, `'start'`, `'end'`).
Object _decodeFill(Element el, int index, int count) {
  final model = el.$model ?? <String, dynamic>{};
  Object? fill = model['fill'];
  num target;

  // PORT NOTE: JS distinguishes `fill === undefined` (missing key) from
  // `fill === null` (which disables the fill).
  if (fill == null && !model.containsKey('fill')) {
    fill = jsTruthy(model['backgroundColor']);
  }

  if (fill == false || fill == null) {
    return false;
  }

  if (fill == true) {
    return 'origin';
  }

  target = parseFloat(fill);
  if (target.isFinite && target.floorToDouble() == target) {
    if (fill is String && fill.isNotEmpty && (fill[0] == '-' || fill[0] == '+')) {
      target = index + target;
    }

    if (target == index || target < 0 || target >= count) {
      return false;
    }

    return target.toInt();
  }

  switch (fill) {
    // compatibility
    case 'bottom':
      return 'start';
    case 'top':
      return 'end';
    case 'zero':
      return 'origin';
    // supported boundaries
    case 'origin':
    case 'start':
    case 'end':
      return fill as String;
    // invalid fill values
    default:
      return false;
  }
}

/// Returns `{x, y}` (one of them possibly `null`) or `null`.
Map<String, dynamic>? _computeBoundary(Map<String, dynamic> source) {
  final el = source['el'] as Element;
  final model = el.$model ?? <String, dynamic>{};
  // PORT NOTE: JS `source.el._scale || {}`: a missing scale is `null` here
  // (its properties read as `undefined`).
  final scale = el.$scale;
  final fill = source['fill'];
  Object? target;
  bool horizontal;

  if (jsIsFinite(fill)) {
    return null;
  }

  // Backward compatibility: until v3, we still need to support boundary values set on
  // the model (scaleTop, scaleBottom and scaleZero) because some external plugins and
  // controllers might still use it (e.g. the Smith chart).

  // PORT NOTE: `model.x === undefined` -> `!model.containsKey(x)`.
  if (fill == 'start') {
    target = !model.containsKey('scaleBottom') ? scale?.bottom : model['scaleBottom'];
  } else if (fill == 'end') {
    target = !model.containsKey('scaleTop') ? scale?.top : model['scaleTop'];
  } else if (model.containsKey('scaleZero')) {
    target = model['scaleZero'];
  } else if (scale is RadialLinearScale) {
    // PORT NOTE: JS duck-types `scale.getBasePosition` (only defined by the
    // radialLinear scale).
    target = scale.getBasePosition();
  } else if (scale != null) {
    target = scale.getBasePixel();
  }

  if (target != null) {
    if (target is Map && target.containsKey('x') && target.containsKey('y')) {
      return target is Map<String, dynamic> ? target : Map<String, dynamic>.from(target);
    }

    if (target is num && target.isFinite) {
      horizontal = scale!.isHorizontal();
      return <String, dynamic>{
        'x': horizontal ? target : null,
        'y': horizontal ? null : target,
      };
    }
  }

  return null;
}

/// Returns `false`, a dataset index (`int`) or a boundary name.
Object? _resolveTarget(List<Map<String, dynamic>?> sources, int index, bool propagate) {
  final source = sources[index]!;
  var fill = source['fill'];
  final visited = <Object?>[index];
  Map<String, dynamic>? target;

  if (!propagate) {
    return fill;
  }

  while (fill != false && !visited.contains(fill)) {
    if (!jsIsFinite(fill)) {
      return fill;
    }

    target = helpers.valueAt(sources, (fill as num).toInt()) as Map<String, dynamic>?;
    if (target == null) {
      return false;
    }

    if (target['visible'] == true) {
      return fill;
    }

    visited.add(fill);
    fill = target['fill'];
  }

  return false;
}

_FillMapper? _createMapper(Map<String, dynamic> source) {
  final fill = source['fill'];
  var type = 'dataset';

  if (fill == false) {
    return null;
  }

  if (!jsIsFinite(fill)) {
    type = 'boundary';
  }

  return _mappers[type]!(source);
}

bool _isDrawable(Map<String, dynamic>? point) {
  return point != null && !jsTruthy(point['skip']);
}

void _drawArea(web.CanvasRenderingContext2D ctx, List<Map<String, dynamic>> curve0,
    List<Map<String, dynamic>> curve1, int len0, int len1) {
  int i;

  if (len0 == 0 || len1 == 0) {
    return;
  }

  // building first area curve (normal)
  ctx.moveTo(curve0[0]['x'] as num, curve0[0]['y'] as num);
  for (i = 1; i < len0; ++i) {
    canvasHelpers.lineTo(ctx, curve0[i - 1], curve0[i]);
  }

  // joining the two area curves
  ctx.lineTo(curve1[len1 - 1]['x'] as num, curve1[len1 - 1]['y'] as num);

  // building opposite area curve (reverse)
  for (i = len1 - 1; i > 0; --i) {
    canvasHelpers.lineTo(ctx, curve1[i], curve1[i - 1], true);
  }
}

void _doFill(web.CanvasRenderingContext2D ctx, List<Element> points, _FillMapper mapper,
    Map<String, dynamic> view, Object color, bool? loop) {
  final count = points.length;
  final span = view['spanGaps'];
  var curve0 = <Map<String, dynamic>>[];
  var curve1 = <Map<String, dynamic>>[];
  var len0 = 0;
  var len1 = 0;
  int i, ilen, index;
  Map<String, dynamic>? p0, p1;
  bool d0, d1;

  ctx.beginPath();

  ilen = (count + (loop == true ? 1 : 0));
  for (i = 0; i < ilen; ++i) {
    index = i % count;
    p0 = points[index].$view;
    p1 = mapper(p0, index, view);
    d0 = _isDrawable(p0);
    d1 = _isDrawable(p1);

    if (d0 && d1) {
      curve0.add(p0!);
      len0 = curve0.length;
      curve1.add(p1!);
      len1 = curve1.length;
    } else if (len0 != 0 && len1 != 0) {
      if (!jsTruthy(span)) {
        _drawArea(ctx, curve0, curve1, len0, len1);
        len0 = len1 = 0;
        curve0 = <Map<String, dynamic>>[];
        curve1 = <Map<String, dynamic>>[];
      } else {
        if (d0) {
          curve0.add(p0!);
        }
        if (d1) {
          curve1.add(p1!);
        }
      }
    }
  }

  _drawArea(ctx, curve0, curve1, len0, len1);

  ctx.closePath();
  ctx.fillStyle = helpers.toCanvasStyle(color);
  ctx.fill();
}

/// JS `module.exports = function(Chart) {...}` of plugin.filler.js: writes
/// `Chart.defaults.global.plugins.filler` and returns the filler plugin.
ChartPlugin initPluginFiller() {
  ((Chart.defaults['global'] as Map)['plugins'] as Map)['filler'] = <String, dynamic>{
    'propagate': true,
  };

  final defaults = Chart.defaults;

  return ChartPlugin(
    id: 'filler',
    hooks: <String, Function>{
      'afterDatasetsUpdate': (Chart chart, dynamic options) {
        final count = ((chart.data['datasets'] as List?) ?? const <dynamic>[]).length;
        final propagate = jsTruthy((options as Map?)?['propagate']);
        final sources = <Map<String, dynamic>?>[];
        ChartMeta meta;
        int i;
        Element? el;
        Map<String, dynamic>? source;

        for (i = 0; i < count; ++i) {
          meta = chart.getDatasetMeta(i);
          el = meta.dataset;
          source = null;

          if (el != null && el.$model != null && el is Line) {
            source = <String, dynamic>{
              'visible': chart.isDatasetVisible(i),
              'fill': _decodeFill(el, i, count),
              'chart': chart,
              'el': el,
            };
          }

          meta.$filler = source;
          sources.add(source);
        }

        for (i = 0; i < count; ++i) {
          source = sources[i];
          if (source == null) {
            continue;
          }

          source['fill'] = _resolveTarget(sources, i, propagate);
          source['boundary'] = _computeBoundary(source);
          source['mapper'] = _createMapper(source);
        }
      },

      'beforeDatasetDraw': (Chart chart, dynamic args) {
        final meta = ((args as Map)['meta'] as ChartMeta).$filler;
        if (meta == null) {
          return;
        }

        final el = meta['el'] as Element;
        final view = el.$view!;
        final points = el.$children ?? <Element>[];
        final mapper = meta['mapper'] as _FillMapper?;
        final color = jsOr(view['backgroundColor'], (defaults['global'] as Map)['defaultColor']);

        if (mapper != null && jsTruthy(color) && points.isNotEmpty) {
          _doFill(chart.ctx!, points, mapper, view, color!, el.$loop);
        }
      },
    },
  );
}
