// Port of Chart.js 2.6.0 `src/scales/scale.linearbase.js`.

import 'dart:math' as math;

import '../core/core_helpers.dart' as helpers;
import '../js_compat.dart';
import '../core/core_scale.dart';
import '../core/core_ticks.dart';

/// JS `Chart.LinearScaleBase`.
class LinearScaleBase extends Scale {
  LinearScaleBase(Map<String, dynamic> configuration) : super(configuration);

  void handleTickRangeOptions() {
    final me = this;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;

    // If we are forcing it to begin at 0, but 0 will already be rendered on the chart,
    // do nothing since that would make the chart weird. If the user really wants a weird chart
    // axis, they can manually override it
    if (jsTruthy(tickOpts['beginAtZero'])) {
      // PORT NOTE: `Math.sign(null)` is 0 (the scale min/max are JS `null` when there is no data).
      final minSign = helpers.sign(_nullAsZero(me.min));
      final maxSign = helpers.sign(_nullAsZero(me.max));

      if (minSign < 0 && maxSign < 0) {
        // move the top up to 0
        me.max = 0;
      } else if (minSign > 0 && maxSign > 0) {
        // move the bottom down to 0
        me.min = 0;
      }
    }

    if (tickOpts['min'] != null) {
      me.min = tickOpts['min'];
    } else if (tickOpts['suggestedMin'] != null) {
      if (me.min == null) {
        me.min = tickOpts['suggestedMin'];
      } else {
        me.min = math.min(unaryPlus(me.min), unaryPlus(tickOpts['suggestedMin']));
      }
    }

    if (tickOpts['max'] != null) {
      me.max = tickOpts['max'];
    } else if (tickOpts['suggestedMax'] != null) {
      if (me.max == null) {
        me.max = tickOpts['suggestedMax'];
      } else {
        me.max = math.max(unaryPlus(me.max), unaryPlus(tickOpts['suggestedMax']));
      }
    }

    if (helpers.strictEquals(me.min, me.max)) {
      // PORT NOTE: `null++` is 1 and `null--` is -1 in JS.
      me.max = _nullAsZero(me.max) + 1;

      if (!jsTruthy(tickOpts['beginAtZero'])) {
        me.min = _nullAsZero(me.min) - 1;
      }
    }
  }

  /// JS `helpers.noop` (overridden by the subclasses).
  /// PORT NOTE: returns `NaN` (JS `undefined`, which `Math.max(2, undefined)` turns into NaN).
  num getTickLimit() => double.nan;

  /// JS `helpers.noop` (overridden by the subclasses).
  void handleDirectionalChanges() {}

  @override
  void buildTicks() {
    final me = this;
    final opts = me.options;
    final tickOpts = opts['ticks'] as Map;

    // Figure out what the max number of ticks we can support it is based on the size of
    // the axis area. For now, we say that the minimum tick spacing in pixels must be 50
    // We also limit the maximum number of ticks to 11 which gives a nice 10 squares on
    // the graph. Make sure we always have at least 2 ticks
    num maxTicks = me.getTickLimit();
    maxTicks = math.max(2, maxTicks);

    final numericGeneratorOptions = <String, dynamic>{
      'maxTicks': maxTicks,
      'min': tickOpts['min'],
      'max': tickOpts['max'],
      'stepSize': helpers.getValueOrDefault(tickOpts['fixedStepSize'], tickOpts['stepSize']),
    };
    final ticks = me.ticks =
        Ticks.generators['linear']!(numericGeneratorOptions, me) as List<dynamic>;

    me.handleDirectionalChanges();

    // At this point, we need to update our max and min given the tick values since we have expanded the
    // range of the scale
    me.max = helpers.max(ticks);
    me.min = helpers.min(ticks);

    if (jsTruthy(tickOpts['reverse'])) {
      reverseInPlace(ticks);

      me.start = me.max as num;
      me.end = me.min as num;
    } else {
      me.start = me.min as num;
      me.end = me.max as num;
    }
  }

  @override
  void convertTicksToLabels() {
    final me = this;
    me.ticksAsNumbers = List<dynamic>.of(me.ticks);
    me.zeroLineIndex = helpers.indexOf(me.ticks, 0);

    super.convertTicksToLabels();
  }
}


/// JS arithmetic on a value that may be JS `null` (`null` → 0).
double _nullAsZero(Object? value) => value == null ? 0 : unaryPlus(value);
