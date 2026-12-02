// Port of Chart.js 2.6.0 `src/plugins/plugin.title.js`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_layout_service.dart' as layout;
import '../core/core_layout_service.dart' show LayoutItem;
import '../core/core_plugin.dart';

/// PORT NOTE: JS passes `opts.text` straight to `fillText`, which converts it
/// with `String(text)`: `undefined` becomes `'undefined'` and arrays are
/// joined by `','`.
String _textOf(Object? value) {
  if (value == null) return 'undefined';
  if (value is List) {
    return value.map((e) => e == null ? '' : _textOf(e)).join(',');
  }
  return jsToString(value);
}

/// JS module init: writes `Chart.defaults.global.title`.
void _initTitleDefaults() {
  (Chart.defaults['global'] as Map)['title'] = <String, dynamic>{
    'display': false,
    'position': 'top',
    'fullWidth': true,
    'weight': 2000, // by default greater than legend (1000) to be above
    'fontStyle': 'bold',
    'padding': 10,

    // actual title
    'text': '',
  };
}

/// JS `Chart.Title`.
class Title extends Element implements LayoutItem {
  /// [configuration] keys: `ctx`, `options`, `chart`.
  Title([Map<String, dynamic>? configuration]) : super(configuration);

  /// The canvas context (JS `ctx`).
  web.CanvasRenderingContext2D? ctx;

  /// The title options (JS `options`, `Chart.defaults.global.title` merged).
  Map<String, dynamic> options = <String, dynamic>{};

  /// The chart (JS `chart`).
  Chart? chart;

  // -- ILayoutItem

  @override
  String? position;

  @override
  num? weight;

  @override
  bool? fullWidth;

  @override
  double left = 0;

  @override
  double top = 0;

  @override
  double right = 0;

  @override
  double bottom = 0;

  @override
  double width = 0;

  @override
  double height = 0;

  /// Absorbed master measurements (see [update]).
  num? maxWidth;
  num? maxHeight;
  Map<String, dynamic>? margins;

  num paddingLeft = 0;
  num paddingTop = 0;
  num paddingRight = 0;
  num paddingBottom = 0;

  /// `{width, height}`.
  Map<String, dynamic> minSize = <String, dynamic>{'width': 0, 'height': 0};

  /// Contains hit boxes for each dataset (in dataset order)
  List<Map<String, dynamic>> legendHitBoxes = <Map<String, dynamic>>[];

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'ctx':
        return ctx;
      case 'options':
        return options;
      case 'chart':
        return chart;
      case 'position':
        return position;
      case 'weight':
        return weight;
      case 'fullWidth':
        return fullWidth;
      case 'left':
        return left;
      case 'top':
        return top;
      case 'right':
        return right;
      case 'bottom':
        return bottom;
      case 'width':
        return width;
      case 'height':
        return height;
      case 'maxWidth':
        return maxWidth;
      case 'maxHeight':
        return maxHeight;
      case 'margins':
        return margins;
      case 'paddingLeft':
        return paddingLeft;
      case 'paddingTop':
        return paddingTop;
      case 'paddingRight':
        return paddingRight;
      case 'paddingBottom':
        return paddingBottom;
      case 'minSize':
        return minSize;
      case 'legendHitBoxes':
        return legendHitBoxes;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'ctx':
        ctx = value as web.CanvasRenderingContext2D?;
        break;
      case 'options':
        options = _toStringMap(value);
        break;
      case 'chart':
        chart = value as Chart?;
        break;
      case 'position':
        position = value as String?;
        break;
      case 'weight':
        weight = value as num?;
        break;
      case 'fullWidth':
        fullWidth = value as bool?;
        break;
      case 'left':
        left = (value as num).toDouble();
        break;
      case 'top':
        top = (value as num).toDouble();
        break;
      case 'right':
        right = (value as num).toDouble();
        break;
      case 'bottom':
        bottom = (value as num).toDouble();
        break;
      case 'width':
        width = (value as num).toDouble();
        break;
      case 'height':
        height = (value as num).toDouble();
        break;
      case 'maxWidth':
        maxWidth = value as num?;
        break;
      case 'maxHeight':
        maxHeight = value as num?;
        break;
      case 'margins':
        margins = value == null ? null : _toStringMap(value);
        break;
      case 'paddingLeft':
        paddingLeft = value as num;
        break;
      case 'paddingTop':
        paddingTop = value as num;
        break;
      case 'paddingRight':
        paddingRight = value as num;
        break;
      case 'paddingBottom':
        paddingBottom = value as num;
        break;
      case 'minSize':
        minSize = _toStringMap(value);
        break;
      case 'legendHitBoxes':
        legendHitBoxes = List<Map<String, dynamic>>.from(value as List);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static Map<String, dynamic> _toStringMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    return Map<String, dynamic>.from(value as Map);
  }

  /// PORT NOTE: overrides `Chart.Element.prototype.initialize` (like JS, the
  /// base implementation is not called).
  @override
  void initialize([Map<String, dynamic>? config]) {
    final me = this;
    helpers.extend(me, config);

    // Contains hit boxes for each dataset (in dataset order)
    me.legendHitBoxes = <Map<String, dynamic>>[];
  }

  // These methods are ordered by lifecycle. Utilities then follow.

  void beforeUpdate() {}

  @override
  Map<String, dynamic> update(num maxWidth, num maxHeight, [Map<String, dynamic>? margins]) {
    final me = this;

    // Update Lifecycle - Probably don't want to ever extend or overwrite this function ;)
    me.beforeUpdate();

    // Absorb the master measurements
    me.maxWidth = maxWidth;
    me.maxHeight = maxHeight;
    me.margins = margins;

    // Dimensions
    me.beforeSetDimensions();
    me.setDimensions();
    me.afterSetDimensions();
    // Labels
    me.beforeBuildLabels();
    me.buildLabels();
    me.afterBuildLabels();

    // Fit
    me.beforeFit();
    me.fit();
    me.afterFit();
    //
    me.afterUpdate();

    return me.minSize;
  }

  void afterUpdate() {}

  //

  void beforeSetDimensions() {}

  void setDimensions() {
    final me = this;
    // Set the unconstrained dimension before label rotation
    if (me.isHorizontal()) {
      // Reset position before calculating rotation
      me.width = me.maxWidth!.toDouble();
      me.left = 0;
      me.right = me.width;
    } else {
      me.height = me.maxHeight!.toDouble();

      // Reset position before calculating rotation
      me.top = 0;
      me.bottom = me.height;
    }

    // Reset padding
    me.paddingLeft = 0;
    me.paddingTop = 0;
    me.paddingRight = 0;
    me.paddingBottom = 0;

    // Reset minSize
    me.minSize = <String, dynamic>{
      'width': 0,
      'height': 0,
    };
  }

  void afterSetDimensions() {}

  //

  void beforeBuildLabels() {}

  void buildLabels() {}

  void afterBuildLabels() {}

  //

  void beforeFit() {}

  void fit() {
    final me = this;
    const valueOrDefault = helpers.getValueOrDefault;
    final opts = me.options;
    final globalDefaults = Chart.defaults['global'] as Map;
    final display = jsTruthy(opts['display']);
    final fontSize = valueOrDefault(opts['fontSize'], globalDefaults['defaultFontSize']) as num;
    final minSize = me.minSize;

    if (me.isHorizontal()) {
      minSize['width'] = me.maxWidth; // fill all the width
      minSize['height'] = display ? fontSize + ((opts['padding'] as num) * 2) : 0;
    } else {
      minSize['width'] = display ? fontSize + ((opts['padding'] as num) * 2) : 0;
      minSize['height'] = me.maxHeight; // fill all the height
    }

    me.width = (minSize['width'] as num).toDouble();
    me.height = (minSize['height'] as num).toDouble();
  }

  void afterFit() {}

  // Shared Methods
  @override
  bool isHorizontal() {
    final pos = options['position'];
    return pos == 'top' || pos == 'bottom';
  }

  /// PORT NOTE: the JS title has no `getPadding` (the layout service checks
  /// `if (box.getPadding)`); returns `null`.
  @override
  Map<String, dynamic>? getPadding() => null;

  // Actually draw the title block on the canvas
  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final me = this;
    final ctx = me.ctx!;
    const valueOrDefault = helpers.getValueOrDefault;
    final opts = me.options;
    final globalDefaults = Chart.defaults['global'] as Map;

    if (jsTruthy(opts['display'])) {
      final fontSize = valueOrDefault(opts['fontSize'], globalDefaults['defaultFontSize']) as num;
      final fontStyle = valueOrDefault(opts['fontStyle'], globalDefaults['defaultFontStyle']);
      final fontFamily = valueOrDefault(opts['fontFamily'], globalDefaults['defaultFontFamily']);
      final titleFont = helpers.fontString(fontSize, fontStyle, fontFamily);
      num rotation = 0;
      num titleX;
      num titleY;
      final top = me.top;
      final left = me.left;
      final bottom = me.bottom;
      final right = me.right;
      num maxWidth;

      ctx.fillStyle = helpers.toCanvasStyle(
          valueOrDefault(opts['fontColor'], globalDefaults['defaultFontColor'])); // render in correct colour
      ctx.font = titleFont;

      // Horizontal
      if (me.isHorizontal()) {
        titleX = left + ((right - left) / 2); // midpoint of the width
        titleY = top + ((bottom - top) / 2); // midpoint of the height
        maxWidth = right - left;
      } else {
        titleX = opts['position'] == 'left' ? left + (fontSize / 2) : right - (fontSize / 2);
        titleY = top + ((bottom - top) / 2);
        maxWidth = bottom - top;
        rotation = math.pi * (opts['position'] == 'left' ? -0.5 : 0.5);
      }

      ctx.save();
      ctx.translate(titleX, titleY);
      ctx.rotate(rotation);
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(_textOf(opts['text']), 0, 0, maxWidth);
      ctx.restore();
    }
  }
}

void _createNewTitleBlockAndAttach(Chart chart, Map<String, dynamic> titleOpts) {
  final title = Title(<String, dynamic>{
    'ctx': chart.ctx,
    'options': titleOpts,
    'chart': chart,
  });

  layout.configure(chart, title, titleOpts);
  layout.addBox(chart, title);
  chart.titleBlock = title;
}

Map<String, dynamic> _asOptions(Object? value) {
  if (value is Map<String, dynamic>) return value;
  return Map<String, dynamic>.from(value as Map);
}

/// JS `module.exports = function(Chart) {...}` of plugin.title.js: writes
/// `Chart.defaults.global.title` and returns the title plugin.
ChartPlugin initPluginTitle() {
  _initTitleDefaults();

  return ChartPlugin(
    id: 'title',
    hooks: <String, Function>{
      'beforeInit': (Chart chart) {
        final titleOpts = chart.options['title'];

        if (jsTruthy(titleOpts)) {
          _createNewTitleBlockAndAttach(chart, _asOptions(titleOpts));
        }
      },
      'beforeUpdate': (Chart chart) {
        final rawTitleOpts = chart.options['title'];
        final titleBlock = chart.titleBlock;

        if (jsTruthy(rawTitleOpts)) {
          final titleOpts =
              helpers.configMerge((Chart.defaults['global'] as Map)['title'] as Map, rawTitleOpts as Map);

          if (titleBlock != null) {
            layout.configure(chart, titleBlock, titleOpts);
            titleBlock.options = titleOpts;
          } else {
            _createNewTitleBlockAndAttach(chart, titleOpts);
          }
        } else if (titleBlock != null) {
          layout.removeBox(chart, titleBlock);
          chart.titleBlock = null;
        }
      },
    },
  );
}
