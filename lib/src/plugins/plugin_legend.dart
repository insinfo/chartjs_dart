// Port of Chart.js 2.6.0 `src/plugins/plugin.legend.js`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../core/core_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_layout_service.dart' as layout;
import '../core/core_layout_service.dart' show LayoutItem;
import '../core/core_plugin.dart';
import '../platforms/platform.dart' show ChartEvent;

/// PORT NOTE: JS passes `legendItem.text` straight to `measureText` /
/// `fillText`, which convert it with `String(text)`: `undefined` becomes
/// `'undefined'` (dataset without label) and arrays are joined by `','`.
String _textOf(Object? value) {
  if (value == null) return 'undefined';
  if (value is List) {
    return value.map((e) => e == null ? '' : _textOf(e)).join(',');
  }
  return jsToString(value);
}

/// JS module init: writes `Chart.defaults.global.legend`.
void _initLegendDefaults() {
  (Chart.defaults['global'] as Map)['legend'] = <String, dynamic>{
    'display': true,
    'position': 'top',
    'fullWidth': true,
    'reverse': false,
    'weight': 1000,

    // a callback that will handle
    // PORT NOTE: the JS `this` (the legend) is received as the extra
    // trailing argument [legend] (see `jsCall`).
    'onClick': (Object? e, dynamic legendItem, dynamic legend) {
      final index = ((legendItem as Map)['datasetIndex'] as num).toInt();
      final ci = (legend as Legend).chart!;
      final meta = ci.getDatasetMeta(index);

      // See controller.isDatasetVisible comment
      meta.hidden = meta.hidden == null
          ? !jsTruthy(((ci.data['datasets'] as List)[index] as Map)['hidden'])
          : null;

      // We hid a dataset ... rerender the chart
      ci.update();
    },

    'onHover': null,

    'labels': <String, dynamic>{
      'boxWidth': 40,
      'padding': 10,
      // Generates labels shown in the legend
      // Valid properties to return:
      // text : text to display
      // fillStyle : fill of coloured box
      // strokeStyle: stroke of coloured box
      // hidden : if this legend item refers to a hidden item
      // lineCap : cap style for line
      // lineDash
      // lineDashOffset :
      // lineJoin :
      // lineWidth :
      'generateLabels': (dynamic chart) {
        final c = chart as Chart;
        final data = c.data;
        if (!helpers.isArray(data['datasets'])) {
          return <dynamic>[];
        }
        final datasets = data['datasets'] as List;
        final result = <dynamic>[];
        for (var i = 0; i < datasets.length; i++) {
          final dataset = datasets[i] as Map;
          final backgroundColor = dataset['backgroundColor'];
          result.add(<String, dynamic>{
            'text': dataset['label'],
            'fillStyle': (!helpers.isArray(backgroundColor)
                ? backgroundColor
                : helpers.valueAt(backgroundColor as List, 0)),
            'hidden': !c.isDatasetVisible(i),
            'lineCap': dataset['borderCapStyle'],
            'lineDash': dataset['borderDash'],
            'lineDashOffset': dataset['borderDashOffset'],
            'lineJoin': dataset['borderJoinStyle'],
            'lineWidth': dataset['borderWidth'],
            'strokeStyle': dataset['borderColor'],
            'pointStyle': dataset['pointStyle'],

            // Below is extra data used for toggling the datasets
            'datasetIndex': i,
          });
        }
        return result;
      },
    },
  };
}

/// Helper function to get the box width based on the usePointStyle option
/// @param labelopts {Object} the label options on the legend
/// @param fontSize {Number} the label font size
/// @return {Number} width of the color box area
///
/// PORT NOTE: an `undefined` `boxWidth` yields `NaN` (as the JS arithmetic
/// and the `isNaN(boxWidth)` check of `draw` would see it).
double _getBoxWidth(Map labelOpts, num fontSize) {
  if (jsTruthy(labelOpts['usePointStyle'])) {
    return fontSize * math.sqrt2;
  }
  final boxWidth = labelOpts['boxWidth'];
  return boxWidth == null ? double.nan : jsNumber(boxWidth);
}

/// JS `Chart.Legend`.
class Legend extends Element implements LayoutItem {
  /// [configuration] keys: `ctx`, `options`, `chart`.
  Legend([Map<String, dynamic>? configuration]) : super(configuration);

  /// The canvas context (JS `ctx`).
  web.CanvasRenderingContext2D? ctx;

  /// The legend options (JS `options`, `Chart.defaults.global.legend` merged).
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

  /// The legend items generated by `options.labels.generateLabels`.
  List<dynamic> legendItems = <dynamic>[];

  /// Contains hit boxes for each dataset (in dataset order)
  /// (`{left, top, width, height}`).
  List<Map<String, dynamic>> legendHitBoxes = <Map<String, dynamic>>[];

  /// Width of each line of legend boxes (horizontal legends).
  List<num>? lineWidths;

  /// Width of each column of legend boxes (vertical legends).
  List<num>? columnWidths;

  /// Are we in doughnut mode which has a different data type
  bool doughnutMode = false;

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
      case 'legendItems':
        return legendItems;
      case 'legendHitBoxes':
        return legendHitBoxes;
      case 'lineWidths':
        return lineWidths;
      case 'columnWidths':
        return columnWidths;
      case 'doughnutMode':
        return doughnutMode;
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
      case 'legendItems':
        legendItems = List<dynamic>.of(value as List);
        break;
      case 'legendHitBoxes':
        legendHitBoxes = List<Map<String, dynamic>>.from(value as List);
        break;
      case 'lineWidths':
        lineWidths = value == null ? null : List<num>.from(value as List);
        break;
      case 'columnWidths':
        columnWidths = value == null ? null : List<num>.from(value as List);
        break;
      case 'doughnutMode':
        doughnutMode = jsTruthy(value);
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
    helpers.extend(this, config);

    // Contains hit boxes for each dataset (in dataset order)
    legendHitBoxes = <Map<String, dynamic>>[];

    // Are we in doughnut mode which has a different data type
    doughnutMode = false;
  }

  // These methods are ordered by lifecycle. Utilities then follow.
  // Any function defined here is inherited by all legend types.
  // Any function can be extended by the legend type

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

  void buildLabels() {
    final me = this;
    final labelOpts = me.options['labels'] as Map;
    var legendItems = jsCall(labelOpts['generateLabels'], [me.chart], me) as List;

    if (jsTruthy(labelOpts['filter'])) {
      legendItems = legendItems.where((item) {
        return jsTruthy(jsCall(labelOpts['filter'], [item, me.chart!.data]));
      }).toList();
    }

    if (jsTruthy(me.options['reverse'])) {
      // PORT NOTE: JS `Array#reverse` (in place).
      for (var i = 0, j = legendItems.length - 1; i < j; i++, j--) {
        final tmp = legendItems[i];
        legendItems[i] = legendItems[j];
        legendItems[j] = tmp;
      }
    }

    me.legendItems = legendItems;
  }

  void afterBuildLabels() {}

  //

  void beforeFit() {}

  void fit() {
    final me = this;
    final opts = me.options;
    final labelOpts = opts['labels'] as Map;
    final display = jsTruthy(opts['display']);

    final ctx = me.ctx!;

    final globalDefault = Chart.defaults['global'] as Map;
    const itemOrDefault = helpers.getValueOrDefault;
    final fontSize = itemOrDefault(labelOpts['fontSize'], globalDefault['defaultFontSize']) as num;
    final fontStyle = itemOrDefault(labelOpts['fontStyle'], globalDefault['defaultFontStyle']);
    final fontFamily = itemOrDefault(labelOpts['fontFamily'], globalDefault['defaultFontFamily']);
    final labelFont = helpers.fontString(fontSize, fontStyle, fontFamily);

    // Reset hit boxes
    final hitboxes = me.legendHitBoxes = <Map<String, dynamic>>[];

    final minSize = me.minSize;
    final isHorizontal = me.isHorizontal();

    if (isHorizontal) {
      minSize['width'] = me.maxWidth; // fill all the width
      minSize['height'] = display ? 10 : 0;
    } else {
      minSize['width'] = display ? 10 : 0;
      minSize['height'] = me.maxHeight; // fill all the height
    }

    // Increase sizes here
    if (display) {
      ctx.font = labelFont;
      final padding = labelOpts['padding'] as num;

      if (isHorizontal) {
        // Labels

        // Width of each line of legend boxes. Labels wrap onto multiple lines when there are too many to fit on one
        final lineWidths = me.lineWidths = <num>[0];
        num totalHeight = me.legendItems.isNotEmpty ? fontSize + (padding) : 0;

        ctx.textAlign = 'left';
        ctx.textBaseline = 'top';

        helpers.each(me.legendItems, (dynamic legendItem, dynamic i) {
          final boxWidth = _getBoxWidth(labelOpts, fontSize);
          final width =
              boxWidth + (fontSize / 2) + ctx.measureText(_textOf((legendItem as Map)['text'])).width;

          if (lineWidths[lineWidths.length - 1] + width + padding >= me.width) {
            totalHeight += fontSize + (padding);
            lineWidths.add(me.left);
          }

          // Store the hitbox width and height here. Final position will be updated in `draw`
          _setAt(hitboxes, i as int, <String, dynamic>{
            'left': 0,
            'top': 0,
            'width': width,
            'height': fontSize,
          });

          lineWidths[lineWidths.length - 1] += width + padding;
        });

        minSize['height'] = (minSize['height'] as num) + totalHeight;
      } else {
        final vPadding = padding;
        final columnWidths = me.columnWidths = <num>[];
        num totalWidth = padding;
        num currentColWidth = 0;
        num currentColHeight = 0;
        final itemHeight = fontSize + vPadding;

        helpers.each(me.legendItems, (dynamic legendItem, dynamic i) {
          final boxWidth = _getBoxWidth(labelOpts, fontSize);
          final itemWidth =
              boxWidth + (fontSize / 2) + ctx.measureText(_textOf((legendItem as Map)['text'])).width;

          // If too tall, go to new column
          if (currentColHeight + itemHeight > (minSize['height'] as num)) {
            totalWidth += currentColWidth + padding;
            columnWidths.add(currentColWidth); // previous column width

            currentColWidth = 0;
            currentColHeight = 0;
          }

          // Get max width
          currentColWidth = math.max(currentColWidth, itemWidth);
          currentColHeight += itemHeight;

          // Store the hitbox width and height here. Final position will be updated in `draw`
          _setAt(hitboxes, i as int, <String, dynamic>{
            'left': 0,
            'top': 0,
            'width': itemWidth,
            'height': fontSize,
          });
        });

        totalWidth += currentColWidth;
        columnWidths.add(currentColWidth);
        minSize['width'] = (minSize['width'] as num) + totalWidth;
      }
    }

    me.width = (minSize['width'] as num).toDouble();
    me.height = (minSize['height'] as num).toDouble();
  }

  /// PORT NOTE: JS `array[i] = value` (the hit boxes are written in order).
  static void _setAt(List<Map<String, dynamic>> list, int i, Map<String, dynamic> value) {
    if (i < list.length) {
      list[i] = value;
    } else {
      list.add(value);
    }
  }

  void afterFit() {}

  // Shared Methods
  @override
  bool isHorizontal() {
    return options['position'] == 'top' || options['position'] == 'bottom';
  }

  /// PORT NOTE: the JS legend has no `getPadding` (the layout service checks
  /// `if (box.getPadding)`); returns `null`.
  @override
  Map<String, dynamic>? getPadding() => null;

  // Actually draw the legend on the canvas
  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final me = this;
    final opts = me.options;
    final labelOpts = opts['labels'] as Map;
    final globalDefault = Chart.defaults['global'] as Map;
    final lineDefault = (globalDefault['elements'] as Map)['line'] as Map;
    final legendWidth = me.width;
    final lineWidths = me.lineWidths;

    if (jsTruthy(opts['display'])) {
      final ctx = me.ctx!;
      Map<String, dynamic> cursor;
      const itemOrDefault = helpers.getValueOrDefault;
      final fontColor = itemOrDefault(labelOpts['fontColor'], globalDefault['defaultFontColor']);
      final fontSize = itemOrDefault(labelOpts['fontSize'], globalDefault['defaultFontSize']) as num;
      final fontStyle = itemOrDefault(labelOpts['fontStyle'], globalDefault['defaultFontStyle']);
      final fontFamily = itemOrDefault(labelOpts['fontFamily'], globalDefault['defaultFontFamily']);
      final labelFont = helpers.fontString(fontSize, fontStyle, fontFamily);
      final padding = labelOpts['padding'] as num;

      // Canvas setup
      ctx.textAlign = 'left';
      ctx.textBaseline = 'top';
      ctx.lineWidth = 0.5;
      ctx.strokeStyle = helpers.toCanvasStyle(fontColor); // for strikethrough effect
      ctx.fillStyle = helpers.toCanvasStyle(fontColor); // render in correct colour
      ctx.font = labelFont;

      final boxWidth = _getBoxWidth(labelOpts, fontSize);
      final hitboxes = me.legendHitBoxes;

      // current position
      void drawLegendBox(num x, num y, Map legendItem) {
        if (boxWidth.isNaN || boxWidth <= 0) {
          return;
        }

        // Set the ctx for the box
        ctx.save();

        ctx.fillStyle = helpers.toCanvasStyle(itemOrDefault(legendItem['fillStyle'], globalDefault['defaultColor']));
        // PORT NOTE: JS ignores assignments of `undefined` (and invalid values) to
        // these context properties; `null` values are skipped here.
        final lineCap = itemOrDefault(legendItem['lineCap'], lineDefault['borderCapStyle']);
        if (lineCap != null) ctx.lineCap = jsToString(lineCap);
        final lineDashOffset = itemOrDefault(legendItem['lineDashOffset'], lineDefault['borderDashOffset']);
        if (lineDashOffset != null) ctx.lineDashOffset = jsNumber(lineDashOffset);
        final lineJoin = itemOrDefault(legendItem['lineJoin'], lineDefault['borderJoinStyle']);
        if (lineJoin != null) ctx.lineJoin = jsToString(lineJoin);
        final lineWidth = itemOrDefault(legendItem['lineWidth'], lineDefault['borderWidth']);
        if (lineWidth != null) ctx.lineWidth = jsNumber(lineWidth);
        ctx.strokeStyle = helpers.toCanvasStyle(itemOrDefault(legendItem['strokeStyle'], globalDefault['defaultColor']));
        final isLineWidthZero = (itemOrDefault(legendItem['lineWidth'], lineDefault['borderWidth']) == 0);

        // PORT NOTE: `if (ctx.setLineDash)` is always true here (IE 9 and 10
        // do not support line dash).
        {
          // IE 9 and 10 do not support line dash
          final lineDash = itemOrDefault(legendItem['lineDash'], lineDefault['borderDash']);
          if (lineDash is List) {
            ctx.setLineDash(lineDash.map((e) => jsNumber(e).toJS).toList().toJS);
          }
        }

        if (jsTruthy(opts['labels']) && jsTruthy(labelOpts['usePointStyle'])) {
          // Recalculate x and y for drawPoint() because its expecting
          // x and y to be center of figure (instead of top left)
          final radius = fontSize * math.sqrt2 / 2;
          final offSet = radius / math.sqrt2;
          final centerX = x + offSet;
          final centerY = y + offSet;

          // Draw pointStyle as legend symbol
          canvasHelpers.drawPoint(ctx, legendItem['pointStyle'], radius, centerX, centerY);
        } else {
          // Draw box as legend symbol
          if (!isLineWidthZero) {
            ctx.strokeRect(x, y, boxWidth, fontSize);
          }
          ctx.fillRect(x, y, boxWidth, fontSize);
        }

        ctx.restore();
      }

      void fillText(num x, num y, Map legendItem, num textWidth) {
        ctx.fillText(_textOf(legendItem['text']), boxWidth + (fontSize / 2) + x, y);

        if (jsTruthy(legendItem['hidden'])) {
          // Strikethrough the text if hidden
          ctx.beginPath();
          ctx.lineWidth = 2;
          ctx.moveTo(boxWidth + (fontSize / 2) + x, y + (fontSize / 2));
          ctx.lineTo(boxWidth + (fontSize / 2) + x + textWidth, y + (fontSize / 2));
          ctx.stroke();
        }
      }

      // PORT NOTE: JS `lineWidths[n]` / `columnWidths[n]` out of range is
      // `undefined` (NaN in the arithmetic).
      num lineWidthAt(int n) => (helpers.valueAt(lineWidths, n) as num?) ?? double.nan;
      num columnWidthAt(int n) => (helpers.valueAt(me.columnWidths, n) as num?) ?? double.nan;

      // Horizontal
      final isHorizontal = me.isHorizontal();
      if (isHorizontal) {
        cursor = <String, dynamic>{
          'x': me.left + ((legendWidth - lineWidthAt(0)) / 2),
          'y': me.top + padding,
          'line': 0,
        };
      } else {
        cursor = <String, dynamic>{
          'x': me.left + padding,
          'y': me.top + padding,
          'line': 0,
        };
      }

      final itemHeight = fontSize + padding;
      helpers.each(me.legendItems, (dynamic legendItem, dynamic i) {
        final item = legendItem as Map;
        final textWidth = ctx.measureText(_textOf(item['text'])).width;
        final width = boxWidth + (fontSize / 2) + textWidth;
        var x = cursor['x'] as num;
        var y = cursor['y'] as num;

        if (isHorizontal) {
          if (x + width >= legendWidth) {
            y = cursor['y'] = (cursor['y'] as num) + itemHeight;
            cursor['line'] = (cursor['line'] as int) + 1;
            x = cursor['x'] = me.left + ((legendWidth - lineWidthAt(cursor['line'] as int)) / 2);
          }
        } else if (y + itemHeight > me.bottom) {
          x = cursor['x'] = x + columnWidthAt(cursor['line'] as int) + padding;
          y = cursor['y'] = me.top + padding;
          cursor['line'] = (cursor['line'] as int) + 1;
        }

        drawLegendBox(x, y, item);

        hitboxes[i as int]['left'] = x;
        hitboxes[i]['top'] = y;

        // Fill the actual label
        fillText(x, y, item, textWidth);

        if (isHorizontal) {
          cursor['x'] = (cursor['x'] as num) + width + (padding);
        } else {
          cursor['y'] = (cursor['y'] as num) + itemHeight;
        }
      });
    }
  }

  /// Handle an event
  /// @private
  /// @param {IEvent} event - The event to handle
  /// @return {Boolean} true if a change occured
  ///
  /// PORT NOTE: the JS early `return;` (undefined) returns `false` here.
  bool handleEvent(ChartEvent e) {
    final me = this;
    final opts = me.options;
    final type = e.type == 'mouseup' ? 'click' : e.type;
    var changed = false;

    if (type == 'mousemove') {
      if (!jsTruthy(opts['onHover'])) {
        return false;
      }
    } else if (type == 'click') {
      if (!jsTruthy(opts['onClick'])) {
        return false;
      }
    } else {
      return false;
    }

    // Chart event already has relative position in it
    // PORT NOTE: a missing position (JS `undefined`) compares as NaN.
    final num x = e.x ?? double.nan;
    final num y = e.y ?? double.nan;

    if (x >= me.left && x <= me.right && y >= me.top && y <= me.bottom) {
      // See if we are touching one of the dataset boxes
      final lh = me.legendHitBoxes;
      for (var i = 0; i < lh.length; ++i) {
        final hitBox = lh[i];
        final hbLeft = hitBox['left'] as num;
        final hbTop = hitBox['top'] as num;

        if (x >= hbLeft &&
            x <= hbLeft + (hitBox['width'] as num) &&
            y >= hbTop &&
            y <= hbTop + (hitBox['height'] as num)) {
          // Touching an element
          if (type == 'click') {
            // use e.native for backwards compatibility
            jsCall(opts['onClick'], [e.native, helpers.valueAt(me.legendItems, i)], me);
            changed = true;
            break;
          } else if (type == 'mousemove') {
            // use e.native for backwards compatibility
            jsCall(opts['onHover'], [e.native, helpers.valueAt(me.legendItems, i)], me);
            changed = true;
            break;
          }
        }
      }
    }

    return changed;
  }
}

void _createNewLegendAndAttach(Chart chart, Map<String, dynamic> legendOpts) {
  final legend = Legend(<String, dynamic>{
    'ctx': chart.ctx,
    'options': legendOpts,
    'chart': chart,
  });

  layout.configure(chart, legend, legendOpts);
  layout.addBox(chart, legend);
  chart.legend = legend;
}

Map<String, dynamic> _asOptions(Object? value) {
  if (value is Map<String, dynamic>) return value;
  return Map<String, dynamic>.from(value as Map);
}

/// JS `module.exports = function(Chart) {...}` of plugin.legend.js: writes
/// `Chart.defaults.global.legend` and returns the legend plugin.
ChartPlugin initPluginLegend() {
  _initLegendDefaults();

  return ChartPlugin(
    id: 'legend',
    hooks: <String, Function>{
      'beforeInit': (Chart chart) {
        final legendOpts = chart.options['legend'];

        if (jsTruthy(legendOpts)) {
          _createNewLegendAndAttach(chart, _asOptions(legendOpts));
        }
      },
      'beforeUpdate': (Chart chart) {
        final rawLegendOpts = chart.options['legend'];
        final legend = chart.legend;

        if (jsTruthy(rawLegendOpts)) {
          final legendOpts =
              helpers.configMerge((Chart.defaults['global'] as Map)['legend'] as Map, rawLegendOpts as Map);

          if (legend != null) {
            layout.configure(chart, legend, legendOpts);
            legend.options = legendOpts;
          } else {
            _createNewLegendAndAttach(chart, legendOpts);
          }
        } else if (legend != null) {
          layout.removeBox(chart, legend);
          chart.legend = null;
        }
      },
      'afterEvent': (Chart chart, ChartEvent e) {
        final legend = chart.legend;
        if (legend != null) {
          legend.handleEvent(e);
        }
      },
    },
  );
}
