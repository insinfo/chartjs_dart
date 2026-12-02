// Port of Chart.js 2.6.0 `src/core/core.controller.js` (and of the `Chart`
// constructor defined in `src/core/core.js`).

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../chart.dart';
import '../charts/chart_bar.dart';
import '../charts/chart_bubble.dart';
import '../charts/chart_doughnut.dart';
import '../charts/chart_line.dart';
import '../charts/chart_polar_area.dart';
import '../charts/chart_radar.dart';
import '../charts/chart_scatter.dart';
import '../js_compat.dart';
import '../platforms/platform.dart' as platform_lib;
import '../platforms/platform.dart' show ChartEvent, ChartEventListener, Platform;
import '../plugins/plugin_legend.dart';
import '../plugins/plugin_title.dart';
import 'core.dart';
import 'core_animation.dart';
import 'core_dataset_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;
import 'core_interaction.dart';
import 'core_layout_service.dart' as layoutService;
import 'core_layout_service.dart' show LayoutItem;
import 'core_plugin.dart' as plugin_lib;
import 'core_plugin.dart' show PluginService;
import 'core_scale.dart';
import 'core_scale_service.dart' as scaleService;
import 'core_tooltip.dart';

/// The dataset metadata returned by [Chart.getDatasetMeta]
/// (JS: the object literal stored in `dataset._meta[chart.id]`).
class ChartMeta {
  ChartMeta();

  /// The controller type (`'bar'`, `'line'`...).
  String? type;

  /// The data elements (one per data point).
  List<Element> data = <Element>[];

  /// The dataset element (e.g. the `Line` of a line chart).
  Element? dataset;

  /// The dataset controller.
  DatasetController? controller;

  /// See isDatasetVisible() comment
  bool? hidden;

  String? xAxisID;
  String? yAxisID;

  /// `meta.stack` (bar controller).
  Object? stack;

  /// `meta.bar` (bar controller).
  bool? bar;

  /// `meta.total` (doughnut controller).
  num? total;

  /// `meta.$filler` (filler plugin).
  Map<String, dynamic>? $filler;

  /// PORT NOTE: other properties set dynamically on the meta object.
  final Map<String, dynamic> extra = <String, dynamic>{};
}

/// Initializes the given config with global and chart default values.
Map<String, dynamic> _initConfig(Map<String, dynamic>? config) {
  // PORT NOTE: narrowly typed user literals (e.g. `Map<String, List<...>>`)
  // can't receive the values Chart.js writes into them, so the config, its
  // `data` object and the dataset objects are shallow-copied to
  // `<String, dynamic>` when needed (see `helpers.writableMap`). Labels,
  // datasets and data arrays keep their identity.
  config = helpers.writableMap(config ?? <String, dynamic>{});

  // Do NOT use configMerge() for the data object because this method merges arrays
  // and so would change references to labels and datasets, preventing data updates.
  final data = helpers.writableMap((config['data'] as Map?) ?? <String, dynamic>{});
  config['data'] = data;
  data['datasets'] ??= <dynamic>[];
  data['labels'] ??= <dynamic>[];

  final datasets = data['datasets'] as List;
  for (var i = 0; i < datasets.length; ++i) {
    final dataset = datasets[i];
    if (dataset is Map && !helpers.isWritableMap(dataset)) {
      if (!helpers.acceptsValue(datasets, <String, dynamic>{})) {
        data['datasets'] = helpers.writableList(datasets);
        return _initConfig(config);
      }
      datasets[i] = helpers.writableMap(dataset);
    }
  }

  config['options'] = helpers.configMerge(
      Chart.defaults['global'] as Map, Chart.defaults[config['type']] as Map?, (config['options'] as Map?) ?? <String, dynamic>{});

  return config;
}

/// Updates the config of the chart
/// @param chart {Chart} chart to update the options for
void _updateConfig(Chart chart) {
  final newOptions = chart.options;

  // Update Scale(s) with options
  if (newOptions['scale'] != null) {
    chart.scale!.options = newOptions['scale'] as Map<String, dynamic>;
  } else if (newOptions['scales'] != null) {
    final scales = newOptions['scales'] as Map;
    [...(scales['xAxes'] as List? ?? const []), ...(scales['yAxes'] as List? ?? const [])]
        .forEach((scaleOptions) {
      chart.scales[(scaleOptions as Map)['id']]!.options = scaleOptions as Map<String, dynamic>;
    });
  }

  // Tooltip
  chart.tooltip!.$options = newOptions['tooltips'] as Map<String, dynamic>?;
}

bool _positionIsHorizontal(Object? position) {
  return position == 'top' || position == 'bottom';
}

/// @namespace Chart
///
/// JS `Chart` (core.js constructor merged with the `Chart.prototype` defined
/// in core.controller.js).
///
/// ```dart
/// final chart = Chart(canvas, {
///   'type': 'bar',
///   'data': {
///     'labels': ['a', 'b'],
///     'datasets': [
///       {'label': 'x', 'data': [1, 2]},
///     ],
///   },
///   'options': {'legend': {'display': false}},
/// });
/// ```
///
/// [item] can be a `HTMLCanvasElement`, a `CanvasRenderingContext2D`, the
/// id (`String`) of a canvas element, or a `List` whose first item is one of
/// those (like a jQuery object).
class Chart {
  Chart(Object? item, [Map<String, dynamic>? config]) {
    ensureChartInitialized();
    construct(item, config);
  }

  static final Map<String, dynamic> _defaults = createCoreDefaults();

  /// JS `Chart.defaults` (`Chart.defaults.global`, `Chart.defaults.bar`, `Chart.defaults.scale`...).
  /// Globally expose the defaults to allow for user updating/changing
  static Map<String, dynamic> get defaults {
    ensureChartInitialized();
    return _defaults;
  }

  /// Create a dictionary of chart types, to allow for extension of existing types
  static final Map<String, dynamic> types = <String, dynamic>{};

  /// Store a reference to each instance - allowing us to globally resize chart instances on window resize.
  /// Destroy method on the chart will remove the instance of the chart from this reference.
  static final Map<int, Chart> instances = <int, Chart>{};

  /// Controllers available for dataset visualization eg. bar, line, slice, etc.
  static final Map<String, DatasetControllerFactory> controllers = <String, DatasetControllerFactory>{};

  /// JS `Chart.plugins`.
  static PluginService get plugins {
    ensureChartInitialized();
    return plugin_lib.plugins;
  }

  /// Provided for backward compatibility, use Chart.plugins instead
  /// @deprecated since version 2.1.5
  static PluginService get pluginService => plugins;

  /// JS `Chart.platform`.
  static Platform get platform => platform_lib.platform;
  static set platform(Platform value) => platform_lib.platform = value;

  /// JS `Chart.animationService`.
  static AnimationService get animationService => animationService_;

  /// JS `Chart.Bar(context, config)` (src/charts/Chart.Bar.js).
  static Chart Bar(Object? context, Map<String, dynamic> config) => chartBar(context, config);

  /// JS `Chart.Bubble(context, config)`.
  static Chart Bubble(Object? context, Map<String, dynamic> config) => chartBubble(context, config);

  /// JS `Chart.Doughnut(context, config)`.
  static Chart Doughnut(Object? context, Map<String, dynamic> config) => chartDoughnut(context, config);

  /// JS `Chart.Line(context, config)`.
  static Chart Line(Object? context, Map<String, dynamic> config) => chartLine(context, config);

  /// JS `Chart.PolarArea(context, config)`.
  static Chart PolarArea(Object? context, Map<String, dynamic> config) => chartPolarArea(context, config);

  /// JS `Chart.Radar(context, config)`.
  static Chart Radar(Object? context, Map<String, dynamic> config) => chartRadar(context, config);

  /// JS `Chart.Scatter(context, config)`.
  static Chart Scatter(Object? context, Map<String, dynamic> config) => chartScatter(context, config);

  /// PORT NOTE: JS stores the per-chart dataset metadata in `dataset._meta`;
  /// user datasets are not written here, the metadata is kept in this expando.
  static final Expando<Map<int, ChartMeta>> $datasetMeta = Expando<Map<int, ChartMeta>>('_meta');

  late int id;
  web.CanvasRenderingContext2D? ctx;
  web.HTMLCanvasElement? canvas;
  late Map<String, dynamic> config;
  num? width;
  num? height;
  num? aspectRatio;
  late Map<String, dynamic> options;

  /// JS `_bufferedRender`.
  bool $bufferedRender = false;

  /// JS `_bufferedRequest`: `{lazy, duration}`.
  Map<String, dynamic>? $bufferedRequest;

  /// JS `_listeners`.
  Map<String, ChartEventListener>? $listeners;

  /// JS `_plugins`: the plugin descriptors cache (`{id, descriptors}`).
  Map<String, dynamic>? $plugins;

  /// Provided for backward compatibility, Chart and Chart.Controller have been merged,
  /// the "instance" still need to be defined since it might be called from plugins.
  /// @prop Chart#chart
  /// @deprecated since version 2.6.0
  /// @todo remove at version 3
  /// @private
  Chart get chart => this;

  /// chart.chart.controller #inception
  Chart get controller => this;

  /// Define alias to the config data: `chart.data === chart.config.data`
  Map<String, dynamic> get data => config['data'] as Map<String, dynamic>;
  set data(Map<String, dynamic> value) => config['data'] = value;

  /// Map of scale ID to scale object.
  Map<String, Scale> scales = <String, Scale>{};

  /// The default (radial) scale of polar area & radar charts.
  Scale? scale;

  /// Layout boxes (scales, legend, title...).
  List<LayoutItem>? boxes;

  /// `{left, top, right, bottom}` set by the layout service.
  Map<String, dynamic>? chartArea;

  Tooltip? tooltip;

  /// Set by the legend plugin.
  Legend? legend;

  /// Set by the title plugin.
  Title? titleBlock;

  List<Element> active = <Element>[];
  List<Element>? lastActive;
  bool animating = false;
  bool isCombo = false;
  num currentDevicePixelRatio = 1;

  /// Set by the doughnut / polar area controllers.
  num? borderWidth;
  num? outerRadius;
  num? innerRadius;
  num? radiusLength;
  num? offsetX;
  num? offsetY;

  /// PORT NOTE: other properties set dynamically on the chart (by plugins...).
  final Map<String, dynamic> extra = <String, dynamic>{};

  /// @private
  void construct(Object? item, Map<String, dynamic>? config) {
    final me = this;

    config = _initConfig(config);

    final context = platform_lib.platform.acquireContext(item, config);
    final canvas = context?.canvas;
    final height = canvas?.height;
    final width = canvas?.width;

    me.id = helpers.uid();
    me.ctx = context;
    me.canvas = canvas;
    me.config = config;
    me.width = width;
    me.height = height;
    me.aspectRatio = jsTruthy(height) ? width! / height! : null;
    me.options = config['options'] as Map<String, dynamic>;
    me.$bufferedRender = false;

    // Add the chart instance to the global namespace
    Chart.instances[me.id] = me;

    if (context == null || canvas == null) {
      // The given item is not a compatible context2d element, let's return before finalizing
      // the chart initialization but after setting basic chart / controller properties that
      // can help to figure out that the chart is not valid (e.g chart.canvas !== null);
      // https://github.com/chartjs/Chart.js/issues/2807
      web.console.error("Failed to create chart: can't acquire context from the given item".toJS);
      return;
    }

    me.initialize();
    me.update();
  }

  /// @private
  Chart initialize() {
    final me = this;

    // Before init plugin notification
    plugin_lib.plugins.notify(me, 'beforeInit');

    helpers.retinaScale(me);

    me.bindEvents();

    if (jsTruthy(me.options['responsive'])) {
      // Initial resize before chart draws (must be silent to preserve initial animations).
      me.resize(true);
    }

    // Make sure scales have IDs and are built before we build any controllers.
    me.ensureScalesHaveIDs();
    me.buildScales();
    me.initToolTip();

    // After init plugin notification
    plugin_lib.plugins.notify(me, 'afterInit');

    return me;
  }

  Chart clear() {
    helpers.clear(this);
    return this;
  }

  Chart stop() {
    // Stops any current animation loop occurring
    animationService_.cancelAnimation(this);
    return this;
  }

  void resize([bool silent = false]) {
    final me = this;
    final options = me.options;
    final canvas = me.canvas!;
    final aspectRatio = (jsTruthy(options['maintainAspectRatio']) && jsTruthy(me.aspectRatio))
        ? me.aspectRatio
        : null;

    // the canvas render width and height will be casted to integers so make sure that
    // the canvas display style uses the same integer values to avoid blurring effect.
    final newWidth = helpers.getMaximumWidth(canvas).floor();
    final newHeight =
        (aspectRatio != null ? newWidth / aspectRatio : helpers.getMaximumHeight(canvas)).floor();

    if (me.width == newWidth && me.height == newHeight) {
      return;
    }

    canvas.width = newWidth;
    me.width = newWidth;
    canvas.height = newHeight;
    me.height = newHeight;
    canvas.style.width = '${newWidth}px';
    canvas.style.height = '${newHeight}px';

    helpers.retinaScale(me);

    if (!silent) {
      // Notify any plugins about the resize
      final newSize = <String, dynamic>{'width': newWidth, 'height': newHeight};
      plugin_lib.plugins.notify(me, 'resize', [newSize]);

      // Notify of resize
      if (me.options['onResize'] != null) {
        jsCall(me.options['onResize'], [me, newSize]);
      }

      me.stop();
      me.update(me.options['responsiveAnimationDuration'] as num?);
    }
  }

  void ensureScalesHaveIDs() {
    final options = this.options;
    final scalesOptions = (options['scales'] as Map?) ?? const <String, dynamic>{};
    final scaleOptions = options['scale'] as Map?;

    helpers.each(scalesOptions['xAxes'], (Object? xAxisOptions, Object? index) {
      final o = xAxisOptions as Map;
      o['id'] = jsOr(o['id'], 'x-axis-$index');
    });

    helpers.each(scalesOptions['yAxes'], (Object? yAxisOptions, Object? index) {
      final o = yAxisOptions as Map;
      o['id'] = jsOr(o['id'], 'y-axis-$index');
    });

    if (scaleOptions != null) {
      scaleOptions['id'] = jsOr(scaleOptions['id'], 'scale');
    }
  }

  /// Builds a map of scale ID to scale object for future lookup.
  void buildScales() {
    final me = this;
    final options = me.options;
    final scales = me.scales = <String, Scale>{};
    var items = <Map<String, dynamic>>[];

    if (options['scales'] != null) {
      final s = options['scales'] as Map;
      items = [
        ...((s['xAxes'] as List?) ?? const []).map((xAxisOptions) {
          return <String, dynamic>{'options': xAxisOptions, 'dtype': 'category', 'dposition': 'bottom'};
        }),
        ...((s['yAxes'] as List?) ?? const []).map((yAxisOptions) {
          return <String, dynamic>{'options': yAxisOptions, 'dtype': 'linear', 'dposition': 'left'};
        }),
      ];
    }

    if (options['scale'] != null) {
      items.add(<String, dynamic>{
        'options': options['scale'],
        'dtype': 'radialLinear',
        'isDefault': true,
        'dposition': 'chartArea',
      });
    }

    for (final item in items) {
      final scaleOptions = item['options'] as Map<String, dynamic>;
      final scaleType = helpers.getValueOrDefault(scaleOptions['type'], item['dtype']);
      final scaleClass = scaleService.getScaleConstructor(scaleType);
      if (scaleClass == null) {
        continue;
      }

      if (_positionIsHorizontal(scaleOptions['position']) != _positionIsHorizontal(item['dposition'])) {
        scaleOptions['position'] = item['dposition'];
      }

      final scale = scaleClass(<String, dynamic>{
        'id': scaleOptions['id'],
        'options': scaleOptions,
        'ctx': me.ctx,
        'chart': me,
      });

      scales[scale.id] = scale;

      // TODO(SB): I think we should be able to remove this custom case (options.scale)
      // and consider it as a regular scale part of the "scales"" map only! This would
      // make the logic easier and remove some useless? custom code.
      if (item['isDefault'] == true) {
        me.scale = scale;
      }
    }

    scaleService.addScalesToLayout(this);
  }

  List<DatasetController> buildOrUpdateControllers() {
    final me = this;
    final types = <String?>[];
    final newControllers = <DatasetController>[];

    helpers.each(me.data['datasets'], (Object? dataset, Object? datasetIndex) {
      final meta = me.getDatasetMeta(datasetIndex as int);
      meta.type ??= jsOr((dataset as Map)['type'], me.config['type']) as String?;

      types.add(meta.type);

      if (meta.controller != null) {
        meta.controller!.updateIndex(datasetIndex);
      } else {
        final controllerClass = Chart.controllers[meta.type];
        if (controllerClass == null) {
          throw ArgumentError('"${meta.type}" is not a chart type.');
        }

        meta.controller = controllerClass(me, datasetIndex);
        newControllers.add(meta.controller!);
      }
    });

    if (types.length > 1) {
      for (var i = 1; i < types.length; i++) {
        if (types[i] != types[i - 1]) {
          me.isCombo = true;
          break;
        }
      }
    }

    return newControllers;
  }

  /// Reset the elements of all datasets
  /// @private
  void resetElements() {
    final me = this;
    helpers.each(me.data['datasets'], (Object? dataset, Object? datasetIndex) {
      me.getDatasetMeta(datasetIndex as int).controller!.reset();
    });
  }

  /// Resets the chart back to it's state before the initial animation
  void reset() {
    resetElements();
    tooltip!.initialize();
  }

  void update([num? animationDuration, bool? lazy]) {
    final me = this;

    _updateConfig(me);

    if (plugin_lib.plugins.notify(me, 'beforeUpdate') == false) {
      return;
    }

    // In case the entire data object changed
    me.tooltip!.$data = me.data;

    // Make sure dataset controllers are updated and new controllers are reset
    final newControllers = me.buildOrUpdateControllers();

    // Make sure all dataset controllers have correct meta data counts
    helpers.each(me.data['datasets'], (Object? dataset, Object? datasetIndex) {
      me.getDatasetMeta(datasetIndex as int).controller!.buildOrUpdateElements();
    });

    me.updateLayout();

    // Can only reset the new controllers after the scales have been updated
    for (final controller in newControllers) {
      controller.reset();
    }

    me.updateDatasets();

    // Do this before render so that any plugins that need final scale updates can use it
    plugin_lib.plugins.notify(me, 'afterUpdate');

    if (me.$bufferedRender) {
      me.$bufferedRequest = <String, dynamic>{
        'lazy': lazy,
        'duration': animationDuration,
      };
    } else {
      me.render(animationDuration, lazy);
    }
  }

  /// Updates the chart layout unless a plugin returns `false` to the `beforeLayout`
  /// hook, in which case, plugins will not be called on `afterLayout`.
  /// @private
  void updateLayout() {
    final me = this;

    if (plugin_lib.plugins.notify(me, 'beforeLayout') == false) {
      return;
    }

    layoutService.update(this, width!, height!);

    /// Provided for backward compatibility, use `afterLayout` instead.
    /// @method IPlugin#afterScaleUpdate
    /// @deprecated since version 2.5.0
    /// @todo remove at version 3
    /// @private
    plugin_lib.plugins.notify(me, 'afterScaleUpdate');
    plugin_lib.plugins.notify(me, 'afterLayout');
  }

  /// Updates all datasets unless a plugin returns `false` to the `beforeDatasetsUpdate`
  /// hook, in which case, plugins will not be called on `afterDatasetsUpdate`.
  /// @private
  void updateDatasets() {
    final me = this;

    if (plugin_lib.plugins.notify(me, 'beforeDatasetsUpdate') == false) {
      return;
    }

    for (var i = 0, ilen = (me.data['datasets'] as List).length; i < ilen; ++i) {
      me.updateDataset(i);
    }

    plugin_lib.plugins.notify(me, 'afterDatasetsUpdate');
  }

  /// Updates dataset at index unless a plugin returns `false` to the `beforeDatasetUpdate`
  /// hook, in which case, plugins will not be called on `afterDatasetUpdate`.
  /// @private
  void updateDataset(int index) {
    final me = this;
    final meta = me.getDatasetMeta(index);
    final args = <String, dynamic>{
      'meta': meta,
      'index': index,
    };

    if (plugin_lib.plugins.notify(me, 'beforeDatasetUpdate', [args]) == false) {
      return;
    }

    meta.controller!.update();

    plugin_lib.plugins.notify(me, 'afterDatasetUpdate', [args]);
  }

  Chart? render([num? duration, bool? lazy]) {
    final me = this;

    if (plugin_lib.plugins.notify(me, 'beforeRender') == false) {
      return null;
    }

    final rawAnimation = me.options['animation'];
    final animationOptions = rawAnimation is Map ? rawAnimation : null;
    void onComplete(Animation animation) {
      plugin_lib.plugins.notify(me, 'afterRender');
      helpers.callback(animationOptions?['onComplete'], [animation], me);
    }

    if (animationOptions != null &&
        ((duration != null && duration != 0) ||
            (duration == null && animationOptions['duration'] != 0))) {
      final animation = Animation(<String, dynamic>{
        'numSteps': (jsTruthy(duration) ? duration! : (animationOptions['duration'] as num)) / 16.66, // 60 fps
        'easing': animationOptions['easing'],

        'render': (Chart chart, Animation animationObject) {
          final easingFunction = helpers.easingEffects[animationObject.easing]!;
          final currentStep = animationObject.currentStep;
          final stepDecimal = currentStep / animationObject.numSteps;

          chart.draw(easingFunction(stepDecimal.toDouble()), stepDecimal, currentStep);
        },

        'onAnimationProgress': animationOptions['onProgress'],
        'onAnimationComplete': onComplete,
      });

      animationService_.addAnimation(me, animation, duration, lazy);
    } else {
      me.draw();

      // See https://github.com/chartjs/Chart.js/issues/3781
      onComplete(Animation(<String, dynamic>{'numSteps': 0, 'chart': me}));
    }

    return me;
  }

  void draw([num? easingValue, num? stepDecimal, num? currentStep]) {
    final me = this;

    me.clear();

    easingValue ??= 1;

    me.transition(easingValue);

    if (plugin_lib.plugins.notify(me, 'beforeDraw', [easingValue]) == false) {
      return;
    }

    // Draw all the scales
    for (final box in List<LayoutItem>.of(me.boxes ?? const <LayoutItem>[])) {
      box.draw(me.chartArea);
    }

    if (me.scale != null) {
      me.scale!.draw();
    }

    me.drawDatasets(easingValue);

    // Finally draw the tooltip
    me.tooltip!.draw();

    plugin_lib.plugins.notify(me, 'afterDraw', [easingValue]);
  }

  /// @private
  void transition(num easingValue) {
    final me = this;

    for (var i = 0, ilen = ((me.data['datasets'] as List?) ?? const []).length; i < ilen; ++i) {
      if (me.isDatasetVisible(i)) {
        me.getDatasetMeta(i).controller!.transition(easingValue);
      }
    }

    me.tooltip!.transition(easingValue);
  }

  /// Draws all datasets unless a plugin returns `false` to the `beforeDatasetsDraw`
  /// hook, in which case, plugins will not be called on `afterDatasetsDraw`.
  /// @private
  void drawDatasets(num easingValue) {
    final me = this;

    if (plugin_lib.plugins.notify(me, 'beforeDatasetsDraw', [easingValue]) == false) {
      return;
    }

    // Draw datasets reversed to support proper line stacking
    for (var i = ((me.data['datasets'] as List?) ?? const []).length - 1; i >= 0; --i) {
      if (me.isDatasetVisible(i)) {
        me.drawDataset(i, easingValue);
      }
    }

    plugin_lib.plugins.notify(me, 'afterDatasetsDraw', [easingValue]);
  }

  /// Draws dataset at index unless a plugin returns `false` to the `beforeDatasetDraw`
  /// hook, in which case, plugins will not be called on `afterDatasetDraw`.
  /// @private
  void drawDataset(int index, num easingValue) {
    final me = this;
    final meta = me.getDatasetMeta(index);
    final args = <String, dynamic>{
      'meta': meta,
      'index': index,
      'easingValue': easingValue,
    };

    if (plugin_lib.plugins.notify(me, 'beforeDatasetDraw', [args]) == false) {
      return;
    }

    meta.controller!.draw(easingValue);

    plugin_lib.plugins.notify(me, 'afterDatasetDraw', [args]);
  }

  // Get the single element that was clicked on
  // @return : An object containing the dataset index and element index of the matching element. Also contains the rectangle that was draw

  /// [e] is a native `web.Event` or a [ChartEvent].
  List<Element> getElementAtEvent(Object e) {
    return Interaction.modes['single']!(this, e, null);
  }

  List<Element> getElementsAtEvent(Object e) {
    return Interaction.modes['label']!(this, e, <String, dynamic>{'intersect': true});
  }

  List<Element> getElementsAtXAxis(Object e) {
    return Interaction.modes['x-axis']!(this, e, <String, dynamic>{'intersect': true});
  }

  List<Element> getElementsAtEventForMode(Object e, Object? mode, [Map<String, dynamic>? options]) {
    final method = Interaction.modes[mode];
    if (method != null) {
      return method(this, e, options);
    }

    return <Element>[];
  }

  List<Element> getDatasetAtEvent(Object e) {
    return Interaction.modes['dataset']!(this, e, <String, dynamic>{'intersect': true});
  }

  ChartMeta getDatasetMeta(int datasetIndex) {
    final me = this;
    final dataset = (me.data['datasets'] as List)[datasetIndex] as Object;
    final metas = Chart.$datasetMeta[dataset] ??= <int, ChartMeta>{};

    var meta = metas[me.id];
    if (meta == null) {
      meta = metas[me.id] = ChartMeta()
        ..type = null
        ..dataset = null
        ..controller = null
        ..hidden = null // See isDatasetVisible() comment
        ..xAxisID = null
        ..yAxisID = null;
    }

    return meta;
  }

  int getVisibleDatasetCount() {
    var count = 0;
    for (var i = 0, ilen = (data['datasets'] as List).length; i < ilen; ++i) {
      if (isDatasetVisible(i)) {
        count++;
      }
    }
    return count;
  }

  bool isDatasetVisible(int datasetIndex) {
    final meta = getDatasetMeta(datasetIndex);

    // meta.hidden is a per chart dataset hidden flag override with 3 states: if true or false,
    // the dataset.hidden value is ignored, else if null, the dataset hidden state is returned.
    return meta.hidden != null
        ? !meta.hidden!
        : !jsTruthy(((data['datasets'] as List)[datasetIndex] as Map)['hidden']);
  }

  Object? generateLegend() {
    return jsCall(options['legendCallback'], [this]);
  }

  void destroy() {
    final me = this;
    final canvas = me.canvas;
    ChartMeta meta;
    int i, ilen;

    me.stop();

    // dataset controllers need to cleanup associated data
    ilen = (me.data['datasets'] as List).length;
    for (i = 0; i < ilen; ++i) {
      meta = me.getDatasetMeta(i);
      if (meta.controller != null) {
        meta.controller!.destroy();
        meta.controller = null;
      }
    }

    if (canvas != null) {
      me.unbindEvents();
      helpers.clear(me);
      platform_lib.platform.releaseContext(me.ctx);
      me.canvas = null;
      me.ctx = null;
    }

    plugin_lib.plugins.notify(me, 'destroy');

    Chart.instances.remove(me.id);
  }

  /// JS `toBase64Image()` (`canvas.toDataURL.apply(canvas, arguments)`).
  String toBase64Image([String type = 'image/png', num? quality]) {
    return quality == null ? canvas!.toDataURL(type) : canvas!.toDataURL(type, quality.toJS);
  }

  void initToolTip() {
    final me = this;
    me.tooltip = Tooltip(<String, dynamic>{
      '_chart': me,
      '_chartInstance': me, // deprecated, backward compatibility
      '_data': me.data,
      '_options': me.options['tooltips'],
    }, me);
    me.tooltip!.initialize();
  }

  /// @private
  void bindEvents() {
    final me = this;
    final listeners = me.$listeners = <String, ChartEventListener>{};
    ChartEventListener listener = (ChartEvent e) {
      me.eventHandler(e);
    };

    helpers.each(me.options['events'], (Object? type) {
      platform_lib.platform.addEventListener(me, type as String, listener);
      listeners[type] = listener;
    });

    // Responsiveness is currently based on the use of an iframe, however this method causes
    // performance issues and could be troublesome when used with ad blockers. So make sure
    // that the user is still able to create a chart without iframe when responsive is false.
    // See https://github.com/chartjs/Chart.js/issues/2210
    if (jsTruthy(me.options['responsive'])) {
      listener = (ChartEvent e) {
        me.resize();
      };

      platform_lib.platform.addEventListener(me, 'resize', listener);
      listeners['resize'] = listener;
    }
  }

  /// @private
  void unbindEvents() {
    final me = this;
    final listeners = me.$listeners;
    if (listeners == null) {
      return;
    }

    me.$listeners = null;
    listeners.forEach((type, listener) {
      platform_lib.platform.removeEventListener(me, type, listener);
    });
  }

  void updateHoverStyle(List<Element> elements, Object? mode, bool enabled) {
    Element element;
    int i, ilen;

    ilen = elements.length;
    for (i = 0; i < ilen; ++i) {
      element = elements[i];
      final controller = getDatasetMeta(element.$datasetIndex!).controller!;
      if (enabled) {
        controller.setHoverStyle(element);
      } else {
        controller.removeHoverStyle(element);
      }
    }
  }

  /// @private
  Chart? eventHandler(ChartEvent e) {
    final me = this;
    final tooltip = me.tooltip;

    if (plugin_lib.plugins.notify(me, 'beforeEvent', [e]) == false) {
      return null;
    }

    // Buffer any update calls so that renders do not occur
    me.$bufferedRender = true;
    me.$bufferedRequest = null;

    var changed = me.handleEvent(e);
    changed = (tooltip != null && tooltip.handleEvent(e)) || changed;

    plugin_lib.plugins.notify(me, 'afterEvent', [e]);

    final bufferedRequest = me.$bufferedRequest;
    if (bufferedRequest != null) {
      // If we have an update that was triggered, we need to do a normal render
      me.render(bufferedRequest['duration'] as num?, bufferedRequest['lazy'] as bool?);
    } else if (changed && !me.animating) {
      // If entering, leaving, or changing elements, animate the change via pivot
      me.stop();

      // We only need to render at this point. Updating will cause scales to be
      // recomputed generating flicker & using more memory than necessary.
      me.render((me.options['hover'] as Map)['animationDuration'] as num?, true);
    }

    me.$bufferedRender = false;
    me.$bufferedRequest = null;

    return me;
  }

  /// Handle an event
  /// @private
  /// @param {IEvent} event the event to handle
  /// @return {Boolean} true if the chart needs to re-render
  bool handleEvent(ChartEvent e) {
    final me = this;
    final options = me.options;
    final hoverOptions = options['hover'] as Map<String, dynamic>;
    var changed = false;

    me.lastActive = me.lastActive ?? <Element>[];

    // Find Active Elements for hover and tooltips
    if (e.type == 'mouseout') {
      me.active = <Element>[];
    } else {
      me.active = me.getElementsAtEventForMode(e, hoverOptions['mode'], hoverOptions);
    }

    // On Hover hook
    if (hoverOptions['onHover'] != null) {
      // Need to call with native event here to not break backwards compatibility
      jsCall(hoverOptions['onHover'], [e.native, me.active], me);
    }

    if (e.type == 'mouseup' || e.type == 'click') {
      if (options['onClick'] != null) {
        // Use e.native here for backwards compatibility
        jsCall(options['onClick'], [e.native, me.active], me);
      }
    }

    // Remove styling for last active (even if it may still be active)
    if (me.lastActive!.isNotEmpty) {
      me.updateHoverStyle(me.lastActive!, hoverOptions['mode'], false);
    }

    // Built in hover styling
    if (me.active.isNotEmpty && jsTruthy(hoverOptions['mode'])) {
      me.updateHoverStyle(me.active, hoverOptions['mode'], true);
    }

    changed = !helpers.arrayEquals(me.active, me.lastActive);

    // Remember Last Actives
    me.lastActive = me.active;

    return changed;
  }
}

/// PORT NOTE: alias used inside this library to avoid the clash with the
/// static getter `Chart.animationService`.
AnimationService get animationService_ => animationService;

/// Provided for backward compatibility, use Chart instead.
/// @class Chart.Controller
/// @deprecated since version 2.6.0
/// @todo remove at version 3
/// @private
typedef Controller = Chart;

// ignore: unused_element
double _unusedMath() => math.pi;
