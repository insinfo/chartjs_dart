// Port of Chart.js 2.6.0 `src/core/core.animation.js`.

/* global window: false */

import 'dart:math' as math;

import '../js_compat.dart';
import 'core_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;

/// JS module init: `Chart.defaults.global.animation`.
void initCoreAnimation() {
  (Chart.defaults['global'] as Map)['animation'] = <String, dynamic>{
    'duration': 1000,
    'easing': 'easeOutQuart',
    'onProgress': helpers.noop,
    'onComplete': helpers.noop,
  };
}

/// JS `Chart.Animation`.
class Animation extends Element {
  Animation([Map<String, dynamic>? configuration]) : super(configuration);

  /// the animation associated chart instance
  Chart? chart;

  /// the current animation step
  num currentStep = 0;

  /// default number of steps
  num numSteps = 60;

  /// the easing to use for this animation
  String easing = '';

  /// render function used by the animation service: `(chart, animation)`.
  Object? render;

  /// user specified callback to fire on each step of the animation
  Object? onAnimationProgress;

  /// user specified callback to fire when the animation finishes
  Object? onAnimationComplete;

  /// Provided for backward compatibility, use Chart.Animation instead
  /// @prop Chart.Animation#animationObject
  /// @deprecated since version 2.6.0
  /// @todo remove at version 3
  Animation get animationObject => this;

  /// Provided for backward compatibility, use Chart.Animation#chart instead
  /// @prop Chart.Animation#chartInstance
  /// @deprecated since version 2.6.0
  /// @todo remove at version 3
  Chart? get chartInstance => chart;
  set chartInstance(Chart? value) => chart = value;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'chart':
      case 'chartInstance':
        return chart;
      case 'currentStep':
        return currentStep;
      case 'numSteps':
        return numSteps;
      case 'easing':
        return easing;
      case 'render':
        return render;
      case 'onAnimationProgress':
        return onAnimationProgress;
      case 'onAnimationComplete':
        return onAnimationComplete;
      case 'animationObject':
        return this;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'chart':
      case 'chartInstance':
        chart = value as Chart?;
        break;
      case 'currentStep':
        currentStep = (value as num?) ?? 0;
        break;
      case 'numSteps':
        numSteps = (value as num?) ?? 60;
        break;
      case 'easing':
        easing = (value as String?) ?? '';
        break;
      case 'render':
        render = value;
        break;
      case 'onAnimationProgress':
        onAnimationProgress = value;
        break;
      case 'onAnimationComplete':
        onAnimationComplete = value;
        break;
      default:
        super.setProperty(key, value);
    }
  }
}

/// JS `Chart.animationService`.
class AnimationService {
  int frameDuration = 17;
  final List<Animation> animations = <Animation>[];
  double dropFrames = 0;
  int? request;

  /// @param {Chart} chart - The chart to animate.
  /// @param {Chart.Animation} animation - The animation that we will animate.
  /// @param {Number} duration - The animation duration in ms.
  /// @param {Boolean} lazy - if true, the chart is not marked as animating to enable more responsive interactions
  void addAnimation(Chart chart, Animation animation, [num? duration, bool? lazy]) {
    final animations = this.animations;
    int i, ilen;

    animation.chart = chart;

    if (lazy != true) {
      chart.animating = true;
    }

    ilen = animations.length;
    for (i = 0; i < ilen; ++i) {
      if (identical(animations[i].chart, chart)) {
        animations[i] = animation;
        return;
      }
    }

    animations.add(animation);

    // If there are no animations queued, manually kickstart a digest, for lack of a better word
    if (animations.length == 1) {
      requestAnimationFrame();
    }
  }

  void cancelAnimation(Chart chart) {
    final index = helpers.findIndex(animations, (Animation animation) {
      return identical(animation.chart, chart);
    });

    if (index != -1) {
      animations.removeAt(index);
      chart.animating = false;
    }
  }

  void requestAnimationFrame() {
    final me = this;
    if (me.request == null) {
      // Skip animation frame requests until the active one is executed.
      // This can happen when processing mouse events, e.g. 'mousemove'
      // and 'mouseout' events will trigger multiple renders.
      me.request = helpers.requestAnimFrame(() {
        me.request = null;
        me.startDigest();
      });
    }
  }

  /// @private
  void startDigest() {
    final me = this;
    final startTime = DateTime.now().millisecondsSinceEpoch;
    var framesToDrop = 0;

    if (me.dropFrames > 1) {
      framesToDrop = me.dropFrames.floor();
      me.dropFrames = jsMod(me.dropFrames, 1);
    }

    me.advance(1 + framesToDrop);

    final endTime = DateTime.now().millisecondsSinceEpoch;

    me.dropFrames += (endTime - startTime) / me.frameDuration;

    // Do we have more stuff to animate?
    if (me.animations.isNotEmpty) {
      me.requestAnimationFrame();
    }
  }

  /// @private
  void advance(int count) {
    final animations = this.animations;
    Animation animation;
    Chart chart;
    var i = 0;

    while (i < animations.length) {
      animation = animations[i];
      chart = animation.chart!;

      animation.currentStep = animation.currentStep + count;
      animation.currentStep = math.min(animation.currentStep, animation.numSteps);

      helpers.callback(animation.render, [chart, animation], chart);
      helpers.callback(animation.onAnimationProgress, [animation], chart);

      if (animation.currentStep >= animation.numSteps) {
        helpers.callback(animation.onAnimationComplete, [animation], chart);
        chart.animating = false;
        animations.removeAt(i);
      } else {
        ++i;
      }
    }
  }
}

/// JS `Chart.animationService` singleton.
final AnimationService animationService = AnimationService();
