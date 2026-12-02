// Port of Chart.js 2.6.0 `src/chart.js`.
//
// In JS this entry module `require`s every module in a specific order, each
// one registering defaults / scales / controllers / plugins on the global
// `Chart` object. In Dart those side effects live in `init*()` functions
// called here, in the same order, the first time the library is used
// (`Chart.defaults` or `new Chart(...)`).

import 'controllers/controller_bar.dart';
import 'controllers/controller_bubble.dart';
import 'controllers/controller_doughnut.dart';
import 'controllers/controller_line.dart';
import 'controllers/controller_polar_area.dart';
import 'controllers/controller_radar.dart';
import 'charts/chart_scatter.dart';
import 'core/core_animation.dart';
import 'svg/canvas_style_recorder.dart';
import 'core/core_plugin.dart';
import 'core/core_scale.dart';
import 'core/core_tooltip.dart';
import 'elements/element_arc.dart';
import 'elements/element_line.dart';
import 'elements/element_point.dart';
import 'elements/element_rectangle.dart';
import 'plugins/plugin_filler.dart';
import 'plugins/plugin_legend.dart';
import 'plugins/plugin_moving_average.dart';
import 'plugins/plugin_title.dart';
import 'scales/scale_category.dart';
import 'scales/scale_linear.dart';
import 'scales/scale_logarithmic.dart';
import 'scales/scale_radial_linear.dart';
import 'scales/scale_time.dart';

bool _initialized = false;

/// Runs, once, the module initializations of `src/chart.js`.
void ensureChartInitialized() {
  if (_initialized) {
    return;
  }
  _initialized = true;

  // require('./core/core.js')() -> Chart.defaults (core.dart, created with the Chart class)
  // require('./core/core.helpers')(Chart);        -> no side effects
  // require('./platforms/platform.js')(Chart);    -> Chart.platform (platform.dart)
  // require('./core/core.canvasHelpers')(Chart);  -> no side effects
  // require('./core/core.element')(Chart);        -> no side effects
  // Not part of Chart.js: lets the SVG export write gradients and patterns
  // as vector paint servers (see svg/canvas_style_recorder.dart).
  installCanvasStyleRecorder();

  initCorePlugin();
  initCoreAnimation();
  // require('./core/core.controller')(Chart);     -> Chart statics
  // require('./core/core.datasetController')(Chart);
  // require('./core/core.layoutService')(Chart);
  // require('./core/core.scaleService')(Chart);
  // require('./core/core.ticks.js')(Chart);
  initCoreScale();
  // require('./core/core.interaction')(Chart);
  initCoreTooltip();

  initElementArc();
  initElementLine();
  initElementPoint();
  initElementRectangle();

  // require('./scales/scale.linearbase.js')(Chart); -> no side effects
  initScaleCategory();
  initScaleLinear();
  initScaleLogarithmic();
  initScaleRadialLinear();
  initScaleTime();

  // Controllers must be loaded after elements
  // See Chart.core.datasetController.dataElementType
  initControllerBar();
  initControllerBubble();
  initControllerDoughnut();
  initControllerLine();
  initControllerPolarArea();
  initControllerRadar();

  // require('./charts/Chart.Bar')(Chart) ... Chart.Radar: only define the
  // `Chart.Bar(...)` shortcuts (static methods of `Chart`).
  initChartScatter();

  // Loading built-it plugins
  final builtIn = <Object>[];

  builtIn.addAll([
    initPluginFiller(),
    initPluginLegend(),
    initPluginTitle(),
    // Not part of Chart.js 2.6.0: chartjs/Chart.js#11314.
    initPluginMovingAverage(),
  ]);

  plugins.register(builtIn);
}
