// Port of Chart.js 2.6.0 `src/charts/Chart.PolarArea.js`.

import '../core/core_controller.dart';

/// JS `Chart.PolarArea(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.PolarArea` delegates to it.
Chart chartPolarArea(Object? context, Map<String, dynamic> config) {
  config['type'] = 'polarArea';

  return Chart(context, config);
}
