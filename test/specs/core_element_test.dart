// Port of Chart.js 2.6.0 `test/specs/core.element.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

  // Test the core element functionality
  group('Core element tests', () {
    test('should transition model properties', () {
      final element = Element(<String, dynamic>{
        '_model': <String, dynamic>{
          'numberProp': 0,
          'numberProp2': 100,
          '_underscoreProp': 0,
          'stringProp': 'abc',
          'objectProp': <String, dynamic>{
            'myObject': true,
          },
          'colorProp': 'rgb(0, 0, 0)',
        },
      });

      // First transition clones model into view
      element.transition(0.25);

      expect(element.$view, equals(element.$model));
      expect(element.$view!['objectProp'], same(element.$model!['objectProp'])); // not cloned

      element.$model!['numberProp'] = 100;
      element.$model!['numberProp2'] = 250;
      element.$model!['_underscoreProp'] = 200;
      element.$model!['stringProp'] = 'def';
      element.$model!['newStringProp'] = 'newString';
      element.$model!['colorProp'] = 'rgb(255, 255, 0)';

      element.transition(0.25);

      expect(
          element.$view,
          equals(<String, dynamic>{
            'numberProp': 25,
            'numberProp2': 137.5,
            '_underscoreProp': 0, // underscore props are not transition to a new value
            'stringProp': 'def',
            'newStringProp': 'newString',
            'objectProp': <String, dynamic>{
              'myObject': true,
            },
            'colorProp': 'rgb(64, 64, 0)',
          }));
    });
  });
}
