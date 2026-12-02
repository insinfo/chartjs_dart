// Port of Chart.js 2.6.0 `src/core/core.scaleService.js`.
//
// `Chart.scaleService` is a namespace object in JS; here it is this library,
// imported with a prefix: `import 'core_scale_service.dart' as scaleService;`.

import 'core_controller.dart';
import 'core_helpers.dart' as helpers;
import 'core_layout_service.dart' as layoutService;
import 'core_scale.dart';

/// Creates a scale from its configuration `{id, options, ctx, chart}`
/// (JS `new scaleClass({...})`).
typedef ScaleConstructor = Scale Function(Map<String, dynamic> configuration);

// Scale registration object. Extensions can register new scale types (such as log or DB scales) and then
// use the new chart options to grab the correct scale

/// JS `Chart.scaleService.constructors`.
final Map<String, ScaleConstructor> constructors = <String, ScaleConstructor>{};

// Use a registration function so that we can move to an ES6 map when we no longer need to support
// old browsers

/// JS `Chart.scaleService.defaults`: Scale config defaults.
final Map<String, Map<String, dynamic>> defaults = <String, Map<String, dynamic>>{};

/// JS `Chart.scaleService.registerScaleType(type, scaleConstructor, defaults)`.
void registerScaleType(String type, ScaleConstructor scaleConstructor, Map? scaleDefaults) {
  constructors[type] = scaleConstructor;
  defaults[type] = helpers.clone(scaleDefaults);
}

/// JS `Chart.scaleService.getScaleConstructor(type)`.
ScaleConstructor? getScaleConstructor(Object? type) {
  return constructors[type];
}

/// JS `Chart.scaleService.getScaleDefaults(type)`.
Map<String, dynamic> getScaleDefaults(Object? type) {
  // Return the scale defaults merged with the global settings so that we always use the latest ones
  return defaults.containsKey(type)
      ? helpers.scaleMerge(Chart.defaults['scale'] as Map?, defaults[type])
      : <String, dynamic>{};
}

/// JS `Chart.scaleService.updateScaleDefaults(type, additions)`.
void updateScaleDefaults(String type, Map additions) {
  if (defaults.containsKey(type)) {
    defaults[type] = helpers.extend(defaults[type]!, additions);
  }
}

/// JS `Chart.scaleService.addScalesToLayout(chart)`.
void addScalesToLayout(Chart chart) {
  // Adds each scale to the chart.boxes array to be sized accordingly
  helpers.each(chart.scales, (Object? s) {
    final scale = s as Scale;
    // Set ILayoutItem parameters for backwards compatibility
    scale.fullWidth = scale.options['fullWidth'] as bool?;
    scale.position = scale.options['position'] as String?;
    scale.weight = scale.options['weight'] as num?;
    layoutService.addBox(chart, scale);
  });
}
