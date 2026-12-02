// Port of Chart.js 2.6.0 `src/charts/Chart.Bubble.js`.

import '../core/core_controller.dart';

/// JS `Chart.Bubble(context, config)`.
///
/// PORT NOTE: static members of [Chart] cannot be added from another
/// library: this is a top-level function, and `Chart.Bubble` delegates to it.
Chart chartBubble(Object? context, Map<String, dynamic> config) {
  config['type'] = 'bubble';

  return Chart(context, config);
}
