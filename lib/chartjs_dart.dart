/// chartjs_dart — pure-Dart port of Chart.js 2.6.0 for Dart web applications.
///
/// ```dart
/// import 'package:chartjs_dart/chartjs_dart.dart';
///
/// final chart = Chart(canvas, {
///   'type': 'bar',
///   'data': {'labels': ['a', 'b'], 'datasets': [{'label': 'x', 'data': [1, 2]}]},
/// });
/// ```
///
/// The `Chart.helpers` / `Chart.canvasHelpers` / `Chart.layoutService` /
/// `Chart.scaleService` namespaces are separate libraries, to be imported with
/// a prefix:
///
/// ```dart
/// import 'package:chartjs_dart/helpers.dart' as helpers;
/// import 'package:chartjs_dart/canvas_helpers.dart' as canvasHelpers;
/// import 'package:chartjs_dart/layout_service.dart' as layoutService;
/// import 'package:chartjs_dart/scale_service.dart' as scaleService;
/// ```
library;

export 'src/chart.dart' show ensureChartInitialized;
export 'src/core/core_controller.dart' show Chart, ChartMeta, Controller;
export 'src/core/core_element.dart' show Element;
export 'src/core/core_animation.dart' show Animation, AnimationService;
export 'src/core/core_dataset_controller.dart'
    show DatasetController, ChartDataList, ElementFactory, DatasetControllerFactory, ArrayEventListener;
export 'src/core/core_plugin.dart' show ChartPlugin, PluginBase, PluginService;
export 'src/core/core_layout_service.dart' show LayoutItem;
export 'src/core/core_scale_service.dart' show ScaleConstructor;
export 'src/core/core_scale.dart' show Scale;
export 'src/core/core_ticks.dart' show Ticks;
export 'src/core/core_interaction.dart' show Interaction, InteractionModeFn;
export 'src/core/core_tooltip.dart' show Tooltip;
export 'src/core/core_helpers.dart' show PropertyBag;

export 'src/elements/element_arc.dart' show Arc;
export 'src/elements/element_line.dart' show Line;
export 'src/elements/element_point.dart' show Point;
export 'src/elements/element_rectangle.dart' show Rectangle;
export 'src/core/core_model.dart'
    show ElementModel, ModelShape, PointSlots, RectangleSlots, ArcSlots, pointShape, rectangleShape, arcShape;

export 'src/scales/scale_linearbase.dart' show LinearScaleBase;
export 'src/scales/scale_category.dart' show CategoryScale;
export 'src/scales/scale_linear.dart' show LinearScale;
export 'src/scales/scale_logarithmic.dart' show LogarithmicScale;
export 'src/scales/scale_radial_linear.dart' show RadialLinearScale;
export 'src/scales/scale_time.dart' show TimeScale;

export 'src/controllers/controller_bar.dart' show BarController, HorizontalBarController;
export 'src/controllers/controller_bubble.dart' show BubbleController;
export 'src/controllers/controller_doughnut.dart' show DoughnutController;
export 'src/controllers/controller_line.dart' show LineController;
export 'src/controllers/controller_polar_area.dart' show PolarAreaController;
export 'src/controllers/controller_radar.dart' show RadarController;

export 'src/plugins/plugin_legend.dart' show Legend;
export 'src/plugins/plugin_title.dart' show Title;

export 'src/platforms/platform.dart' show Platform, ChartEvent, ChartEventListener;
export 'src/platforms/platform_dom.dart' show DomPlatform;

export 'src/color/color.dart' show Color;
export 'src/moment/moment.dart' show moment, Moment, isMoment;
export 'src/svg/svg_context.dart' show SvgContext;
export 'src/svg/chart_svg.dart' show ChartSvgExport;
export 'src/plugins/plugin_moving_average.dart' show movingAverage, isMovingAverageDataset;
export 'src/svg/canvas_style_recorder.dart' show installCanvasStyleRecorder;
