// Port of Chart.js 2.6.0 `src/core/core.js`.
//
// In JS this module creates the global `Chart` constructor and its
// `Chart.defaults` object. In Dart the `Chart` class lives in
// `core_controller.dart` (merged with `core.controller.js`); this library
// builds the initial `Chart.defaults` map.

import '../js_compat.dart';
import 'core_controller.dart';

/// Builds the initial value of `Chart.defaults` (JS `core.js`).
///
/// Globally expose the defaults to allow for user updating/changing
Map<String, dynamic> createCoreDefaults() {
  return <String, dynamic>{
    'global': <String, dynamic>{
      'responsive': true,
      'responsiveAnimationDuration': 0,
      'maintainAspectRatio': true,
      'events': <dynamic>['mousemove', 'mouseout', 'click', 'touchstart', 'touchmove'],
      'hover': <String, dynamic>{
        'onHover': null,
        'mode': 'nearest',
        'intersect': true,
        'animationDuration': 400,
      },
      'onClick': null,
      'defaultColor': 'rgba(0,0,0,0.1)',
      'defaultFontColor': '#666',
      'defaultFontFamily': "'Helvetica Neue', 'Helvetica', 'Arial', sans-serif",
      'defaultFontSize': 12,
      'defaultFontStyle': 'normal',
      'showLines': true,

      // Element defaults defined in element extensions
      'elements': <String, dynamic>{},

      // Legend callback string
      'legendCallback': (Chart chart) {
        final text = <String>[];
        text.add('<ul class="${chart.id}-legend">');
        final datasets = chart.data['datasets'] as List;
        for (var i = 0; i < datasets.length; i++) {
          final dataset = datasets[i] as Map;
          text.add('<li><span style="background-color:${jsToString(dataset['backgroundColor'])}"></span>');
          if (jsTruthy(dataset['label'])) {
            text.add(jsToString(dataset['label']));
          }
          text.add('</li>');
        }
        text.add('</ul>');

        return text.join('');
      },
    },
  };
}
