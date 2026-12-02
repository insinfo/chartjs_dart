// Port of Chart.js 2.6.0 `src/charts/Chart.Radar.js`.

import '../core/core_controller.dart';

/// JS `Chart.Radar(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Radar` delegates to it.
Chart chartRadar(Object? context, Map<String, dynamic> config) {
  config['type'] = 'radar';

  return Chart(context, config);
}
