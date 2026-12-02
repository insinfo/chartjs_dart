// Port of Chart.js 2.6.0 `src/scales/scale.radialLinear.js`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_scale.dart';
import '../core/core_scale_service.dart' as scaleService;
import '../core/core_ticks.dart';
import '../js_compat.dart';
import 'scale_linearbase.dart';

/// JS `Chart.defaults.global` (captured by the module in JS).
Map get _globalDefaults => Chart.defaults['global'] as Map;

final Map<String, dynamic> _defaultConfig = <String, dynamic>{
  'display': true,

  // Boolean - Whether to animate scaling the chart from the centre
  'animate': true,
  'position': 'chartArea',

  'angleLines': <String, dynamic>{
    'display': true,
    'color': 'rgba(0, 0, 0, 0.1)',
    'lineWidth': 1,
  },

  'gridLines': <String, dynamic>{
    'circular': false,
  },

  // label settings
  'ticks': <String, dynamic>{
    // Boolean - Show a backdrop to the scale label
    'showLabelBackdrop': true,

    // String - The colour of the label backdrop
    'backdropColor': 'rgba(255,255,255,0.75)',

    // Number - The backdrop padding above & below the label in pixels
    'backdropPaddingY': 2,

    // Number - The backdrop padding to the side of the label in pixels
    'backdropPaddingX': 2,

    'callback': Ticks.formatters.linear,
  },

  'pointLabels': <String, dynamic>{
    // Boolean - if true, show point labels
    'display': true,

    // Number - Point label font size in pixels
    'fontSize': 10,

    // Function - Used to convert point labels
    'callback': (Object? label) {
      return label;
    },
  },
};

double _n(Object? value) => unaryPlus(value);

int _getValueCount(RadialLinearScale scale) {
  final opts = scale.options;
  return jsTruthy((opts['angleLines'] as Map)['display']) ||
          jsTruthy((opts['pointLabels'] as Map)['display'])
      ? (scale.chart.data['labels'] as List).length
      : 0;
}

Map<String, dynamic> _getPointLabelFontOptions(RadialLinearScale scale) {
  final pointLabelOptions = scale.options['pointLabels'] as Map;
  final fontSize =
      helpers.getValueOrDefault(pointLabelOptions['fontSize'], _globalDefaults['defaultFontSize']);
  final fontStyle =
      helpers.getValueOrDefault(pointLabelOptions['fontStyle'], _globalDefaults['defaultFontStyle']);
  final fontFamily =
      helpers.getValueOrDefault(pointLabelOptions['fontFamily'], _globalDefaults['defaultFontFamily']);
  final font = helpers.fontString(fontSize, fontStyle, fontFamily);

  return <String, dynamic>{
    'size': fontSize,
    'style': fontStyle,
    'family': fontFamily,
    'font': font,
  };
}

Map<String, dynamic> _measureLabelSize(web.CanvasRenderingContext2D ctx, num fontSize, Object? label) {
  if (helpers.isArray(label)) {
    final list = label as List;
    return <String, dynamic>{
      'w': helpers.longestText(ctx, ctx.font, list),
      'h': (list.length * fontSize) + ((list.length - 1) * 1.5 * fontSize),
    };
  }

  return <String, dynamic>{
    'w': ctx.measureText(textOf(label)).width,
    'h': fontSize,
  };
}

Map<String, dynamic> _determineLimits(num angle, num pos, num size, num min, num max) {
  if (angle == min || angle == max) {
    return <String, dynamic>{
      'start': pos - (size / 2),
      'end': pos + (size / 2),
    };
  } else if (angle < min || angle > max) {
    return <String, dynamic>{
      'start': pos - size - 5,
      'end': pos,
    };
  }

  return <String, dynamic>{
    'start': pos,
    'end': pos + size + 5,
  };
}

/// Helper function to fit a radial linear scale with point labels
void _fitWithPointLabels(RadialLinearScale scale) {
  /*
   * Right, this is really confusing and there is a lot of maths going on here
   * The gist of the problem is here: https://gist.github.com/nnnick/696cc9c55f4b0beb8fe9
   *
   * Reaction: https://dl.dropboxusercontent.com/u/34601363/toomuchscience.gif
   *
   * Solution:
   *
   * We assume the radius of the polygon is half the size of the canvas at first
   * at each index we check if the text overlaps.
   *
   * Where it does, we store that angle and that index.
   *
   * After finding the largest index and angle we calculate how much we need to remove
   * from the shape radius to move the point inwards by that x.
   *
   * We average the left and right distances to get the maximum shape radius that can fit in the box
   * along with labels.
   *
   * Once we have that, we can find the centre point for the chart, by taking the x text protrusion
   * on each side, removing that from the size, halving it and adding the left x protrusion width.
   *
   * This will mean we have a shape fitted to the canvas, as large as it can be with the labels
   * and position it in the most space efficient manner
   *
   * https://dl.dropboxusercontent.com/u/34601363/yeahscience.gif
   */

  final plFont = _getPointLabelFontOptions(scale);

  // Get maximum radius of the polygon. Either half the height (minus the text width) or half the width.
  // Use this to calculate the offset + change. - Make sure L/R protrusion is at least 0 to stop issues with centre points
  final largestPossibleRadius = math.min(scale.height / 2, scale.width / 2);
  final furthestLimits = <String, dynamic>{
    'r': scale.width,
    'l': 0,
    't': scale.height,
    'b': 0,
  };
  final furthestAngles = <String, dynamic>{};
  int i;
  Map<String, dynamic> textSize;
  Map<String, dynamic> pointPosition;

  final ctx = scale.ctx!;
  ctx.font = plFont['font'] as String;
  scale.$pointLabelSizes = <dynamic>[];

  final valueCount = _getValueCount(scale);
  for (i = 0; i < valueCount; i++) {
    pointPosition = scale.getPointPosition(i, largestPossibleRadius);
    textSize = _measureLabelSize(
        ctx, plFont['size'] as num, jsOr(helpers.valueAt(scale.pointLabels, i), ''));
    setAt(scale.$pointLabelSizes, i, textSize);

    // Add quarter circle to make degree 0 mean top of circle
    final angleRadians = scale.getIndexAngle(i);
    final angle = jsMod(helpers.toDegrees(angleRadians), 360);
    final hLimits =
        _determineLimits(angle, pointPosition['x'] as num, textSize['w'] as num, 0, 180);
    final vLimits =
        _determineLimits(angle, pointPosition['y'] as num, textSize['h'] as num, 90, 270);

    if ((hLimits['start'] as num) < (furthestLimits['l'] as num)) {
      furthestLimits['l'] = hLimits['start'];
      furthestAngles['l'] = angleRadians;
    }

    if ((hLimits['end'] as num) > (furthestLimits['r'] as num)) {
      furthestLimits['r'] = hLimits['end'];
      furthestAngles['r'] = angleRadians;
    }

    if ((vLimits['start'] as num) < (furthestLimits['t'] as num)) {
      furthestLimits['t'] = vLimits['start'];
      furthestAngles['t'] = angleRadians;
    }

    if ((vLimits['end'] as num) > (furthestLimits['b'] as num)) {
      furthestLimits['b'] = vLimits['end'];
      furthestAngles['b'] = angleRadians;
    }
  }

  scale.setReductions(largestPossibleRadius, furthestLimits, furthestAngles);
}

/// Helper function to fit a radial linear scale with no point labels
void _fit(RadialLinearScale scale) {
  final largestPossibleRadius = math.min(scale.height / 2, scale.width / 2);
  scale.drawingArea = jsRound(largestPossibleRadius);
  scale.setCenterPoint(0, 0, 0, 0);
}

String _getTextAlignForAngle(num angle) {
  if (angle == 0 || angle == 180) {
    return 'center';
  } else if (angle < 180) {
    return 'left';
  }

  return 'right';
}

void _fillText(web.CanvasRenderingContext2D ctx, Object? text, Map<String, dynamic> position, num fontSize) {
  if (helpers.isArray(text)) {
    final lines = text as List;
    var y = position['y'] as num;
    final spacing = 1.5 * fontSize;

    for (var i = 0; i < lines.length; ++i) {
      ctx.fillText(textOf(lines[i]), position['x'] as num, y);
      y += spacing;
    }
  } else {
    ctx.fillText(textOf(text), position['x'] as num, position['y'] as num);
  }
}

void _adjustPointPositionForLabelHeight(num angle, Map textSize, Map<String, dynamic> position) {
  if (angle == 90 || angle == 270) {
    position['y'] = (position['y'] as num) - (_n(textSize['h']) / 2);
  } else if (angle > 270 || angle < 90) {
    position['y'] = (position['y'] as num) - _n(textSize['h']);
  }
}

void _drawPointLabels(RadialLinearScale scale) {
  final ctx = scale.ctx!;
  const getValueOrDefault = helpers.getValueOrDefault;
  final opts = scale.options;
  final angleLineOpts = opts['angleLines'] as Map;
  final pointLabelOpts = opts['pointLabels'] as Map;

  setLineWidth(ctx, angleLineOpts['lineWidth']);
  setStrokeStyle(ctx, angleLineOpts['color']);

  final outerDistance =
      scale.getDistanceFromCenterForValue(jsTruthy(opts['reverse']) ? scale.min : scale.max);

  // Point Label Font
  final plFont = _getPointLabelFontOptions(scale);

  ctx.textBaseline = 'top';

  for (var i = _getValueCount(scale) - 1; i >= 0; i--) {
    if (jsTruthy(angleLineOpts['display'])) {
      final outerPosition = scale.getPointPosition(i, outerDistance);
      ctx.beginPath();
      ctx.moveTo(scale.xCenter, scale.yCenter);
      ctx.lineTo(outerPosition['x'] as num, outerPosition['y'] as num);
      ctx.stroke();
      ctx.closePath();
    }

    if (jsTruthy(pointLabelOpts['display'])) {
      // Extra 3px out for some label spacing
      final pointLabelPosition = scale.getPointPosition(i, outerDistance + 5);

      // Keep this in loop since we may support array properties here
      final pointLabelFontColor =
          getValueOrDefault(pointLabelOpts['fontColor'], _globalDefaults['defaultFontColor']);
      ctx.font = plFont['font'] as String;
      setFillStyle(ctx, pointLabelFontColor);

      final angleRadians = scale.getIndexAngle(i);
      final angle = helpers.toDegrees(angleRadians);
      ctx.textAlign = _getTextAlignForAngle(angle);
      // PORT NOTE: JS reads `scale._pointLabelSizes[i].h` (a TypeError if the
      // sizes were not measured); a missing size reads as `{}` here.
      _adjustPointPositionForLabelHeight(
          angle,
          (helpers.valueAt(scale.$pointLabelSizes, i) as Map?) ?? const <String, dynamic>{},
          pointLabelPosition);
      _fillText(ctx, jsOr(helpers.valueAt(scale.pointLabels, i), ''), pointLabelPosition,
          plFont['size'] as num);
    }
  }
}

void _drawRadiusLine(RadialLinearScale scale, Map gridLineOpts, num radius, int index) {
  final ctx = scale.ctx!;
  setStrokeStyle(ctx, helpers.getValueAtIndexOrDefault(gridLineOpts['color'], index - 1, null));
  setLineWidth(ctx, helpers.getValueAtIndexOrDefault(gridLineOpts['lineWidth'], index - 1, null));

  if (jsTruthy((scale.options['gridLines'] as Map)['circular'])) {
    // Draw circular arcs between the points
    ctx.beginPath();
    ctx.arc(scale.xCenter, scale.yCenter, radius, 0, math.pi * 2);
    ctx.closePath();
    ctx.stroke();
  } else {
    // Draw straight lines connecting each index
    final valueCount = _getValueCount(scale);

    if (valueCount == 0) {
      return;
    }

    ctx.beginPath();
    var pointPosition = scale.getPointPosition(0, radius);
    ctx.moveTo(pointPosition['x'] as num, pointPosition['y'] as num);

    for (var i = 1; i < valueCount; i++) {
      pointPosition = scale.getPointPosition(i, radius);
      ctx.lineTo(pointPosition['x'] as num, pointPosition['y'] as num);
    }

    ctx.closePath();
    ctx.stroke();
  }
}

Object? _numberOrZero(Object? param) {
  return helpers.isNumber(param) ? param : 0;
}

/// JS `LinearRadialScale` (registered as `'radialLinear'`).
class RadialLinearScale extends LinearScaleBase {
  RadialLinearScale(Map<String, dynamic> configuration) : super(configuration);

  /// Center of the scale.
  num xCenter = 0;
  num yCenter = 0;

  /// Radius of the scale.
  num drawingArea = 0;

  /// The point labels (result of the `pointLabels.callback` option).
  List<dynamic> pointLabels = <dynamic>[];

  /// JS `_pointLabelSizes`: `{w, h}` of each point label.
  List<dynamic> $pointLabelSizes = <dynamic>[];

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'xCenter':
        return xCenter;
      case 'yCenter':
        return yCenter;
      case 'drawingArea':
        return drawingArea;
      case 'pointLabels':
        return pointLabels;
      case '_pointLabelSizes':
        return $pointLabelSizes;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'xCenter':
        xCenter = value as num;
        break;
      case 'yCenter':
        yCenter = value as num;
        break;
      case 'drawingArea':
        drawingArea = value as num;
        break;
      case 'pointLabels':
        pointLabels = value as List<dynamic>;
        break;
      case '_pointLabelSizes':
        $pointLabelSizes = value as List<dynamic>;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void setDimensions() {
    final me = this;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;
    // Set the unconstrained dimension before label rotation
    me.width = _n(me.maxWidth);
    me.height = _n(me.maxHeight);
    me.xCenter = jsRound(me.width / 2);
    me.yCenter = jsRound(me.height / 2);

    final minSize = helpers.min(<dynamic>[me.height, me.width]);
    final tickFontSize =
        helpers.getValueOrDefault(tickOpts['fontSize'], _globalDefaults['defaultFontSize']);
    me.drawingArea = jsTruthy(opts['display'])
        ? (minSize / 2) - (_n(tickFontSize) / 2 + _n(tickOpts['backdropPaddingY']))
        : (minSize / 2);
  }

  @override
  void determineDataLimits() {
    final me = this;
    final chart = me.chart;
    var min = double.infinity;
    var max = double.negativeInfinity;

    final datasets = (chart.data['datasets'] as List?) ?? const <dynamic>[];
    for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
      final dataset = datasets[datasetIndex] as Map;
      if (chart.isDatasetVisible(datasetIndex)) {
        final meta = chart.getDatasetMeta(datasetIndex);

        final values = (dataset['data'] as List?) ?? const <dynamic>[];
        for (var index = 0; index < values.length; index++) {
          final value = unaryPlus(me.getRightValue(values[index]));
          if (value.isNaN || meta.data[index].hidden) {
            continue;
          }

          min = math.min(value, min);
          max = math.max(value, max);
        }
      }
    }

    me.min = (min == double.infinity ? 0 : min);
    me.max = (max == double.negativeInfinity ? 0 : max);

    // Common base implementation to handle ticks.min, ticks.max, ticks.beginAtZero
    me.handleTickRangeOptions();
  }

  @override
  num getTickLimit() {
    final tickOpts = options['ticks'] as Map;
    final tickFontSize =
        helpers.getValueOrDefault(tickOpts['fontSize'], _globalDefaults['defaultFontSize']);
    return math.min(jsTruthy(tickOpts['maxTicksLimit']) ? tickOpts['maxTicksLimit'] as num : 11,
        (drawingArea / (1.5 * _n(tickFontSize))).ceilToDouble());
  }

  @override
  void convertTicksToLabels() {
    final me = this;
    super.convertTicksToLabels();

    // Point labels
    final labels = me.chart.data['labels'] as List;
    final callback = (me.options['pointLabels'] as Map)['callback'];
    if (callback is! Function) {
      // PORT NOTE: `Array.prototype.map(undefined)` throws a TypeError in JS.
      throw ArgumentError('${jsToString(callback)} is not a function');
    }
    final pointLabels = <dynamic>[];
    for (var i = 0; i < labels.length; i++) {
      // PORT NOTE: `this` (the scale) is passed as an extra trailing argument (see jsCall).
      pointLabels.add(jsCall(callback, [labels[i], i, labels], me));
    }
    me.pointLabels = pointLabels;
  }

  @override
  dynamic getLabelForIndex(int index, int datasetIndex) {
    final dataset = (chart.data['datasets'] as List)[datasetIndex] as Map;
    return unaryPlus(getRightValue(helpers.valueAt(dataset['data'] as List?, index)));
  }

  @override
  void fit() {
    if (jsTruthy((options['pointLabels'] as Map)['display'])) {
      _fitWithPointLabels(this);
    } else {
      _fit(this);
    }
  }

  /// Set radius reductions and determine new radius and center point
  /// @private
  void setReductions(num largestPossibleRadius, Map furthestLimits, Map furthestAngles) {
    final me = this;
    // PORT NOTE: a missing angle is JS `undefined` (`Math.sin(undefined)` is NaN).
    Object? radiusReductionLeft = _n(furthestLimits['l']) / math.sin(_n(furthestAngles['l']));
    Object? radiusReductionRight =
        math.max(_n(furthestLimits['r']) - me.width, 0) / math.sin(_n(furthestAngles['r']));
    Object? radiusReductionTop = -_n(furthestLimits['t']) / math.cos(_n(furthestAngles['t']));
    Object? radiusReductionBottom =
        -math.max(_n(furthestLimits['b']) - me.height, 0) / math.cos(_n(furthestAngles['b']));

    radiusReductionLeft = _numberOrZero(radiusReductionLeft);
    radiusReductionRight = _numberOrZero(radiusReductionRight);
    radiusReductionTop = _numberOrZero(radiusReductionTop);
    radiusReductionBottom = _numberOrZero(radiusReductionBottom);

    final reductionLeft = radiusReductionLeft as num;
    final reductionRight = radiusReductionRight as num;
    final reductionTop = radiusReductionTop as num;
    final reductionBottom = radiusReductionBottom as num;

    me.drawingArea = math.min(jsRound(largestPossibleRadius - (reductionLeft + reductionRight) / 2),
        jsRound(largestPossibleRadius - (reductionTop + reductionBottom) / 2));
    me.setCenterPoint(reductionLeft, reductionRight, reductionTop, reductionBottom);
  }

  void setCenterPoint(num leftMovement, num rightMovement, num topMovement, num bottomMovement) {
    final me = this;
    final maxRight = me.width - rightMovement - me.drawingArea,
        maxLeft = leftMovement + me.drawingArea,
        maxTop = topMovement + me.drawingArea,
        maxBottom = me.height - bottomMovement - me.drawingArea;

    me.xCenter = jsRound(((maxLeft + maxRight) / 2) + me.left);
    me.yCenter = jsRound(((maxTop + maxBottom) / 2) + me.top);
  }

  double getIndexAngle(int index) {
    final angleMultiplier = (math.pi * 2) / _getValueCount(this);
    final chartOptions = chart.options;
    final startAngle =
        jsTruthy(chartOptions['startAngle']) ? _n(chartOptions['startAngle']) : 0;

    final startAngleRadians = startAngle * math.pi * 2 / 360;

    // Start from the top instead of right, so remove a quarter of the circle
    return index * angleMultiplier + startAngleRadians;
  }

  /// PORT NOTE: Dart `null` stands for JS `null` here (→ 0, center).
  num getDistanceFromCenterForValue(Object? value) {
    final me = this;

    if (value == null) {
      return 0; // null always in center
    }

    // Take into account half font size + the yPadding of the top value
    final scalingFactor = me.drawingArea / (_n(me.max) - _n(me.min));
    if (jsTruthy(me.options['reverse'])) {
      return (_n(me.max) - _n(value)) * scalingFactor;
    }
    return (_n(value) - _n(me.min)) * scalingFactor;
  }

  /// Returns `{x, y}`.
  Map<String, dynamic> getPointPosition(int index, num distanceFromCenter) {
    final me = this;
    final thisAngle = me.getIndexAngle(index) - (math.pi / 2);
    return <String, dynamic>{
      'x': jsRound(math.cos(thisAngle) * distanceFromCenter) + me.xCenter,
      'y': jsRound(math.sin(thisAngle) * distanceFromCenter) + me.yCenter,
    };
  }

  /// Returns `{x, y}`.
  Map<String, dynamic> getPointPositionForValue(int index, Object? value) {
    return getPointPosition(index, getDistanceFromCenterForValue(value));
  }

  /// Returns `{x, y}`.
  Map<String, dynamic> getBasePosition() {
    final me = this;
    final min = me.min;
    final max = me.max;

    return me.getPointPositionForValue(
        0,
        me.beginAtZero == true
            ? 0
            : jsLessThan(min, 0) && jsLessThan(max, 0)
                ? max
                : jsGreaterThan(min, 0) && jsGreaterThan(max, 0)
                    ? min
                    : 0);
  }

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    final me = this;
    final opts = me.options;
    final gridLineOpts = opts['gridLines'] as Map;
    final tickOpts = opts['ticks'] as Map;
    const getValueOrDefault = helpers.getValueOrDefault;

    if (jsTruthy(opts['display'])) {
      final ctx = me.ctx!;

      // Tick Font
      final tickFontSize = getValueOrDefault(tickOpts['fontSize'], _globalDefaults['defaultFontSize']);
      final tickFontStyle =
          getValueOrDefault(tickOpts['fontStyle'], _globalDefaults['defaultFontStyle']);
      final tickFontFamily =
          getValueOrDefault(tickOpts['fontFamily'], _globalDefaults['defaultFontFamily']);
      final tickLabelFont = helpers.fontString(tickFontSize, tickFontStyle, tickFontFamily);

      final ticks = me.ticks;
      for (var index = 0; index < ticks.length; index++) {
        final Object? label = ticks[index];
        // Don't draw a centre value (if it is minimum)
        if (index > 0 || jsTruthy(opts['reverse'])) {
          final yCenterOffset =
              me.getDistanceFromCenterForValue(helpers.valueAt(me.ticksAsNumbers, index));
          final yHeight = me.yCenter - yCenterOffset;

          // Draw circular lines around the scale
          if (jsTruthy(gridLineOpts['display']) && index != 0) {
            _drawRadiusLine(me, gridLineOpts, yCenterOffset, index);
          }

          if (jsTruthy(tickOpts['display'])) {
            final tickFontColor =
                getValueOrDefault(tickOpts['fontColor'], _globalDefaults['defaultFontColor']);
            ctx.font = tickLabelFont;

            if (jsTruthy(tickOpts['showLabelBackdrop'])) {
              final labelWidth = ctx.measureText(textOf(label)).width;
              setFillStyle(ctx, tickOpts['backdropColor']);
              ctx.fillRect(
                  me.xCenter - labelWidth / 2 - _n(tickOpts['backdropPaddingX']),
                  yHeight - _n(tickFontSize) / 2 - _n(tickOpts['backdropPaddingY']),
                  labelWidth + _n(tickOpts['backdropPaddingX']) * 2,
                  _n(tickFontSize) + _n(tickOpts['backdropPaddingY']) * 2);
            }

            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            setFillStyle(ctx, tickFontColor);
            ctx.fillText(textOf(label), me.xCenter, yHeight);
          }
        }
      }

      if (jsTruthy((opts['angleLines'] as Map)['display']) ||
          jsTruthy((opts['pointLabels'] as Map)['display'])) {
        _drawPointLabels(me);
      }
    }
  }
}

/// Registers the radial linear scale (module side effect of `scale.radialLinear.js`).
void initScaleRadialLinear() {
  scaleService.registerScaleType('radialLinear', RadialLinearScale.new, _defaultConfig);
}
