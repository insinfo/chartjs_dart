// Port of Chart.js 2.6.0 `src/charts/Chart.Doughnut.js`.

import '../core/core_controller.dart';

/// JS `Chart.Doughnut(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Doughnut` delegates to it.
Chart chartDoughnut(Object? context, Map<String, dynamic> config) {
  config['type'] = 'doughnut';

  return Chart(context, config);
}
