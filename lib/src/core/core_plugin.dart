// Port of Chart.js 2.6.0 `src/core/core.plugin.js`.

import '../js_compat.dart';
import 'core_controller.dart';
import 'core_helpers.dart' as helpers;

/// JS module init: `Chart.defaults.global.plugins = {}`.
void initCorePlugin() {
  (Chart.defaults['global'] as Map)['plugins'] = <String, dynamic>{};
}

/// A Chart.js plugin (JS: a plain object with an `id` and optional hook
/// methods, see [PluginService.notify] and the `IPlugin` hooks below).
///
/// PORT NOTE: JS plugins are plain objects whose hooks are looked up by name
/// (`plugin[hook]`). In Dart a plugin is either:
/// * a [ChartPlugin] built with a map of hooks:
///   `ChartPlugin(id: 'myPlugin', hooks: {'afterDraw': (chart, easing, options) {...}})`,
///   or a subclass overriding [getHook];
/// * a plain `Map` (`{'id': 'x', 'beforeDraw': (chart, easing, options) {...}}`), exactly like JS.
///
/// Hooks are invoked with [jsCall]: they receive `(chart, ...args, options)`
/// and, as an extra trailing argument, the plugin itself (the JS `this`).
/// Returning `false` cancels the action (where the hook allows it).
class ChartPlugin {
  ChartPlugin({this.id, Map<String, Function>? hooks})
      : hooks = hooks ?? <String, Function>{};

  /// The plugin id (used to look up `options.plugins[id]`).
  String? id;

  /// Hook functions by name (`beforeInit`, `afterUpdate`, ...).
  final Map<String, Function> hooks;

  /// Returns the function implementing [hook] (JS `plugin[hook]`), or null.
  Function? getHook(String hook) => hooks[hook];
}

/// Provided for backward compatibility, inheriting from Chart.PlugingBase has no
/// effect, instead simply create/register plugins via plain JavaScript objects.
/// @interface Chart.PluginBase
/// @deprecated since version 2.5.0
/// @todo remove at version 3
/// @private
class PluginBase extends ChartPlugin {
  PluginBase({super.id, super.hooks});
}

String? _pluginId(Object plugin) {
  if (plugin is ChartPlugin) return plugin.id;
  if (plugin is Map) return plugin['id'] as String?;
  return null;
}

Object? _pluginHook(Object plugin, String hook) {
  if (plugin is ChartPlugin) return plugin.getHook(hook);
  if (plugin is Map) return plugin[hook];
  return null;
}

/// The plugin service singleton
/// @namespace Chart.plugins
/// @since 2.1.0
class PluginService {
  /// Globally registered plugins.
  /// @private
  List<Object> $plugins = <Object>[];

  /// This identifier is used to invalidate the descriptors cache attached to each chart
  /// when a global plugin is registered or unregistered. In this case, the cache ID is
  /// incremented and descriptors are regenerated during following API calls.
  /// @private
  int $cacheId = 0;

  /// Registers the given plugin(s) if not already registered.
  /// @param {Array|Object} plugins plugin instance(s).
  void register(Object plugins) {
    final p = $plugins;
    for (final plugin in (plugins is List ? plugins : [plugins])) {
      if (plugin != null && !p.any((e) => identical(e, plugin))) {
        p.add(plugin as Object);
      }
    }

    $cacheId++;
  }

  /// Unregisters the given plugin(s) only if registered.
  /// @param {Array|Object} plugins plugin instance(s).
  void unregister(Object plugins) {
    final p = $plugins;
    for (final plugin in (plugins is List ? plugins : [plugins])) {
      final idx = p.indexWhere((e) => identical(e, plugin));
      if (idx != -1) {
        p.removeAt(idx);
      }
    }

    $cacheId++;
  }

  /// Remove all registered plugins.
  /// @since 2.1.5
  void clear() {
    $plugins = <Object>[];
    $cacheId++;
  }

  /// Returns the number of registered plugins?
  /// @returns {Number}
  /// @since 2.1.5
  int count() {
    return $plugins.length;
  }

  /// Returns all registered plugin instances.
  /// @returns {Array} array of plugin objects.
  /// @since 2.1.5
  List<Object> getAll() {
    return $plugins;
  }

  /// Calls enabled plugins for `chart` on the specified hook and with the given args.
  /// This method immediately returns as soon as a plugin explicitly returns false. The
  /// returned value can be used, for instance, to interrupt the current action.
  /// @param {Object} chart - The chart instance for which plugins should be called.
  /// @param {String} hook - The name of the plugin method to call (e.g. 'beforeUpdate').
  /// @param {Array} [args] - Extra arguments to apply to the hook call.
  /// @returns {Boolean} false if any of the plugins return false, else returns true.
  bool notify(Chart chart, String hook, [List<Object?>? args]) {
    final descriptors = this.descriptors(chart);
    final ilen = descriptors.length;
    int i;
    Map<String, dynamic> descriptor;
    Object plugin;
    List<Object?> params;
    Object? method;

    for (i = 0; i < ilen; ++i) {
      descriptor = descriptors[i];
      plugin = descriptor['plugin'] as Object;
      method = _pluginHook(plugin, hook);
      if (method is Function) {
        params = <Object?>[chart, ...?args];
        params.add(descriptor['options']);
        if (jsCall(method, params, plugin) == false) {
          return false;
        }
      }
    }

    return true;
  }

  /// Returns descriptors of enabled plugins for the given chart.
  /// @returns {Array} [{ plugin, options }]
  /// @private
  List<Map<String, dynamic>> descriptors(Chart chart) {
    final cache = chart.$plugins ??= <String, dynamic>{};
    if (cache['id'] == $cacheId) {
      return cache['descriptors'] as List<Map<String, dynamic>>;
    }

    final plugins = <Object>[];
    final descriptors = <Map<String, dynamic>>[];
    final Map config = chart.config;
    final defaults = (Chart.defaults['global'] as Map)['plugins'] as Map;
    final options = ((config['options'] as Map?)?['plugins'] as Map?) ?? <String, dynamic>{};

    for (final plugin in [...$plugins, ...((config['plugins'] as List?) ?? const [])]) {
      final idx = plugins.indexWhere((e) => identical(e, plugin));
      if (idx != -1) {
        continue;
      }

      final id = _pluginId(plugin as Object);
      var opts = options[id];
      if (opts == false) {
        continue;
      }

      if (opts == true) {
        opts = helpers.clone(defaults[id] as Map?);
      }

      plugins.add(plugin);
      descriptors.add(<String, dynamic>{
        'plugin': plugin,
        'options': opts ?? <String, dynamic>{},
      });
    }

    cache['descriptors'] = descriptors;
    cache['id'] = $cacheId;
    return descriptors;
  }
}

/// JS `Chart.plugins` (and the deprecated alias `Chart.pluginService`).
final PluginService plugins = PluginService();

// Plugin extension hooks.
// @interface IPlugin
// @since 2.1.0
//
// @method IPlugin#beforeInit
// @desc Called before initializing `chart`.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
//
// @method IPlugin#afterInit
// @desc Called after `chart` has been initialized and before the first update.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeUpdate
// @desc Called before updating `chart`. If any plugin returns `false`, the update
// is cancelled (and thus subsequent render(s)) until another `update` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart update.
//
// @method IPlugin#afterUpdate
// @desc Called after `chart` has been updated and before rendering. Note that this
// hook will not be called if the chart update has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeDatasetsUpdate
// @desc Called before updating the `chart` datasets. If any plugin returns `false`,
// the datasets update is cancelled until another `update` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
// @returns {Boolean} false to cancel the datasets update.
// @since version 2.1.5
//
// @method IPlugin#afterDatasetsUpdate
// @desc Called after the `chart` datasets have been updated. Note that this hook
// will not be called if the datasets update has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
// @since version 2.1.5
//
// @method IPlugin#beforeDatasetUpdate
// @desc Called before updating the `chart` dataset at the given `args.index`. If any plugin
// returns `false`, the datasets update is cancelled until another `update` is triggered.
// @param {Chart} chart - The chart instance.
// @param {Object} args - The call arguments.
// @param {Object} args.index - The dataset index.
// @param {Number} args.meta - The dataset metadata.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart datasets drawing.
//
// @method IPlugin#afterDatasetUpdate
// @desc Called after the `chart` datasets at the given `args.index` has been updated. Note
// that this hook will not be called if the datasets update has been previously cancelled.
// @param {Chart} chart - The chart instance.
// @param {Object} args - The call arguments.
// @param {Object} args.index - The dataset index.
// @param {Number} args.meta - The dataset metadata.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeLayout
// @desc Called before laying out `chart`. If any plugin returns `false`,
// the layout update is cancelled until another `update` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart layout.
//
// @method IPlugin#afterLayout
// @desc Called after the `chart` has been layed out. Note that this hook will not
// be called if the layout update has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeRender
// @desc Called before rendering `chart`. If any plugin returns `false`,
// the rendering is cancelled until another `render` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart rendering.
//
// @method IPlugin#afterRender
// @desc Called after the `chart` has been fully rendered (and animation completed). Note
// that this hook will not be called if the rendering has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeDraw
// @desc Called before drawing `chart` at every animation frame specified by the given
// easing value. If any plugin returns `false`, the frame drawing is cancelled until
// another `render` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Number} easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart drawing.
//
// @method IPlugin#afterDraw
// @desc Called after the `chart` has been drawn for the specific easing value. Note that
// this hook will not be called if the drawing has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Number} easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeDatasetsDraw
// @desc Called before drawing the `chart` datasets. If any plugin returns `false`,
// the datasets drawing is cancelled until another `render` is triggered.
// @param {Chart.Controller} chart - The chart instance.
// @param {Number} easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart datasets drawing.
//
// @method IPlugin#afterDatasetsDraw
// @desc Called after the `chart` datasets have been drawn. Note that this hook
// will not be called if the datasets drawing has been previously cancelled.
// @param {Chart.Controller} chart - The chart instance.
// @param {Number} easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeDatasetDraw
// @desc Called before drawing the `chart` dataset at the given `args.index` (datasets
// are drawn in the reverse order). If any plugin returns `false`, the datasets drawing
// is cancelled until another `render` is triggered.
// @param {Chart} chart - The chart instance.
// @param {Object} args - The call arguments.
// @param {Object} args.index - The dataset index.
// @param {Number} args.meta - The dataset metadata.
// @param {Number} args.easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
// @returns {Boolean} `false` to cancel the chart datasets drawing.
//
// @method IPlugin#afterDatasetDraw
// @desc Called after the `chart` datasets at the given `args.index` have been drawn
// (datasets are drawn in the reverse order). Note that this hook will not be called
// if the datasets drawing has been previously cancelled.
// @param {Chart} chart - The chart instance.
// @param {Object} args - The call arguments.
// @param {Object} args.index - The dataset index.
// @param {Number} args.meta - The dataset metadata.
// @param {Number} args.easingValue - The current animation value, between 0.0 and 1.0.
// @param {Object} options - The plugin options.
//
// @method IPlugin#beforeEvent
// @desc Called before processing the specified `event`. If any plugin returns `false`,
// the event will be discarded.
// @param {Chart.Controller} chart - The chart instance.
// @param {IEvent} event - The event object.
// @param {Object} options - The plugin options.
//
// @method IPlugin#afterEvent
// @desc Called after the `event` has been consumed. Note that this hook
// will not be called if the `event` has been previously discarded.
// @param {Chart.Controller} chart - The chart instance.
// @param {IEvent} event - The event object.
// @param {Object} options - The plugin options.
//
// @method IPlugin#resize
// @desc Called after the chart as been resized.
// @param {Chart.Controller} chart - The chart instance.
// @param {Number} size - The new canvas display size (eq. canvas.style width & height).
// @param {Object} options - The plugin options.
//
// @method IPlugin#destroy
// @desc Called after the chart as been destroyed.
// @param {Chart.Controller} chart - The chart instance.
// @param {Object} options - The plugin options.
