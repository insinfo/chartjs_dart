// Port of Chart.js 2.6.0 `src/core/core.tooltip.js`.

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../platforms/platform.dart' show ChartEvent;
import 'core_canvas_helpers.dart' as canvasHelpers;
import 'core_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// Helper method to merge the opacity into a color
String _mergeOpacity(Object? colorString, num opacity) {
  final color = helpers.color(colorString);
  return (color.alpha(opacity * _num(color.alpha())) as dynamic).rgbaString() as String;
}

/// JS module init: `Chart.defaults.global.tooltips`.
///
/// PORT NOTE: the default callbacks are called through [jsCall] with the
/// tooltip (the JS `this`) as an extra trailing argument (none of the
/// defaults needs it).
void initCoreTooltip() {
  (Chart.defaults['global'] as Map)['tooltips'] = <String, dynamic>{
    'enabled': true,
    'custom': null,
    'mode': 'nearest',
    'position': 'average',
    'intersect': true,
    'backgroundColor': 'rgba(0,0,0,0.8)',
    'titleFontStyle': 'bold',
    'titleSpacing': 2,
    'titleMarginBottom': 6,
    'titleFontColor': '#fff',
    'titleAlign': 'left',
    'bodySpacing': 2,
    'bodyFontColor': '#fff',
    'bodyAlign': 'left',
    'footerFontStyle': 'bold',
    'footerSpacing': 2,
    'footerMarginTop': 6,
    'footerFontColor': '#fff',
    'footerAlign': 'left',
    'yPadding': 6,
    'xPadding': 6,
    'caretPadding': 2,
    'caretSize': 5,
    'cornerRadius': 6,
    'multiKeyBackground': '#fff',
    'displayColors': true,
    'borderColor': 'rgba(0,0,0,0)',
    'borderWidth': 0,
    'callbacks': <String, dynamic>{
      // Args are: (tooltipItems, data)
      'beforeTitle': helpers.noop,
      'title': (dynamic tooltipItems, dynamic data) {
        // Pick first xLabel for now
        Object? title = '';
        final labels = (data as Map?)?['labels'] as List?;
        final labelCount = labels != null ? labels.length : 0;

        if ((tooltipItems as List).isNotEmpty) {
          final item = tooltipItems[0] as Map;

          if (jsTruthy(item['xLabel'])) {
            title = item['xLabel'];
          } else if (labelCount > 0 && _num(item['index']) < labelCount) {
            title = labels![(item['index'] as num).toInt()];
          }
        }

        return title;
      },
      'afterTitle': helpers.noop,

      // Args are: (tooltipItems, data)
      'beforeBody': helpers.noop,

      // Args are: (tooltipItem, data)
      'beforeLabel': helpers.noop,
      'label': (dynamic tooltipItem, dynamic data) {
        final datasets = (data as Map)['datasets'] as List;
        final dataset = datasets[((tooltipItem as Map)['datasetIndex'] as num).toInt()] as Map;
        Object? label = jsOr(dataset['label'], '');

        if (jsTruthy(label)) {
          label = '${jsToString(label)}: ';
        }
        label = '${jsToString(label)}${jsToString(tooltipItem['yLabel'])}';
        return label;
      },
      'labelColor': (dynamic tooltipItem, dynamic chart) {
        final meta = (chart as Chart).getDatasetMeta(((tooltipItem as Map)['datasetIndex'] as num).toInt());
        final activeElement = meta.data[(tooltipItem['index'] as num).toInt()];
        final view = activeElement.$view!;
        return <String, dynamic>{
          'borderColor': view['borderColor'],
          'backgroundColor': view['backgroundColor'],
        };
      },
      'afterLabel': helpers.noop,

      // Args are: (tooltipItems, data)
      'afterBody': helpers.noop,

      // Args are: (tooltipItems, data)
      'beforeFooter': helpers.noop,
      'footer': helpers.noop,
      'afterFooter': helpers.noop,
    },
  };
}

/// Helper to push or concat based on if the 2nd parameter is an array or not
List<dynamic> _pushOrConcat(List<dynamic> base, Object? toPush) {
  if (jsTruthy(toPush)) {
    if (helpers.isArray(toPush)) {
      // base = base.concat(toPush);
      base.addAll(toPush as List);
    } else {
      base.add(toPush);
    }
  }

  return base;
}

/// Private helper to create a tooltip item model
/// @param element : the chart element (point, arc, bar) to create the tooltip item for
/// @return : new tooltip item
Map<String, dynamic> _createTooltipItem(Element element) {
  final xScale = element.$xScale;
  final yScale = element.$yScale ?? element.$scale; // handle radar || polarArea charts
  final index = element.$index, datasetIndex = element.$datasetIndex;

  return <String, dynamic>{
    'xLabel': xScale != null ? xScale.getLabelForIndex(index!, datasetIndex!) : '',
    'yLabel': yScale != null ? yScale.getLabelForIndex(index!, datasetIndex!) : '',
    'index': index,
    'datasetIndex': datasetIndex,
    'x': element.$model!['x'],
    'y': element.$model!['y'],
  };
}

/// Helper to get the reset model for the tooltip
/// @param tooltipOpts {Object} the tooltip options
Map<String, dynamic> _getBaseModel(Map tooltipOpts) {
  final globalDefaults = Chart.defaults['global'] as Map;
  const getValueOrDefault = helpers.getValueOrDefault;

  return <String, dynamic>{
    // Positioning
    'xPadding': tooltipOpts['xPadding'],
    'yPadding': tooltipOpts['yPadding'],
    'xAlign': tooltipOpts['xAlign'],
    'yAlign': tooltipOpts['yAlign'],

    // Body
    'bodyFontColor': tooltipOpts['bodyFontColor'],
    '_bodyFontFamily': getValueOrDefault(tooltipOpts['bodyFontFamily'], globalDefaults['defaultFontFamily']),
    '_bodyFontStyle': getValueOrDefault(tooltipOpts['bodyFontStyle'], globalDefaults['defaultFontStyle']),
    '_bodyAlign': tooltipOpts['bodyAlign'],
    'bodyFontSize': getValueOrDefault(tooltipOpts['bodyFontSize'], globalDefaults['defaultFontSize']),
    'bodySpacing': tooltipOpts['bodySpacing'],

    // Title
    'titleFontColor': tooltipOpts['titleFontColor'],
    '_titleFontFamily': getValueOrDefault(tooltipOpts['titleFontFamily'], globalDefaults['defaultFontFamily']),
    '_titleFontStyle': getValueOrDefault(tooltipOpts['titleFontStyle'], globalDefaults['defaultFontStyle']),
    'titleFontSize': getValueOrDefault(tooltipOpts['titleFontSize'], globalDefaults['defaultFontSize']),
    '_titleAlign': tooltipOpts['titleAlign'],
    'titleSpacing': tooltipOpts['titleSpacing'],
    'titleMarginBottom': tooltipOpts['titleMarginBottom'],

    // Footer
    'footerFontColor': tooltipOpts['footerFontColor'],
    '_footerFontFamily': getValueOrDefault(tooltipOpts['footerFontFamily'], globalDefaults['defaultFontFamily']),
    '_footerFontStyle': getValueOrDefault(tooltipOpts['footerFontStyle'], globalDefaults['defaultFontStyle']),
    'footerFontSize': getValueOrDefault(tooltipOpts['footerFontSize'], globalDefaults['defaultFontSize']),
    '_footerAlign': tooltipOpts['footerAlign'],
    'footerSpacing': tooltipOpts['footerSpacing'],
    'footerMarginTop': tooltipOpts['footerMarginTop'],

    // Appearance
    'caretSize': tooltipOpts['caretSize'],
    'cornerRadius': tooltipOpts['cornerRadius'],
    'backgroundColor': tooltipOpts['backgroundColor'],
    'opacity': 0,
    'legendColorBackground': tooltipOpts['multiKeyBackground'],
    'displayColors': tooltipOpts['displayColors'],
    'borderColor': tooltipOpts['borderColor'],
    'borderWidth': tooltipOpts['borderWidth'],
  };
}

/// Get the size of the tooltip
Map<String, dynamic> _getTooltipSize(Tooltip tooltip, Map<String, dynamic> model) {
  final ctx = tooltip.$chart!.ctx!;

  var height = _num(model['yPadding']) * 2; // Tooltip Padding
  double width = 0;

  // Count of all lines in the body
  final body = model['body'] as List;
  var combinedBodyLength = body.fold<int>(0, (int count, dynamic bodyItem) {
    return count +
        ((bodyItem as Map)['before'] as List).length +
        (bodyItem['lines'] as List).length +
        (bodyItem['after'] as List).length;
  });
  combinedBodyLength += (model['beforeBody'] as List).length + (model['afterBody'] as List).length;

  final titleLineCount = (model['title'] as List).length;
  final footerLineCount = (model['footer'] as List).length;
  final titleFontSize = _num(model['titleFontSize']),
      bodyFontSize = _num(model['bodyFontSize']),
      footerFontSize = _num(model['footerFontSize']);

  height += titleLineCount * titleFontSize; // Title Lines
  height += titleLineCount != 0 ? (titleLineCount - 1) * _num(model['titleSpacing']) : 0; // Title Line Spacing
  height += titleLineCount != 0 ? _num(model['titleMarginBottom']) : 0; // Title's bottom Margin
  height += combinedBodyLength * bodyFontSize; // Body Lines
  height += combinedBodyLength != 0 ? (combinedBodyLength - 1) * _num(model['bodySpacing']) : 0; // Body Line Spacing
  height += footerLineCount != 0 ? _num(model['footerMarginTop']) : 0; // Footer Margin
  height += footerLineCount * (footerFontSize); // Footer Lines
  height += footerLineCount != 0 ? (footerLineCount - 1) * _num(model['footerSpacing']) : 0; // Footer Line Spacing

  // Title width
  double widthPadding = 0;
  void maxLineWidth(Object? line) {
    final w = ctx.measureText(jsToString(line)).width + widthPadding;
    // JS Math.max (NaN propagates)
    width = (width.isNaN || w.isNaN) ? double.nan : (w > width ? w : width);
  }

  ctx.font = helpers.fontString(titleFontSize, model['_titleFontStyle'], model['_titleFontFamily']);
  helpers.each(model['title'], maxLineWidth);

  // Body width
  ctx.font = helpers.fontString(bodyFontSize, model['_bodyFontStyle'], model['_bodyFontFamily']);
  helpers.each(<dynamic>[...model['beforeBody'] as List, ...model['afterBody'] as List], maxLineWidth);

  // Body lines may include some extra width due to the color box
  widthPadding = jsTruthy(model['displayColors']) ? (bodyFontSize + 2) : 0;
  helpers.each(body, (Object? bodyItem) {
    final item = bodyItem as Map;
    helpers.each(item['before'], maxLineWidth);
    helpers.each(item['lines'], maxLineWidth);
    helpers.each(item['after'], maxLineWidth);
  });

  // Reset back to 0
  widthPadding = 0;

  // Footer width
  ctx.font = helpers.fontString(footerFontSize, model['_footerFontStyle'], model['_footerFontFamily']);
  helpers.each(model['footer'], maxLineWidth);

  // Add padding
  width += 2 * _num(model['xPadding']);

  return <String, dynamic>{
    'width': width,
    'height': height,
  };
}

/// Helper to get the alignment of a tooltip given the size
Map<String, dynamic> _determineAlignment(Tooltip tooltip, Map<String, dynamic> size) {
  final model = tooltip.$model!;
  final chart = tooltip.$chart!;
  final chartArea = tooltip.$chart!.chartArea!;
  var xAlign = 'center';
  var yAlign = 'center';

  final sizeWidth = _num(size['width']);
  final sizeHeight = _num(size['height']);
  final chartWidth = _num(chart.width);
  final chartHeight = _num(chart.height);

  if (_num(model['y']) < sizeHeight) {
    yAlign = 'top';
  } else if (_num(model['y']) > (chartHeight - sizeHeight)) {
    yAlign = 'bottom';
  }

  bool Function(double x) lf, rf; // functions to determine left, right alignment
  bool Function(double x) olf, orf; // functions to determine if left/right alignment causes tooltip to go outside chart
  String Function(double y) yf; // function to get the y alignment if the tooltip goes outside of the left or right edges
  final midX = (_num(chartArea['left']) + _num(chartArea['right'])) / 2;
  final midY = (_num(chartArea['top']) + _num(chartArea['bottom'])) / 2;

  if (yAlign == 'center') {
    lf = (double x) {
      return x <= midX;
    };
    rf = (double x) {
      return x > midX;
    };
  } else {
    lf = (double x) {
      return x <= (sizeWidth / 2);
    };
    rf = (double x) {
      return x >= (chartWidth - (sizeWidth / 2));
    };
  }

  olf = (double x) {
    return x + sizeWidth > chartWidth;
  };
  orf = (double x) {
    return x - sizeWidth < 0;
  };
  yf = (double y) {
    return y <= midY ? 'top' : 'bottom';
  };

  if (lf(_num(model['x']))) {
    xAlign = 'left';

    // Is tooltip too wide and goes over the right side of the chart.?
    if (olf(_num(model['x']))) {
      xAlign = 'center';
      yAlign = yf(_num(model['y']));
    }
  } else if (rf(_num(model['x']))) {
    xAlign = 'right';

    // Is tooltip too wide and goes outside left edge of canvas?
    if (orf(_num(model['x']))) {
      xAlign = 'center';
      yAlign = yf(_num(model['y']));
    }
  }

  final opts = tooltip.$options!;
  return <String, dynamic>{
    'xAlign': jsTruthy(opts['xAlign']) ? opts['xAlign'] : xAlign,
    'yAlign': jsTruthy(opts['yAlign']) ? opts['yAlign'] : yAlign,
  };
}

/// @Helper to get the location a tooltip needs to be placed at given the initial position (via the vm) and the size and alignment
Map<String, dynamic> _getBackgroundPoint(Map vm, Map size, Map alignment) {
  // Background Position
  var x = _num(vm['x']);
  var y = _num(vm['y']);

  final caretSize = _num(vm['caretSize']),
      caretPadding = _num(vm['caretPadding']),
      cornerRadius = _num(vm['cornerRadius']),
      xAlign = alignment['xAlign'],
      yAlign = alignment['yAlign'],
      paddingAndSize = caretSize + caretPadding,
      radiusAndPadding = cornerRadius + caretPadding;

  if (xAlign == 'right') {
    x -= _num(size['width']);
  } else if (xAlign == 'center') {
    x -= (_num(size['width']) / 2);
  }

  if (yAlign == 'top') {
    y += paddingAndSize;
  } else if (yAlign == 'bottom') {
    y -= _num(size['height']) + paddingAndSize;
  } else {
    y -= (_num(size['height']) / 2);
  }

  if (yAlign == 'center') {
    if (xAlign == 'left') {
      x += paddingAndSize;
    } else if (xAlign == 'right') {
      x -= paddingAndSize;
    }
  } else if (xAlign == 'left') {
    x -= radiusAndPadding;
  } else if (xAlign == 'right') {
    x += radiusAndPadding;
  }

  return <String, dynamic>{
    'x': x,
    'y': y,
  };
}

/// JS comparator result (any value) -> Dart `int` (`NaN`/non-number → 0).
int _compareResult(Object? ret) {
  final n = ret is bool ? (ret ? 1.0 : 0.0) : (ret == null ? double.nan : jsNumber(ret));
  return n.isNaN ? 0 : n.sign.toInt();
}

/// JS `a.sort(compare)` is stable (ES2019); Dart's `List.sort` is not
/// guaranteed to be.
/// PORT NOTE: stable insertion sort.
void _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  for (var i = 1; i < list.length; i++) {
    final item = list[i];
    var j = i - 1;
    while (j >= 0 && compare(list[j], item) > 0) {
      list[j + 1] = list[j];
      j--;
    }
    list[j + 1] = item;
  }
}

/// JS `Chart.Tooltip`.
class Tooltip extends Element {
  /// PORT NOTE: JS `new Chart.Tooltip(config, chart)` forwards both arguments
  /// to `initialize`, which ignores them; [chart] is accepted for
  /// compatibility and unused.
  Tooltip([Map<String, dynamic>? configuration, Chart? chart]) : super(configuration);

  /// JS `_chartInstance` (deprecated, backward compatibility).
  Chart? $chartInstance;

  /// JS `_data`: the chart data.
  Map<String, dynamic>? $data;

  /// JS `_options`: the tooltip options.
  Map<String, dynamic>? $options;

  /// JS `_active`: the active elements.
  List<Element> $active = <Element>[];

  /// JS `_lastActive`.
  List<Element>? $lastActive;

  /// JS `_eventPosition`: `{x, y}`.
  Map<String, dynamic>? $eventPosition;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case '_chartInstance':
        return $chartInstance;
      case '_data':
        return $data;
      case '_options':
        return $options;
      case '_active':
        return $active;
      case '_lastActive':
        return $lastActive;
      case '_eventPosition':
        return $eventPosition;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case '_chartInstance':
        $chartInstance = value as Chart?;
        break;
      case '_data':
        $data = value == null
            ? null
            : (value is Map<String, dynamic> ? value : Map<String, dynamic>.from(value as Map));
        break;
      case '_options':
        $options = value == null
            ? null
            : (value is Map<String, dynamic> ? value : Map<String, dynamic>.from(value as Map));
        break;
      case '_active':
        $active = value == null ? <Element>[] : List<Element>.from(value as List);
        break;
      case '_lastActive':
        $lastActive = value == null ? null : List<Element>.from(value as List);
        break;
      case '_eventPosition':
        $eventPosition = value == null
            ? null
            : (value is Map<String, dynamic> ? value : Map<String, dynamic>.from(value as Map));
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void initialize([Map<String, dynamic>? configuration]) {
    // PORT NOTE: JS would throw if `_options` is undefined; an empty map is used.
    $model = _getBaseModel($options ?? <String, dynamic>{});
  }

  Map get _callbacks => $options!['callbacks'] as Map;

  /// Get the title
  /// Args are: (tooltipItem, data)
  List<dynamic> getTitle(List<dynamic> tooltipItems, Map<String, dynamic>? data) {
    final me = this;
    final callbacks = me._callbacks;

    final beforeTitle = jsCall(callbacks['beforeTitle'], [tooltipItems, data], me),
        title = jsCall(callbacks['title'], [tooltipItems, data], me),
        afterTitle = jsCall(callbacks['afterTitle'], [tooltipItems, data], me);

    var lines = <dynamic>[];
    lines = _pushOrConcat(lines, beforeTitle);
    lines = _pushOrConcat(lines, title);
    lines = _pushOrConcat(lines, afterTitle);

    return lines;
  }

  /// Args are: (tooltipItem, data)
  List<dynamic> getBeforeBody(List<dynamic> tooltipItems, Map<String, dynamic>? data) {
    final lines = jsCall(_callbacks['beforeBody'], [tooltipItems, data], this);
    return helpers.isArray(lines)
        ? lines as List<dynamic>
        : lines != null
            ? <dynamic>[lines]
            : <dynamic>[];
  }

  /// Args are: (tooltipItem, data)
  List<dynamic> getBody(List<dynamic> tooltipItems, Map<String, dynamic>? data) {
    final me = this;
    final callbacks = me._callbacks;
    final bodyItems = <dynamic>[];

    helpers.each(tooltipItems, (Object? tooltipItem) {
      final bodyItem = <String, dynamic>{
        'before': <dynamic>[],
        'lines': <dynamic>[],
        'after': <dynamic>[],
      };
      _pushOrConcat(bodyItem['before'] as List, jsCall(callbacks['beforeLabel'], [tooltipItem, data], me));
      _pushOrConcat(bodyItem['lines'] as List, jsCall(callbacks['label'], [tooltipItem, data], me));
      _pushOrConcat(bodyItem['after'] as List, jsCall(callbacks['afterLabel'], [tooltipItem, data], me));

      bodyItems.add(bodyItem);
    });

    return bodyItems;
  }

  /// Args are: (tooltipItem, data)
  List<dynamic> getAfterBody(List<dynamic> tooltipItems, Map<String, dynamic>? data) {
    final lines = jsCall(_callbacks['afterBody'], [tooltipItems, data], this);
    return helpers.isArray(lines)
        ? lines as List<dynamic>
        : lines != null
            ? <dynamic>[lines]
            : <dynamic>[];
  }

  /// Get the footer and beforeFooter and afterFooter lines
  /// Args are: (tooltipItem, data)
  List<dynamic> getFooter(List<dynamic> tooltipItems, Map<String, dynamic>? data) {
    final me = this;
    final callbacks = me._callbacks;

    final beforeFooter = jsCall(callbacks['beforeFooter'], [tooltipItems, data], me);
    final footer = jsCall(callbacks['footer'], [tooltipItems, data], me);
    final afterFooter = jsCall(callbacks['afterFooter'], [tooltipItems, data], me);

    var lines = <dynamic>[];
    lines = _pushOrConcat(lines, beforeFooter);
    lines = _pushOrConcat(lines, footer);
    lines = _pushOrConcat(lines, afterFooter);

    return lines;
  }

  Tooltip update([bool? changed]) {
    final me = this;
    final opts = me.$options!;

    // Need to regenerate the model because its faster than using extend and it is necessary due to the optimization in Chart.Element.transition
    // that does _view = _model if ease === 1. This causes the 2nd tooltip update to set properties in both the view and model at the same time
    // which breaks any animations.
    final existingModel = me.$model!;
    final model = me.$model = _getBaseModel(opts);
    final active = me.$active;

    final data = me.$data;

    // In the case where active.length === 0 we need to keep these at existing values for good animations
    Map<String, dynamic> alignment = <String, dynamic>{
      'xAlign': existingModel['xAlign'],
      'yAlign': existingModel['yAlign'],
    };
    Map<String, dynamic> backgroundPoint = <String, dynamic>{
      'x': existingModel['x'],
      'y': existingModel['y'],
    };
    Map<String, dynamic> tooltipSize = <String, dynamic>{
      'width': existingModel['width'],
      'height': existingModel['height'],
    };
    Map tooltipPosition = <String, dynamic>{
      'x': existingModel['caretX'],
      'y': existingModel['caretY'],
    };


    if (active.isNotEmpty) {
      model['opacity'] = 1;

      final labelColors = <dynamic>[];
      tooltipPosition = jsCall(Tooltip.positioners[opts['position']]!, [active, me.$eventPosition]) as Map;

      var tooltipItems = <dynamic>[];
      for (var i = 0, len = active.length; i < len; ++i) {
        tooltipItems.add(_createTooltipItem(active[i]));
      }

      // If the user provided a filter function, use it to modify the tooltip items
      if (jsTruthy(opts['filter'])) {
        tooltipItems = tooltipItems.where((dynamic a) {
          return jsTruthy(jsCall(opts['filter'], [a, data]));
        }).toList();
      }

      // If the user provided a sorting function, use it to modify the tooltip items
      if (jsTruthy(opts['itemSort'])) {
        _stableSort(tooltipItems, (dynamic a, dynamic b) {
          return _compareResult(jsCall(opts['itemSort'], [a, b, data]));
        });
      }

      // Determine colors for boxes
      helpers.each(tooltipItems, (Object? tooltipItem) {
        labelColors.add(jsCall((opts['callbacks'] as Map)['labelColor'], [tooltipItem, me.$chart], me));
      });

      // Build the Text Lines
      model['title'] = me.getTitle(tooltipItems, data);
      model['beforeBody'] = me.getBeforeBody(tooltipItems, data);
      model['body'] = me.getBody(tooltipItems, data);
      model['afterBody'] = me.getAfterBody(tooltipItems, data);
      model['footer'] = me.getFooter(tooltipItems, data);

      // Initial positioning and colors
      model['x'] = jsRound(_roundArg(tooltipPosition['x']));
      model['y'] = jsRound(_roundArg(tooltipPosition['y']));
      model['caretPadding'] = opts['caretPadding'];
      model['labelColors'] = labelColors;

      // data points
      model['dataPoints'] = tooltipItems;

      // We need to determine alignment of the tooltip
      tooltipSize = _getTooltipSize(this, model);
      alignment = _determineAlignment(this, tooltipSize);
      // Final Size and Position
      backgroundPoint = _getBackgroundPoint(model, tooltipSize, alignment);
    } else {
      model['opacity'] = 0;
    }

    model['xAlign'] = alignment['xAlign'];
    model['yAlign'] = alignment['yAlign'];
    model['x'] = backgroundPoint['x'];
    model['y'] = backgroundPoint['y'];
    model['width'] = tooltipSize['width'];
    model['height'] = tooltipSize['height'];

    // Point where the caret on the tooltip points to
    model['caretX'] = tooltipPosition['x'];
    model['caretY'] = tooltipPosition['y'];

    me.$model = model;

    if (changed == true && jsTruthy(opts['custom'])) {
      jsCall(opts['custom'], [model], me);
    }

    return me;
  }

  void drawCaret(Map tooltipPoint, Map size) {
    final ctx = $chart!.ctx!;
    final vm = $view!;
    final caretPosition = getCaretPosition(tooltipPoint, size, vm);

    ctx.lineTo(caretPosition['x1'] as num, caretPosition['y1'] as num);
    ctx.lineTo(caretPosition['x2'] as num, caretPosition['y2'] as num);
    ctx.lineTo(caretPosition['x3'] as num, caretPosition['y3'] as num);
  }

  Map<String, dynamic> getCaretPosition(Map tooltipPoint, Map size, Map vm) {
    double x1, x2, x3;
    double y1, y2, y3;
    final caretSize = _num(vm['caretSize']);
    final cornerRadius = _num(vm['cornerRadius']);
    final xAlign = vm['xAlign'], yAlign = vm['yAlign'];
    final ptX = _num(tooltipPoint['x']), ptY = _num(tooltipPoint['y']);
    final width = _num(size['width']), height = _num(size['height']);

    if (yAlign == 'center') {
      y2 = ptY + (height / 2);

      if (xAlign == 'left') {
        x1 = ptX;
        x2 = x1 - caretSize;
        x3 = x1;

        y1 = y2 + caretSize;
        y3 = y2 - caretSize;
      } else {
        x1 = ptX + width;
        x2 = x1 + caretSize;
        x3 = x1;

        y1 = y2 - caretSize;
        y3 = y2 + caretSize;
      }
    } else {
      if (xAlign == 'left') {
        x2 = ptX + cornerRadius + (caretSize);
        x1 = x2 - caretSize;
        x3 = x2 + caretSize;
      } else if (xAlign == 'right') {
        x2 = ptX + width - cornerRadius - caretSize;
        x1 = x2 - caretSize;
        x3 = x2 + caretSize;
      } else {
        x2 = ptX + (width / 2);
        x1 = x2 - caretSize;
        x3 = x2 + caretSize;
      }
      if (yAlign == 'top') {
        y1 = ptY;
        y2 = y1 - caretSize;
        y3 = y1;
      } else {
        y1 = ptY + height;
        y2 = y1 + caretSize;
        y3 = y1;
        // invert drawing order
        final tmp = x3;
        x3 = x1;
        x1 = tmp;
      }
    }
    return <String, dynamic>{'x1': x1, 'x2': x2, 'x3': x3, 'y1': y1, 'y2': y2, 'y3': y3};
  }

  void drawTitle(Map pt, Map vm, web.CanvasRenderingContext2D ctx, num opacity) {
    final title = vm['title'] as List;

    if (title.isNotEmpty) {
      ctx.textAlign = jsToString(vm['_titleAlign']);
      ctx.textBaseline = 'top';

      final titleFontSize = _num(vm['titleFontSize']), titleSpacing = _num(vm['titleSpacing']);

      ctx.fillStyle = helpers.toCanvasStyle(_mergeOpacity(vm['titleFontColor'], opacity));
      ctx.font = helpers.fontString(titleFontSize, vm['_titleFontStyle'], vm['_titleFontFamily']);

      for (var i = 0, len = title.length; i < len; ++i) {
        ctx.fillText(jsToString(title[i]), _num(pt['x']), _num(pt['y']));
        pt['y'] = _num(pt['y']) + titleFontSize + titleSpacing; // Line Height and spacing

        if (i + 1 == title.length) {
          pt['y'] = _num(pt['y']) + _num(vm['titleMarginBottom']) - titleSpacing; // If Last, add margin, remove spacing
        }
      }
    }
  }

  void drawBody(Map pt, Map vm, web.CanvasRenderingContext2D ctx, num opacity) {
    final bodyFontSize = _num(vm['bodyFontSize']);
    final bodySpacing = _num(vm['bodySpacing']);
    final body = vm['body'];

    ctx.textAlign = jsToString(vm['_bodyAlign']);
    ctx.textBaseline = 'top';

    final textColor = _mergeOpacity(vm['bodyFontColor'], opacity);
    ctx.fillStyle = helpers.toCanvasStyle(textColor);
    ctx.font = helpers.fontString(bodyFontSize, vm['_bodyFontStyle'], vm['_bodyFontFamily']);

    // Before Body
    double xLinePadding = 0;
    void fillLineOfText(Object? line) {
      ctx.fillText(jsToString(line), _num(pt['x']) + xLinePadding, _num(pt['y']));
      pt['y'] = _num(pt['y']) + bodyFontSize + bodySpacing;
    }

    // Before body lines
    helpers.each(vm['beforeBody'], fillLineOfText);

    final drawColorBoxes = jsTruthy(vm['displayColors']);
    xLinePadding = drawColorBoxes ? (bodyFontSize + 2) : 0;

    // Draw body lines now
    helpers.each(body, (Object? bodyItem, Object? i) {
      final item = bodyItem as Map;
      helpers.each(item['before'], fillLineOfText);

      helpers.each(item['lines'], (Object? line) {
        // Draw Legend-like boxes if needed
        if (drawColorBoxes) {
          final labelColor = (vm['labelColors'] as List)[i as int] as Map;
          final x = _num(pt['x']);
          final y = _num(pt['y']);

          // Fill a white rect so that colours merge nicely if the opacity is < 1
          ctx.fillStyle = helpers.toCanvasStyle(_mergeOpacity(vm['legendColorBackground'], opacity));
          ctx.fillRect(x, y, bodyFontSize, bodyFontSize);

          // Border
          ctx.strokeStyle = helpers.toCanvasStyle(_mergeOpacity(labelColor['borderColor'], opacity));
          ctx.strokeRect(x, y, bodyFontSize, bodyFontSize);

          // Inner square
          ctx.fillStyle = helpers.toCanvasStyle(_mergeOpacity(labelColor['backgroundColor'], opacity));
          ctx.fillRect(x + 1, y + 1, bodyFontSize - 2, bodyFontSize - 2);

          ctx.fillStyle = helpers.toCanvasStyle(textColor);
        }

        fillLineOfText(line);
      });

      helpers.each(item['after'], fillLineOfText);
    });

    // Reset back to 0 for after body
    xLinePadding = 0;

    // After body lines
    helpers.each(vm['afterBody'], fillLineOfText);
    pt['y'] = _num(pt['y']) - bodySpacing; // Remove last body spacing
  }

  void drawFooter(Map pt, Map vm, web.CanvasRenderingContext2D ctx, num opacity) {
    final footer = vm['footer'] as List;

    if (footer.isNotEmpty) {
      pt['y'] = _num(pt['y']) + _num(vm['footerMarginTop']);

      ctx.textAlign = jsToString(vm['_footerAlign']);
      ctx.textBaseline = 'top';

      ctx.fillStyle = helpers.toCanvasStyle(_mergeOpacity(vm['footerFontColor'], opacity));
      ctx.font = helpers.fontString(vm['footerFontSize'], vm['_footerFontStyle'], vm['_footerFontFamily']);

      helpers.each(footer, (Object? line) {
        ctx.fillText(jsToString(line), _num(pt['x']), _num(pt['y']));
        pt['y'] = _num(pt['y']) + _num(vm['footerFontSize']) + _num(vm['footerSpacing']);
      });
    }
  }

  void drawBackground(Map pt, Map vm, web.CanvasRenderingContext2D ctx, Map tooltipSize, num opacity) {
    ctx.fillStyle = helpers.toCanvasStyle(_mergeOpacity(vm['backgroundColor'], opacity));
    ctx.strokeStyle = helpers.toCanvasStyle(_mergeOpacity(vm['borderColor'], opacity));
    canvasHelpers.setContextProperty(ctx, 'lineWidth', vm['borderWidth']);
    final xAlign = vm['xAlign'];
    final yAlign = vm['yAlign'];
    final x = _num(pt['x']);
    final y = _num(pt['y']);
    final width = _num(tooltipSize['width']);
    final height = _num(tooltipSize['height']);
    final radius = _num(vm['cornerRadius']);

    ctx.beginPath();
    ctx.moveTo(x + radius, y);
    if (yAlign == 'top') {
      drawCaret(pt, tooltipSize);
    }
    ctx.lineTo(x + width - radius, y);
    ctx.quadraticCurveTo(x + width, y, x + width, y + radius);
    if (yAlign == 'center' && xAlign == 'right') {
      drawCaret(pt, tooltipSize);
    }
    ctx.lineTo(x + width, y + height - radius);
    ctx.quadraticCurveTo(x + width, y + height, x + width - radius, y + height);
    if (yAlign == 'bottom') {
      drawCaret(pt, tooltipSize);
    }
    ctx.lineTo(x + radius, y + height);
    ctx.quadraticCurveTo(x, y + height, x, y + height - radius);
    if (yAlign == 'center' && xAlign == 'left') {
      drawCaret(pt, tooltipSize);
    }
    ctx.lineTo(x, y + radius);
    ctx.quadraticCurveTo(x, y, x + radius, y);
    ctx.closePath();

    ctx.fill();

    if (_num(vm['borderWidth']) > 0) {
      ctx.stroke();
    }
  }

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final ctx = $chart!.ctx!;
    final vm = $view!;

    if (vm['opacity'] == 0) {
      return;
    }

    final tooltipSize = <String, dynamic>{
      'width': vm['width'],
      'height': vm['height'],
    };
    final pt = <String, dynamic>{
      'x': vm['x'],
      'y': vm['y'],
    };

    // IE11/Edge does not like very small opacities, so snap to 0
    // PORT NOTE: JS `Math.abs(vm.opacity < 1e-3)` (sic) is `Math.abs(bool)`, i.e. 1 or 0.
    final num opacity = _num(vm['opacity']) < 1e-3 ? 0 : _num(vm['opacity']);

    // Truthy/falsey value for empty tooltip
    final hasTooltipContent = (vm['title'] as List).isNotEmpty ||
        (vm['beforeBody'] as List).isNotEmpty ||
        (vm['body'] as List).isNotEmpty ||
        (vm['afterBody'] as List).isNotEmpty ||
        (vm['footer'] as List).isNotEmpty;

    if (jsTruthy($options!['enabled']) && hasTooltipContent) {
      // Draw Background
      drawBackground(pt, vm, ctx, tooltipSize, opacity);

      // Draw Title, Body, and Footer
      pt['x'] = _num(pt['x']) + _num(vm['xPadding']);
      pt['y'] = _num(pt['y']) + _num(vm['yPadding']);

      // Titles
      drawTitle(pt, vm, ctx, opacity);

      // Body
      drawBody(pt, vm, ctx, opacity);

      // Footer
      drawFooter(pt, vm, ctx, opacity);
    }
  }

  /// Handle an event
  /// @private
  /// @param {IEvent} event - The event to handle
  /// @returns {Boolean} true if the tooltip changed
  bool handleEvent(ChartEvent e) {
    final me = this;
    final options = me.$options!;
    var changed = false;

    me.$lastActive = me.$lastActive ?? <Element>[];

    // Find Active Elements for tooltips
    if (e.type == 'mouseout') {
      me.$active = <Element>[];
    } else {
      me.$active = me.$chart!.getElementsAtEventForMode(e, options['mode'], options);
    }

    // Remember Last Actives
    changed = !helpers.arrayEquals(me.$active, me.$lastActive);

    // If tooltip didn't change, do not handle the target event
    if (!changed) {
      return false;
    }

    me.$lastActive = me.$active;

    if (jsTruthy(options['enabled']) || jsTruthy(options['custom'])) {
      me.$eventPosition = <String, dynamic>{
        'x': e.x,
        'y': e.y,
      };

      final model = me.$model!;
      me.update(true);
      me.pivot();

      // See if our tooltip position changed
      changed = changed ||
          !helpers.strictEquals(model['x'], me.$model!['x']) ||
          !helpers.strictEquals(model['y'], me.$model!['y']);
    }

    return changed;
  }

  /// @namespace Chart.Tooltip.positioners
  static final Map<String, Function> positioners = <String, Function>{
    /// Average mode places the tooltip at the average position of the elements shown
    /// @function Chart.Tooltip.positioners.average
    /// @param elements {ChartElement[]} the elements being displayed in the tooltip
    /// @returns {Point} tooltip position
    'average': (List<Element> elements, [Map? eventPosition]) {
      if (elements.isEmpty) {
        return false;
      }

      double x = 0;
      double y = 0;
      var count = 0;

      for (var i = 0, len = elements.length; i < len; ++i) {
        final el = elements[i];
        if (el.hasValue()) {
          final pos = el.tooltipPosition();
          x += _num(pos['x']);
          y += _num(pos['y']);
          ++count;
        }
      }

      return <String, dynamic>{
        'x': jsRound(x / count),
        'y': jsRound(y / count),
      };
    },

    /// Gets the tooltip position nearest of the item nearest to the event position
    /// @function Chart.Tooltip.positioners.nearest
    /// @param elements {Chart.Element[]} the tooltip elements
    /// @param eventPosition {Point} the position of the event in canvas coordinates
    /// @returns {Point} the tooltip position
    'nearest': (List<Element> elements, [Map? eventPosition]) {
      Object? x = eventPosition!['x'];
      Object? y = eventPosition['y'];

      Element? nearestElement;
      var minDistance = double.infinity;
      for (var i = 0, len = elements.length; i < len; ++i) {
        final el = elements[i];
        if (el.hasValue()) {
          final center = el.getCenterPoint();
          final d = helpers.distanceBetweenPoints(eventPosition, center);

          if (d < minDistance) {
            minDistance = d;
            nearestElement = el;
          }
        }
      }

      if (nearestElement != null) {
        final tp = nearestElement.tooltipPosition();
        x = tp['x'];
        y = tp['y'];
      }

      return <String, dynamic>{
        'x': x,
        'y': y,
      };
    },
  };
}

/// JS `Math.round(v)` argument coercion (`undefined` → NaN, `null` → 0;
/// Dart `null` is treated as `undefined`).
num _roundArg(Object? v) => _num(v);
