// Port of Chart.js 2.6.0 `test/specs/core.scaleService.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/scale_service.dart' as scaleService;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

  // Tests of the scale service
  group('Test the scale service', () {
    test('should update scale defaults', () {
      ensureChartInitialized();
      final defaults = <String, dynamic>{
        'testProp': true,
      };
      const type = 'my_test_type';
      // PORT NOTE: JS `var Constructor = function() { this.initialized = true; };`
      Scale constructor(Map<String, dynamic> configuration) {
        final scale = Scale(configuration);
        scale.setProperty('initialized', true);
        return scale;
      }

      scaleService.registerScaleType(type, constructor, defaults);

      // Should equal defaults but not be an identical object
      expect(scaleService.getScaleDefaults(type), containsPair('testProp', true));

      scaleService.updateScaleDefaults(type, <String, dynamic>{
        'testProp': 'red',
        'newProp': 42,
      });

      expect(scaleService.getScaleDefaults(type), allOf(containsPair('testProp', 'red'), containsPair('newProp', 42)));
    });
  });
}
