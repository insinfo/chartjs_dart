// Port of Chart.js 2.6.0 `src/core/core.scale.js`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../moment/moment.dart' show Moment, isMoment;
import 'core_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;
import 'core_layout_service.dart' show LayoutItem;
import 'core_ticks.dart';

/// JS `Chart.defaults.scale` (module side effect of `core.scale.js`).
void initCoreScale() {
  Chart.defaults['scale'] = <String, dynamic>{
    'display': true,
    'position': 'left',

    // grid line settings
    'gridLines': <String, dynamic>{
      'display': true,
      'color': 'rgba(0, 0, 0, 0.1)',
      'lineWidth': 1,
      'drawBorder': true,
      'drawOnChartArea': true,
      'drawTicks': true,
      'tickMarkLength': 10,
      'zeroLineWidth': 1,
      'zeroLineColor': 'rgba(0,0,0,0.25)',
      'zeroLineBorderDash': <dynamic>[],
      'zeroLineBorderDashOffset': 0.0,
      'offsetGridLines': false,
      'borderDash': <dynamic>[],
      'borderDashOffset': 0.0,
    },

    // scale label
    'scaleLabel': <String, dynamic>{
      // actual label
      'labelString': '',

      // display property
      'display': false,
    },

    // label settings
    'ticks': <String, dynamic>{
      'beginAtZero': false,
      'minRotation': 0,
      'maxRotation': 50,
      'mirror': false,
      'padding': 0,
      'reverse': false,
      'display': true,
      'autoSkip': true,
      'autoSkipPadding': 0,
      'labelOffset': 0,
      // We pass through arrays to be rendered as multiline labels, we convert Others to strings here.
      'callback': Ticks.formatters.values,
    },
  };
}

// ---------------------------------------------------------------------------
// PORT NOTE: Dart-only helpers emulating JS coercions used by the scales.

/// JS unary plus (`+value`) for the values a scale can meet: numbers,
/// numeric strings, booleans, `Date` (`DateTime`) and moments (their
/// timestamp). Dart `null` stands for `undefined` here (`+undefined` is
/// `NaN`).
double unaryPlus(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value == null) {
    return double.nan;
  }
  if (value is bool) {
    return value ? 1 : 0;
  }
  if (value is String) {
    return jsNumber(value);
  }
  if (value is DateTime) {
    return value.millisecondsSinceEpoch.toDouble();
  }
  if (value is Moment) {
    return value.valueOf().toDouble();
  }
  if (value is List) {
    // `+[]` is 0, `+[x]` is `+String(x)`, otherwise NaN.
    if (value.isEmpty) {
      return 0;
    }
    if (value.length == 1) {
      return value[0] == null ? 0 : jsNumber(jsToString(value[0]));
    }
    return double.nan;
  }
  return double.nan;
}

/// JS `a < b` with numeric coercion (both operands are not strings).
bool jsLessThan(Object? a, Object? b) {
  if (a is String && b is String) {
    return a.compareTo(b) < 0;
  }
  return unaryPlus(a) < unaryPlus(b);
}

/// JS `a > b` with numeric coercion (both operands are not strings).
bool jsGreaterThan(Object? a, Object? b) {
  if (a is String && b is String) {
    return a.compareTo(b) > 0;
  }
  return unaryPlus(a) > unaryPlus(b);
}

/// JS `obj.key` on a dynamic value: `Map` lookup, `undefined` (`null`)
/// for anything else.
Object? jsProperty(Object? obj, String key) {
  if (obj is Map) {
    return obj[key];
  }
  if (obj is helpers.PropertyBag) {
    return obj.getProperty(key);
  }
  return null;
}

/// In-place `Array.prototype.reverse()`.
List<dynamic> reverseInPlace(List<dynamic> list) {
  for (var i = 0, j = list.length - 1; i < j; i++, j--) {
    final tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }
  return list;
}

/// JS `array[index] = value` on a (possibly sparse) array: grows the list
/// with `null` (JS holes / `undefined`) when needed.
void setAt(List<dynamic> list, int index, Object? value) {
  while (list.length <= index) {
    list.add(null);
  }
  list[index] = value;
}

/// JS `array.slice(begin, end)` (clamped, never throws).
List<dynamic> jsSlice(List list, [int begin = 0, int? end]) {
  final len = list.length;
  var b = begin < 0 ? math.max(len + begin, 0) : math.min(begin, len);
  var e = end == null ? len : (end < 0 ? math.max(len + end, 0) : math.min(end, len));
  if (e < b) {
    e = b;
  }
  return List<dynamic>.of(list.getRange(b, e));
}

/// Converts a Chart.js length list (`borderDash`) to the JS array expected
/// by `ctx.setLineDash`.
JSArray<JSNumber> toLineDash(Object? value) {
  final list = value is List ? value : const <dynamic>[];
  return list.map((e) => unaryPlus(e).toJS).toList().toJS;
}

/// Sets `ctx.fillStyle` unless [value] is `undefined` (ignored by the canvas, like in JS).
void setFillStyle(web.CanvasRenderingContext2D ctx, Object? value) {
  if (value != null) {
    ctx.fillStyle = helpers.toCanvasStyle(value);
  }
}

/// Sets `ctx.strokeStyle` unless [value] is `undefined` (ignored by the canvas, like in JS).
void setStrokeStyle(web.CanvasRenderingContext2D ctx, Object? value) {
  if (value != null) {
    ctx.strokeStyle = helpers.toCanvasStyle(value);
  }
}

/// Sets `ctx.lineWidth` unless [value] is not a number (ignored by the canvas, like in JS).
void setLineWidth(web.CanvasRenderingContext2D ctx, Object? value) {
  final v = unaryPlus(value);
  if (value != null && v.isFinite) {
    ctx.lineWidth = v;
  }
}

/// JS `String(value)` for canvas text (`undefined` → `'undefined'`).
String textOf(Object? value) {
  return value == null ? 'undefined' : jsToString(value);
}

double _num(Object? value) => unaryPlus(value);

// ---------------------------------------------------------------------------

double _computeTextSize(web.CanvasRenderingContext2D context, Object? tick, String font) {
  return helpers.isArray(tick)
      ? helpers.longestText(context, font, tick as List)
      : context.measureText(textOf(tick)).width.toDouble();
}

Map<String, dynamic> _parseFontOptions(Map options) {
  const getValueOrDefault = helpers.getValueOrDefault;
  final globalDefaults = Chart.defaults['global'] as Map;
  final size = getValueOrDefault(options['fontSize'], globalDefaults['defaultFontSize']);
  final style = getValueOrDefault(options['fontStyle'], globalDefaults['defaultFontStyle']);
  final family = getValueOrDefault(options['fontFamily'], globalDefaults['defaultFontFamily']);

  return <String, dynamic>{
    'size': size,
    'style': style,
    'family': family,
    'font': helpers.fontString(size, style, family),
  };
}

Map<String, dynamic> _asOptions(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value == null) {
    return <String, dynamic>{};
  }
  return Map<String, dynamic>.from(value as Map);
}

/// JS `Chart.Scale`.
///
/// Created by the scale service with the configuration
/// `{id, options, ctx, chart}`.
///
/// PORT NOTE: several methods are only defined by the JS subclasses
/// (`determineDataLimits`, `buildTicks`, `getLabelForIndex`,
/// `getPixelForValue`, `getValueForPixel` are `helpers.noop` on
/// `Chart.Scale`); they are declared here with neutral implementations
/// (returning JS `undefined`, i.e. `null` / `NaN` for numbers).
class Scale extends Element implements LayoutItem {
  Scale(Map<String, dynamic> configuration) : super(configuration);

  /// The scale id (`'x-axis-0'`, `'y-axis-0'`, `'scale'`...).
  late String id;

  /// The (merged) scale options.
  late Map<String, dynamic> options;

  web.CanvasRenderingContext2D? ctx;

  late Chart chart;

  // ILayoutItem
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

  num? maxWidth;
  num? maxHeight;

  /// `{left, right, top, bottom}`.
  Map<String, dynamic>? margins;

  /// Cache of [helpers.longestText].
  Map<String, dynamic>? longestTextCache;

  num paddingLeft = 0;
  num paddingTop = 0;
  num paddingRight = 0;
  num paddingBottom = 0;

  /// The tick values, then (after `convertTicksToLabels`) the tick labels.
  List<dynamic> ticks = <dynamic>[];

  /// The numeric tick values (linear scales, set by `convertTicksToLabels`).
  List<dynamic>? ticksAsNumbers;

  /// `{width, height}` computed by [fit].
  Map<String, dynamic>? minSize;

  num labelRotation = 0;
  num? longestLabelWidth;

  /// The scale minimum / maximum.
  ///
  /// PORT NOTE: `dynamic` because the category scale stores labels here;
  /// `null` stands for the JS `null` the scales assign before computing them.
  dynamic min;
  dynamic max;

  /// Value at the start / end of the scale (linear & logarithmic scales).
  num? start;
  num? end;

  /// Index of the zero tick (linear scales); `null` = JS `undefined`.
  int? zeroLineIndex;

  /// JS `me.beginAtZero` (read by `getBaseValue`; never set by Chart.js 2.6.0 itself).
  bool? beginAtZero;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'id':
        return id;
      case 'options':
        return options;
      case 'ctx':
        return ctx;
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
      case 'ticks':
        return ticks;
      case 'ticksAsNumbers':
        return ticksAsNumbers;
      case 'minSize':
        return minSize;
      case 'labelRotation':
        return labelRotation;
      case 'longestLabelWidth':
        return longestLabelWidth;
      case 'min':
        return min;
      case 'max':
        return max;
      case 'start':
        return start;
      case 'end':
        return end;
      case 'zeroLineIndex':
        return zeroLineIndex;
      case 'beginAtZero':
        return beginAtZero;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'id':
        id = value as String;
        break;
      case 'options':
        options = _asOptions(value);
        break;
      case 'ctx':
        ctx = value as web.CanvasRenderingContext2D?;
        break;
      case 'chart':
        chart = value as Chart;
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
        margins = value == null ? null : _asOptions(value);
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
      case 'ticks':
        ticks = value as List<dynamic>;
        break;
      case 'ticksAsNumbers':
        ticksAsNumbers = value as List<dynamic>?;
        break;
      case 'minSize':
        minSize = value == null ? null : _asOptions(value);
        break;
      case 'labelRotation':
        labelRotation = value as num;
        break;
      case 'longestLabelWidth':
        longestLabelWidth = value as num?;
        break;
      case 'min':
        min = value;
        break;
      case 'max':
        max = value;
        break;
      case 'start':
        start = value as num?;
        break;
      case 'end':
        end = value as num?;
        break;
      case 'zeroLineIndex':
        zeroLineIndex = (value as num?)?.toInt();
        break;
      case 'beginAtZero':
        beginAtZero = value as bool?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Get the padding needed for the scale
  /// @method getPadding
  /// @private
  /// @returns {Padding} the necessary padding
  @override
  Map<String, dynamic>? getPadding() {
    final me = this;
    return <String, dynamic>{
      'left': jsTruthy(me.paddingLeft) ? me.paddingLeft : 0,
      'top': jsTruthy(me.paddingTop) ? me.paddingTop : 0,
      'right': jsTruthy(me.paddingRight) ? me.paddingRight : 0,
      'bottom': jsTruthy(me.paddingBottom) ? me.paddingBottom : 0,
    };
  }

  // These methods are ordered by lifecyle. Utilities then follow.
  // Any function defined here is inherited by all scale types.
  // Any function can be extended by the scale type

  void beforeUpdate() {
    helpers.callback(options['beforeUpdate'], [this]);
  }

  @override
  Map<String, dynamic>? update(num maxWidth, num maxHeight, [Map<String, dynamic>? margins]) {
    final me = this;

    // Update Lifecycle - Probably don't want to ever extend or overwrite this function ;)
    me.beforeUpdate();

    // Absorb the master measurements
    me.maxWidth = maxWidth;
    me.maxHeight = maxHeight;
    me.margins = helpers.extend(<String, dynamic>{
      'left': 0,
      'right': 0,
      'top': 0,
      'bottom': 0,
    }, margins);
    me.longestTextCache = me.longestTextCache ?? <String, dynamic>{};

    // Dimensions
    me.beforeSetDimensions();
    me.setDimensions();
    me.afterSetDimensions();

    // Data min/max
    me.beforeDataLimits();
    me.determineDataLimits();
    me.afterDataLimits();

    // Ticks
    me.beforeBuildTicks();
    me.buildTicks();
    me.afterBuildTicks();

    me.beforeTickToLabelConversion();
    me.convertTicksToLabels();
    me.afterTickToLabelConversion();

    // Tick Rotation
    me.beforeCalculateTickRotation();
    me.calculateTickRotation();
    me.afterCalculateTickRotation();
    // Fit
    me.beforeFit();
    me.fit();
    me.afterFit();
    //
    me.afterUpdate();

    return me.minSize;
  }

  void afterUpdate() {
    helpers.callback(options['afterUpdate'], [this]);
  }

  //

  void beforeSetDimensions() {
    helpers.callback(options['beforeSetDimensions'], [this]);
  }

  void setDimensions() {
    final me = this;
    // Set the unconstrained dimension before label rotation
    if (me.isHorizontal()) {
      // Reset position before calculating rotation
      me.width = _num(me.maxWidth);
      me.left = 0;
      me.right = me.width;
    } else {
      me.height = _num(me.maxHeight);

      // Reset position before calculating rotation
      me.top = 0;
      me.bottom = me.height;
    }

    // Reset padding
    me.paddingLeft = 0;
    me.paddingTop = 0;
    me.paddingRight = 0;
    me.paddingBottom = 0;
  }

  void afterSetDimensions() {
    helpers.callback(options['afterSetDimensions'], [this]);
  }

  // Data limits
  void beforeDataLimits() {
    helpers.callback(options['beforeDataLimits'], [this]);
  }

  /// JS `helpers.noop` on `Chart.Scale`.
  void determineDataLimits() {}

  void afterDataLimits() {
    helpers.callback(options['afterDataLimits'], [this]);
  }

  //
  void beforeBuildTicks() {
    helpers.callback(options['beforeBuildTicks'], [this]);
  }

  /// JS `helpers.noop` on `Chart.Scale`.
  void buildTicks() {}

  void afterBuildTicks() {
    helpers.callback(options['afterBuildTicks'], [this]);
  }

  void beforeTickToLabelConversion() {
    helpers.callback(options['beforeTickToLabelConversion'], [this]);
  }

  void convertTicksToLabels() {
    final me = this;
    // Convert ticks to strings
    final tickOpts = me.options['ticks'] as Map;
    final callback = jsOr(tickOpts['userCallback'], tickOpts['callback']);
    if (callback is! Function) {
      // PORT NOTE: `Array.prototype.map(undefined)` throws a TypeError in JS.
      throw ArgumentError('${jsToString(callback)} is not a function');
    }
    final source = me.ticks;
    final labels = <dynamic>[];
    for (var i = 0; i < source.length; i++) {
      labels.add(jsCall(callback, [source[i], i, source]));
    }
    me.ticks = labels;
  }

  void afterTickToLabelConversion() {
    helpers.callback(options['afterTickToLabelConversion'], [this]);
  }

  //

  void beforeCalculateTickRotation() {
    helpers.callback(options['beforeCalculateTickRotation'], [this]);
  }

  void calculateTickRotation() {
    final me = this;
    final context = me.ctx!;
    final tickOpts = me.options['ticks'] as Map;

    // Get the width of each grid by calculating the difference
    // between x offsets between 0 and 1.
    final tickFont = _parseFontOptions(tickOpts);
    context.font = tickFont['font'] as String;

    num labelRotation = jsTruthy(tickOpts['minRotation']) ? tickOpts['minRotation'] as num : 0;

    if (jsTruthy(me.options['display']) && me.isHorizontal()) {
      final originalLabelWidth =
          helpers.longestText(context, tickFont['font'] as String, me.ticks, me.longestTextCache);
      var labelWidth = originalLabelWidth;
      double cosRotation;
      double sinRotation;

      // Allow 3 pixels x2 padding either side for label readability
      final tickWidth = me.getPixelForTick(1) - me.getPixelForTick(0) - 6;

      // Max label rotation can be set or default to 90 - also act as a loop counter
      while (labelWidth > tickWidth && jsLessThan(labelRotation, tickOpts['maxRotation'])) {
        final angleRadians = helpers.toRadians(labelRotation);
        cosRotation = math.cos(angleRadians);
        sinRotation = math.sin(angleRadians);

        if (sinRotation * originalLabelWidth > _num(me.maxHeight)) {
          // go back one step
          labelRotation--;
          break;
        }

        labelRotation++;
        labelWidth = cosRotation * originalLabelWidth;
      }
    }

    me.labelRotation = labelRotation;
  }

  void afterCalculateTickRotation() {
    helpers.callback(options['afterCalculateTickRotation'], [this]);
  }

  //

  void beforeFit() {
    helpers.callback(options['beforeFit'], [this]);
  }

  void fit() {
    final me = this;
    // Reset
    final minSize = me.minSize = <String, dynamic>{
      'width': 0,
      'height': 0,
    };

    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;
    final scaleLabelOpts = opts['scaleLabel'] as Map;
    final gridLineOpts = opts['gridLines'] as Map;
    final display = opts['display'];
    final isHorizontal = me.isHorizontal();

    final tickFont = _parseFontOptions(tickOpts);
    final scaleLabelFontSize = _num(_parseFontOptions(scaleLabelOpts)['size']) * 1.5;
    final tickMarkLength = (opts['gridLines'] as Map)['tickMarkLength'];

    // Width
    if (isHorizontal) {
      // subtract the margins to line up with the chartArea if we are a full width scale
      minSize['width'] = me.isFullWidth()
          ? _num(me.maxWidth) - _num(me.margins!['left']) - _num(me.margins!['right'])
          : me.maxWidth;
    } else {
      minSize['width'] = jsTruthy(display) && jsTruthy(gridLineOpts['drawTicks']) ? tickMarkLength : 0;
    }

    // height
    if (isHorizontal) {
      minSize['height'] = jsTruthy(display) && jsTruthy(gridLineOpts['drawTicks']) ? tickMarkLength : 0;
    } else {
      minSize['height'] = me.maxHeight; // fill all the height
    }

    // Are we showing a title for the scale?
    if (jsTruthy(scaleLabelOpts['display']) && jsTruthy(display)) {
      if (isHorizontal) {
        minSize['height'] = _num(minSize['height']) + scaleLabelFontSize;
      } else {
        minSize['width'] = _num(minSize['width']) + scaleLabelFontSize;
      }
    }

    // Don't bother fitting the ticks if we are not showing them
    if (jsTruthy(tickOpts['display']) && jsTruthy(display)) {
      final ctx = me.ctx!;
      final tickFontSize = _num(tickFont['size']);
      var largestTextWidth =
          helpers.longestText(ctx, tickFont['font'] as String, me.ticks, me.longestTextCache);
      final tallestLabelHeightInLines = helpers.numberOfLabelLines(me.ticks);
      final lineSpace = tickFontSize * 0.5;

      if (isHorizontal) {
        // A horizontal axis is more constrained by the height.
        me.longestLabelWidth = largestTextWidth;

        final angleRadians = helpers.toRadians(me.labelRotation);
        final cosRotation = math.cos(angleRadians);
        final sinRotation = math.sin(angleRadians);

        // TODO - improve this calculation
        final labelHeight = (sinRotation * largestTextWidth) +
            (tickFontSize * tallestLabelHeightInLines) +
            (lineSpace * tallestLabelHeightInLines);

        minSize['height'] = math.min(_num(me.maxHeight), _num(minSize['height']) + labelHeight);
        ctx.font = tickFont['font'] as String;

        final firstTick = helpers.valueAt(me.ticks, 0);
        final firstLabelWidth = _computeTextSize(ctx, firstTick, tickFont['font'] as String);

        final lastTick = helpers.valueAt(me.ticks, me.ticks.length - 1);
        final lastLabelWidth = _computeTextSize(ctx, lastTick, tickFont['font'] as String);

        // Ensure that our ticks are always inside the canvas. When rotated, ticks are right aligned which means that the right padding is dominated
        // by the font height
        if (me.labelRotation != 0) {
          me.paddingLeft = opts['position'] == 'bottom'
              ? (cosRotation * firstLabelWidth) + 3
              : (cosRotation * lineSpace) + 3; // add 3 px to move away from canvas edges
          me.paddingRight = opts['position'] == 'bottom'
              ? (cosRotation * lineSpace) + 3
              : (cosRotation * lastLabelWidth) + 3;
        } else {
          me.paddingLeft = firstLabelWidth / 2 + 3; // add 3 px to move away from canvas edges
          me.paddingRight = lastLabelWidth / 2 + 3;
        }
      } else {
        // A vertical axis is more constrained by the width. Labels are the dominant factor here, so get that length first
        // Account for padding

        if (jsTruthy(tickOpts['mirror'])) {
          largestTextWidth = 0;
        } else {
          largestTextWidth += _num((me.options['ticks'] as Map)['padding']);
        }
        minSize['width'] = math.min(_num(me.maxWidth), _num(minSize['width']) + largestTextWidth);
        me.paddingTop = tickFontSize / 2;
        me.paddingBottom = tickFontSize / 2;
      }
    }

    me.handleMargins();

    me.width = _num(minSize['width']);
    me.height = _num(minSize['height']);
  }

  /// Handle margins and padding interactions
  /// @private
  void handleMargins() {
    final me = this;
    final margins = me.margins;
    if (margins != null) {
      me.paddingLeft = math.max(me.paddingLeft - _num(margins['left']), 0);
      me.paddingTop = math.max(me.paddingTop - _num(margins['top']), 0);
      me.paddingRight = math.max(me.paddingRight - _num(margins['right']), 0);
      me.paddingBottom = math.max(me.paddingBottom - _num(margins['bottom']), 0);
    }
  }

  void afterFit() {
    helpers.callback(options['afterFit'], [this]);
  }

  // Shared Methods
  @override
  bool isHorizontal() {
    return options['position'] == 'top' || options['position'] == 'bottom';
  }

  /// PORT NOTE: JS returns `options.fullWidth` as is; here its truthiness.
  bool isFullWidth() {
    return jsTruthy(options['fullWidth']);
  }

  // Get the correct value. NaN bad inputs, If the value type is object get the x or y based on whether we are horizontal or not
  dynamic getRightValue(Object? rawValue) {
    // Null and undefined values first
    if (rawValue == null) {
      return double.nan;
    }
    // isNaN(object) returns true, so make sure NaN is checking for a number; Discard Infinite values
    if (rawValue is num && !rawValue.isFinite) {
      return double.nan;
    }
    // If it is in fact an object, dive in one more level
    if (jsTypeOf(rawValue) == 'object') {
      // PORT NOTE: `rawValue instanceof Date || rawValue.isValid` (a moment).
      if (rawValue is DateTime || isMoment(rawValue)) {
        return rawValue;
      }
      return getRightValue(isHorizontal() ? jsProperty(rawValue, 'x') : jsProperty(rawValue, 'y'));
    }

    // Value is good, return it
    return rawValue;
  }

  /// Used to get the value to display in the tooltip for the data at the given index
  /// function getLabelForIndex(index, datasetIndex)
  ///
  /// JS `helpers.noop` on `Chart.Scale`.
  dynamic getLabelForIndex(int index, int datasetIndex) => null;

  /// Used to get data value locations.  Value can either be an index or a numerical value
  ///
  /// JS `helpers.noop` on `Chart.Scale`.
  /// PORT NOTE: returns `NaN` where JS returns `undefined`. [includeOffset]
  /// is the 4th argument used by the category scale (and passed by the
  /// bar / line / bubble controllers).
  num getPixelForValue(Object? value, [int? index, int? datasetIndex, bool? includeOffset]) {
    return double.nan;
  }

  /// Used to get the data value from a given pixel. This is the inverse of getPixelForValue
  ///
  /// JS `helpers.noop` on `Chart.Scale`.
  dynamic getValueForPixel(num pixel) => null;

  // Used for tick location, should
  num getPixelForTick(int index, [bool? includeOffset]) {
    final me = this;
    final gridLines = me.options['gridLines'] as Map;
    if (me.isHorizontal()) {
      final innerWidth = me.width - (me.paddingLeft + me.paddingRight);
      final tickWidth = innerWidth /
          math.max((me.ticks.length - ((jsTruthy(gridLines['offsetGridLines'])) ? 0 : 1)), 1);
      var pixel = (tickWidth * index) + me.paddingLeft;

      if (includeOffset == true) {
        pixel += tickWidth / 2;
      }

      var finalVal = me.left + jsRound(pixel);
      finalVal += me.isFullWidth() ? _num(me.margins!['left']) : 0;
      return finalVal;
    }
    final innerHeight = me.height - (me.paddingTop + me.paddingBottom);
    return me.top + (index * (innerHeight / (me.ticks.length - 1)));
  }

  // Utility for getting the pixel location of a percentage of scale
  num getPixelForDecimal(num decimal /* , includeOffset*/) {
    final me = this;
    if (me.isHorizontal()) {
      final innerWidth = me.width - (me.paddingLeft + me.paddingRight);
      final valueOffset = (innerWidth * decimal) + me.paddingLeft;

      var finalVal = me.left + jsRound(valueOffset);
      finalVal += me.isFullWidth() ? _num(me.margins!['left']) : 0;
      return finalVal;
    }
    return me.top + (decimal * me.height);
  }

  num getBasePixel() {
    return getPixelForValue(getBaseValue());
  }

  dynamic getBaseValue() {
    final me = this;
    final min = me.min;
    final max = me.max;

    return me.beginAtZero == true
        ? 0
        : jsLessThan(min, 0) && jsLessThan(max, 0)
            ? max
            : jsGreaterThan(min, 0) && jsGreaterThan(max, 0)
                ? min
                : 0;
  }

  // Actually draw the scale on the canvas
  // @param {rectangle} chartArea : the area of the chart to draw full grid lines on
  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final me = this;
    final options = me.options;
    if (!jsTruthy(options['display'])) {
      return;
    }

    final context = me.ctx!;
    final globalDefaults = Chart.defaults['global'] as Map;
    final optionTicks = options['ticks'] as Map;
    final gridLines = options['gridLines'] as Map;
    final scaleLabel = options['scaleLabel'] as Map;

    final isRotated = me.labelRotation != 0;
    // PORT NOTE: JS `skipRatio` is `undefined`, `false` or a number; `false`
    // and `undefined` behave as `0` in the arithmetic below (`index % 0` is NaN).
    num skipRatio = 0;
    final useAutoskipper = optionTicks['autoSkip'];
    final isHorizontal = me.isHorizontal();

    // figure out the maximum number of gridlines to show
    Object? maxTicks;
    if (jsTruthy(optionTicks['maxTicksLimit'])) {
      maxTicks = optionTicks['maxTicksLimit'];
    }

    final tickFontColor =
        helpers.getValueOrDefault(optionTicks['fontColor'], globalDefaults['defaultFontColor']);
    final tickFont = _parseFontOptions(optionTicks);

    final tl = jsTruthy(gridLines['drawTicks']) ? _num(gridLines['tickMarkLength']) : 0.0;

    final scaleLabelFontColor =
        helpers.getValueOrDefault(scaleLabel['fontColor'], globalDefaults['defaultFontColor']);
    final scaleLabelFont = _parseFontOptions(scaleLabel);

    final labelRotationRadians = helpers.toRadians(me.labelRotation);
    final cosRotation = math.cos(labelRotationRadians);
    final longestRotatedLabel = _num(me.longestLabelWidth) * cosRotation;

    // Make sure we draw text in the correct color and font
    setFillStyle(context, tickFontColor);

    final itemsToDraw = <Map<String, dynamic>>[];

    if (isHorizontal) {
      skipRatio = 0; // false

      final autoSkipPadding = _num(optionTicks['autoSkipPadding']);
      if ((longestRotatedLabel + autoSkipPadding) * me.ticks.length >
          (me.width - (me.paddingLeft + me.paddingRight))) {
        skipRatio = 1 +
            (((longestRotatedLabel + autoSkipPadding) * me.ticks.length) /
                    (me.width - (me.paddingLeft + me.paddingRight)))
                .floorToDouble();
      }

      // if they defined a max number of optionTicks,
      // increase skipRatio until that number is met
      if (jsTruthy(maxTicks) && me.ticks.length > _num(maxTicks)) {
        while (!jsTruthy(skipRatio) ||
            me.ticks.length / (jsTruthy(skipRatio) ? skipRatio : 1) > _num(maxTicks)) {
          if (!jsTruthy(skipRatio)) {
            skipRatio = 1;
          }
          skipRatio += 1;
        }
      }

      if (!jsTruthy(useAutoskipper)) {
        skipRatio = 0; // false
      }
    }

    final xTickStart = options['position'] == 'right' ? me.left : me.right - tl;
    final xTickEnd = options['position'] == 'right' ? me.left + tl : me.right;
    final yTickStart = options['position'] == 'bottom' ? me.top : me.bottom - tl;
    final yTickEnd = options['position'] == 'bottom' ? me.top + tl : me.bottom;

    final ticks = me.ticks;
    for (var index = 0; index < ticks.length; index++) {
      final Object? label = ticks[index];
      // If the callback returned a null or undefined value, do not draw this line
      if (label == null) {
        continue;
      }

      final isLastTick = me.ticks.length == index + 1;

      // Since we always show the last tick,we need may need to hide the last shown one before
      final shouldSkip = (skipRatio > 1 && jsMod(index, skipRatio) > 0) ||
          (jsMod(index, skipRatio) == 0 && index + skipRatio >= me.ticks.length);
      // PORT NOTE: the JS also re-checks `label === undefined || label === null`
      // here (always false at this point).
      if (shouldSkip && !isLastTick) {
        continue;
      }

      Object? lineWidth, lineColor, borderDash, borderDashOffset;
      if (index == (me.zeroLineIndex ?? 0)) {
        // Draw the first index specially
        lineWidth = gridLines['zeroLineWidth'];
        lineColor = gridLines['zeroLineColor'];
        borderDash = gridLines['zeroLineBorderDash'];
        borderDashOffset = gridLines['zeroLineBorderDashOffset'];
      } else {
        lineWidth = helpers.getValueAtIndexOrDefault(gridLines['lineWidth'], index, null);
        lineColor = helpers.getValueAtIndexOrDefault(gridLines['color'], index, null);
        borderDash = helpers.getValueOrDefault(gridLines['borderDash'], globalDefaults['borderDash']);
        borderDashOffset =
            helpers.getValueOrDefault(gridLines['borderDashOffset'], globalDefaults['borderDashOffset']);
      }

      // Common properties
      num tx1, ty1, tx2, ty2, x1, y1, x2, y2, labelX, labelY;
      var textAlign = 'middle';
      var textBaseline = 'middle';

      if (isHorizontal) {
        if (options['position'] == 'bottom') {
          // bottom
          textBaseline = !isRotated ? 'top' : 'middle';
          textAlign = !isRotated ? 'center' : 'right';
          labelY = me.top + tl;
        } else {
          // top
          textBaseline = !isRotated ? 'bottom' : 'middle';
          textAlign = !isRotated ? 'center' : 'left';
          labelY = me.bottom - tl;
        }

        final xLineValue = me.getPixelForTick(index) + helpers.aliasPixel(_num(lineWidth)); // xvalues for grid lines
        labelX = me.getPixelForTick(index, jsTruthy(gridLines['offsetGridLines'])) +
            _num(optionTicks['labelOffset']); // x values for optionTicks (need to consider offsetLabel option)

        tx1 = tx2 = x1 = x2 = xLineValue;
        ty1 = yTickStart;
        ty2 = yTickEnd;
        y1 = _num(chartArea!['top']);
        y2 = _num(chartArea['bottom']);
      } else {
        final isLeft = options['position'] == 'left';
        final tickPadding = _num(optionTicks['padding']);
        num labelXOffset;

        if (jsTruthy(optionTicks['mirror'])) {
          textAlign = isLeft ? 'left' : 'right';
          labelXOffset = tickPadding;
        } else {
          textAlign = isLeft ? 'right' : 'left';
          labelXOffset = tl + tickPadding;
        }

        labelX = isLeft ? me.right - labelXOffset : me.left + labelXOffset;

        var yLineValue = me.getPixelForTick(index); // xvalues for grid lines
        yLineValue += helpers.aliasPixel(_num(lineWidth));
        labelY = me.getPixelForTick(index, jsTruthy(gridLines['offsetGridLines']));

        tx1 = xTickStart;
        tx2 = xTickEnd;
        x1 = _num(chartArea!['left']);
        x2 = _num(chartArea['right']);
        ty1 = ty2 = y1 = y2 = yLineValue;
      }

      itemsToDraw.add(<String, dynamic>{
        'tx1': tx1,
        'ty1': ty1,
        'tx2': tx2,
        'ty2': ty2,
        'x1': x1,
        'y1': y1,
        'x2': x2,
        'y2': y2,
        'labelX': labelX,
        'labelY': labelY,
        'glWidth': lineWidth,
        'glColor': lineColor,
        'glBorderDash': borderDash,
        'glBorderDashOffset': borderDashOffset,
        'rotation': -1 * labelRotationRadians,
        'label': label,
        'textBaseline': textBaseline,
        'textAlign': textAlign,
      });
    }

    // Draw all of the tick labels, tick marks, and grid lines at the correct places
    for (final itemToDraw in itemsToDraw) {
      if (jsTruthy(gridLines['display'])) {
        context.save();
        setLineWidth(context, itemToDraw['glWidth']);
        setStrokeStyle(context, itemToDraw['glColor']);
        // PORT NOTE: `context.setLineDash` always exists here.
        if (itemToDraw['glBorderDash'] != null) {
          context.setLineDash(toLineDash(itemToDraw['glBorderDash']));
        }
        if (itemToDraw['glBorderDashOffset'] != null) {
          context.lineDashOffset = _num(itemToDraw['glBorderDashOffset']);
        }

        context.beginPath();

        if (jsTruthy(gridLines['drawTicks'])) {
          context.moveTo(itemToDraw['tx1'] as num, itemToDraw['ty1'] as num);
          context.lineTo(itemToDraw['tx2'] as num, itemToDraw['ty2'] as num);
        }

        if (jsTruthy(gridLines['drawOnChartArea'])) {
          context.moveTo(itemToDraw['x1'] as num, itemToDraw['y1'] as num);
          context.lineTo(itemToDraw['x2'] as num, itemToDraw['y2'] as num);
        }

        context.stroke();
        context.restore();
      }

      if (jsTruthy(optionTicks['display'])) {
        context.save();
        context.translate(itemToDraw['labelX'] as num, itemToDraw['labelY'] as num);
        context.rotate(itemToDraw['rotation'] as num);
        context.font = tickFont['font'] as String;
        context.textBaseline = itemToDraw['textBaseline'] as String;
        context.textAlign = itemToDraw['textAlign'] as String;

        final Object? label = itemToDraw['label'];
        if (helpers.isArray(label)) {
          final lines = label as List;
          num y = 0;
          for (var i = 0; i < lines.length; ++i) {
            // We just make sure the multiline element is a string here..
            context.fillText(textOf(lines[i]), 0, y);
            // apply same lineSpacing as calculated @ L#320
            y += (_num(tickFont['size']) * 1.5);
          }
        } else {
          context.fillText(textOf(label), 0, 0);
        }
        context.restore();
      }
    }

    if (jsTruthy(scaleLabel['display'])) {
      // Draw the scale label
      num scaleLabelX;
      num scaleLabelY;
      num rotation = 0;
      final scaleLabelFontSize = _num(scaleLabelFont['size']);

      if (isHorizontal) {
        scaleLabelX = me.left + ((me.right - me.left) / 2); // midpoint of the width
        scaleLabelY = options['position'] == 'bottom'
            ? me.bottom - (scaleLabelFontSize / 2)
            : me.top + (scaleLabelFontSize / 2);
      } else {
        final isLeft = options['position'] == 'left';
        scaleLabelX = isLeft ? me.left + (scaleLabelFontSize / 2) : me.right - (scaleLabelFontSize / 2);
        scaleLabelY = me.top + ((me.bottom - me.top) / 2);
        rotation = isLeft ? -0.5 * math.pi : 0.5 * math.pi;
      }

      context.save();
      context.translate(scaleLabelX, scaleLabelY);
      context.rotate(rotation);
      context.textAlign = 'center';
      context.textBaseline = 'middle';
      setFillStyle(context, scaleLabelFontColor); // render in correct colour
      context.font = scaleLabelFont['font'] as String;
      context.fillText(textOf(scaleLabel['labelString']), 0, 0);
      context.restore();
    }

    if (jsTruthy(gridLines['drawBorder'])) {
      // Draw the line at the edge of the axis
      setLineWidth(context, helpers.getValueAtIndexOrDefault(gridLines['lineWidth'], 0, null));
      setStrokeStyle(context, helpers.getValueAtIndexOrDefault(gridLines['color'], 0, null));
      num x1 = me.left, x2 = me.right, y1 = me.top, y2 = me.bottom;

      final aliasPixel = helpers.aliasPixel(context.lineWidth);
      if (isHorizontal) {
        y1 = y2 = options['position'] == 'top' ? me.bottom : me.top;
        y1 += aliasPixel;
        y2 += aliasPixel;
      } else {
        x1 = x2 = options['position'] == 'left' ? me.right : me.left;
        x1 += aliasPixel;
        x2 += aliasPixel;
      }

      context.beginPath();
      context.moveTo(x1, y1);
      context.lineTo(x2, y2);
      context.stroke();
    }
  }
}
