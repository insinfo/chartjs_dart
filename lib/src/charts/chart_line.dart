// Port of Chart.js 2.6.0 `src/charts/Chart.Line.js`.

import '../core/core_controller.dart';

/// JS `Chart.Line(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Line` delegates to it.
Chart chartLine(Object? context, Map<String, dynamic> config) {
  config['type'] = 'line';

  return Chart(context, config);
}
