// Tests of ElementModel (not in Chart.js): it must behave like the
// `Map<String, dynamic>` (JS object) it replaces.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import 'support/chart_test_utils.dart';

ElementModel point(Map<String, dynamic> values) {
  final model = ElementModel(pointShape);
  values.forEach((key, value) => model[key] = value);
  return model;
}

void main() {
  setUpChartTests();

  group('ElementModel', () {
    test('is a map: present keys, null values and keys outside the shape', () {
      final model = ElementModel(pointShape)
        ..setSlot(PointSlots.x, 10)
        ..setSlot(PointSlots.skip, null);
      model['custom'] = 'value';

      expect(model['x'], 10);
      expect(model.slot(PointSlots.x), 10);
      expect(model['y'], isNull);
      expect(model.containsKey('skip'), isTrue, reason: 'present with a null value (JS undefined)');
      expect(model.containsKey('y'), isFalse);
      expect(model.containsKey('custom'), isTrue);
      expect(model.keys, <String>['x', 'skip', 'custom']);
      expect(model.length, 3);
      expect(model, equals(<String, dynamic>{'x': 10, 'skip': null, 'custom': 'value'}));

      expect(model.remove('x'), 10);
      expect(model.containsKey('x'), isFalse);
      expect(model.remove('custom'), 'value');
      expect(model.keys, <String>['skip']);

      model.clear();
      expect(model.isEmpty, isTrue);
    });

    test('copy() clones nested maps and lists, like helpers.clone', () {
      final model = point(<String, dynamic>{
        'x': 1,
        'backgroundColor': <dynamic>['red', 'blue'],
        'extra': <String, dynamic>{'a': 1},
      });
      final copy = model.copy();
      expect(copy, equals(model));
      expect(copy.shape, same(pointShape));
      expect(copy['backgroundColor'], isNot(same(model['backgroundColor'])));
      expect(copy['extra'], isNot(same(model['extra'])));
      copy['x'] = 2;
      expect(model['x'], 1);
    });

    test('transitions like a plain map model', () {
      Map<String, dynamic> run(Map<String, dynamic> Function(Map<String, dynamic>) make) {
        final element = Element(<String, dynamic>{
          '_model': make(<String, dynamic>{
            'x': 0,
            'y': 100,
            'radius': 3,
            'backgroundColor': 'rgb(0, 0, 0)',
            'pointStyle': 'circle',
            'skip': false,
            'custom': 10,
          }),
        });
        element.pivot();
        element.$model!
          ..['x'] = 100
          ..['y'] = double.nan
          ..['backgroundColor'] = 'rgb(255, 255, 0)'
          ..['pointStyle'] = 'rect'
          ..['hitRadius'] = 4 // added after pivot()
          ..['custom'] = 20
          ..['newKey'] = 'new';
        element.transition(0.25);
        return Map<String, dynamic>.of(element.$view!);
      }

      final expected = run((values) => values);
      final actual = run(point);
      expect(actual.keys.toSet(), expected.keys.toSet());
      for (final key in expected.keys) {
        final e = expected[key], a = actual[key];
        if (e is double && e.isNaN) {
          expect(a, isNaN, reason: key);
        } else {
          expect(a, e, reason: key);
        }
      }
      expect(actual['x'], 25);
      expect(actual['custom'], 12.5);
      expect(actual['backgroundColor'], 'rgb(64, 64, 0)');
    });

    test('controllers create models of the element shapes', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'labels': <dynamic>['a', 'b', 'c'],
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2, 3]
            },
          ],
        },
      });
      final model = chart.getDatasetMeta(0).data[1].$model!;
      expect(model, isA<ElementModel>());
      expect((model as ElementModel).shape, same(pointShape));
      expect(model.keys, containsAll(<String>['x', 'y', 'skip', 'controlPointNextX']));
      expect(model['skip'], isFalse);
    });
  });
}
