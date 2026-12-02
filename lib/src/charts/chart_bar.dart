// Port of Chart.js 2.6.0 `src/charts/Chart.Bar.js`.

import '../core/core_controller.dart';

/// JS `Chart.Bar(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Bar` delegates to it.
Chart chartBar(Object? context, Map<String, dynamic> config) {
  config['type'] = 'bar';

  return Chart(context, config);
}
