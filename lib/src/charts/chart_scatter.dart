// Port of Chart.js 2.6.0 `src/charts/Chart.Scatter.js`.

import '../controllers/controller_line.dart';
import '../core/core_controller.dart';
import '../js_compat.dart';

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.scatter` and `Chart.controllers.scatter`.
void initChartScatter() {
  final defaultConfig = <String, dynamic>{
    'hover': <String, dynamic>{
      'mode': 'single',
    },

    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear', // scatter should not use a category axis
          'position': 'bottom',
          'id': 'x-axis-1', // need an ID so datasets can reference the scale
        },
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear',
          'position': 'left',
          'id': 'y-axis-1',
        },
      ],
    },

    'tooltips': <String, dynamic>{
      'callbacks': <String, dynamic>{
        'title': () {
          // Title doesn't make sense for scatter since we format the data as a point
          return '';
        },
        'label': (dynamic tooltipItem) {
          final item = tooltipItem as Map;
          return '(${jsToString(item['xLabel'])}, ${jsToString(item['yLabel'])})';
        },
      },
    },
  };

  // Register the default config for this type
  Chart.defaults['scatter'] = defaultConfig;

  // Scatter charts use line controllers
  Chart.controllers['scatter'] = LineController.new;
}

/// JS `Chart.Scatter(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Scatter` delegates to it.
Chart chartScatter(Object? context, Map<String, dynamic> config) {
  config['type'] = 'scatter';
  return Chart(context, config);
}
