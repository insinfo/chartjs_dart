// Port of Chart.js 2.6.0 `test/specs/controller.doughnut.tests.js`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map<String, dynamic> expected) =>
    allOf(expected.entries.map((e) => containsPair(e.key, e.value)).toList());

/// JS `toBeCloseTo(expected, precision)` (jasmine 2:
/// `|expected - actual| < 10^-precision / 2`).
Matcher _closeTo(num expected, int precision) => closeTo(expected, math.pow(10, -precision) / 2);

/// JS `spyOn(arc, 'draw')` (the spy replaces `draw`, without calling through).
class _DrawSpyArc extends Arc {
  _DrawSpyArc(Arc original)
      : super(<String, dynamic>{
          '_chart': original.$chart,
          '_datasetIndex': original.$datasetIndex,
          '_index': original.$index,
        }) {
    $model = original.$model;
    $view = original.$view;
  }

  int drawCalls = 0;

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    drawCalls++;
  }
}

void main() {
  setUpChartTests();

  // Test the bar controller
  group('Doughnut controller tests', () {
    test('should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.type, 'doughnut');
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 0);
      expect(meta.data, isEmpty);

      meta.controller!.updateIndex(1);
      expect(meta.controller!.index, 1);
    });

    test('should create arc elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.data.length, 4); // 4 rectangles created
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());
      expect(meta.data[2], isA<Arc>());
      expect(meta.data[3], isA<Arc>());
    });

    test('should set the innerRadius to 0 if the config option is 0', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'pie',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      expect(chart.innerRadius, 0);
    });

    test('should reset and update elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2, 3, 4],
              'hidden': true,
            },
            <String, dynamic>{
              'data': <dynamic>[5, 6, 0, 7],
            },
            <String, dynamic>{
              'data': <dynamic>[8, 9, 10, 11],
            },
          ],
          'labels': <dynamic>['label0', 'label1', 'label2', 'label3'],
        },
        'options': <String, dynamic>{
          'animation': <String, dynamic>{
            'animateRotate': true,
            'animateScale': false,
          },
          'cutoutPercentage': 50,
          'rotation': math.pi * -0.5,
          'circumference': math.pi * 2.0,
          'elements': <String, dynamic>{
            'arc': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(1);
      final labels = chart.data['labels'] as List;

      meta.controller!.reset(); // reset first

      expect(meta.data.length, 4);

      final resetExpecteds = <Map<String, num>>[
        {'c': 0},
        {'c': 0},
        {'c': 0},
        {'c': 0},
      ];
      for (var i = 0; i < resetExpecteds.length; i++) {
        final expected = resetExpecteds[i];
        final model = meta.data[i].$model!;
        expect(model['x'], closeToPixel(256));
        expect(model['y'], closeToPixel(272));
        expect(model['outerRadius'], closeToPixel(239));
        expect(model['innerRadius'], closeToPixel(179));
        expect(model['circumference'], _closeTo(expected['c']!, 8));
        expect(
            model,
            _objectContaining(<String, dynamic>{
              'startAngle': math.pi * -0.5,
              'endAngle': math.pi * -0.5,
              'label': labels[i],
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            }));
      }

      chart.update();

      final expecteds = <Map<String, num>>[
        {'c': 1.7453292519, 's': -1.5707963267, 'e': 0.1745329251},
        {'c': 2.0943951023, 's': 0.1745329251, 'e': 2.2689280275},
        {'c': 0, 's': 2.2689280275, 'e': 2.2689280275},
        {'c': 2.4434609527, 's': 2.2689280275, 'e': 4.7123889803},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        final model = meta.data[i].$model!;
        expect(model['x'], closeToPixel(256));
        expect(model['y'], closeToPixel(272));
        expect(model['outerRadius'], closeToPixel(239));
        expect(model['innerRadius'], closeToPixel(179));
        expect(model['circumference'], _closeTo(expected['c']!, 8));
        expect(model['startAngle'], _closeTo(expected['s']!, 8));
        expect(model['endAngle'], _closeTo(expected['e']!, 8));
        expect(
            model,
            _objectContaining(<String, dynamic>{
              'label': labels[i],
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            }));
      }

      // Change the amount of data and ensure that arcs are updated accordingly
      ((chart.data['datasets'] as List)[1] as Map)['data'] = <dynamic>[1, 2]; // remove 2 elements from dataset 0
      chart.update();

      expect(meta.data.length, 2);
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());

      // Add data
      ((chart.data['datasets'] as List)[1] as Map)['data'] = <dynamic>[1, 2, 3, 4];
      chart.update();

      expect(meta.data.length, 4);
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());
      expect(meta.data[2], isA<Arc>());
      expect(meta.data[3], isA<Arc>());
    });

    test('should rotate and limit circumference', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[2, 4],
              'hidden': true,
            },
            <String, dynamic>{
              'data': <dynamic>[1, 3],
            },
            <String, dynamic>{
              'data': <dynamic>[1, 0],
            },
          ],
          'labels': <dynamic>['label0', 'label1'],
        },
        'options': <String, dynamic>{
          'cutoutPercentage': 50,
          'rotation': math.pi,
          'circumference': math.pi * 0.5,
          'elements': <String, dynamic>{
            'arc': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(1);

      expect(meta.data.length, 2);

      // Only startAngle, endAngle and circumference should be different.
      final expecteds = <Map<String, num>>[
        {'c': math.pi / 8, 's': math.pi, 'e': math.pi + math.pi / 8},
        {'c': 3 * math.pi / 8, 's': math.pi + math.pi / 8, 'e': math.pi + math.pi / 2},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        final model = meta.data[i].$model!;
        expect(model['x'], closeToPixel(495));
        expect(model['y'], closeToPixel(511));
        expect(model['outerRadius'], closeToPixel(478));
        expect(model['innerRadius'], closeToPixel(359));
        expect(model['circumference'], _closeTo(expected['c']!, 8));
        expect(model['startAngle'], _closeTo(expected['s']!, 8));
        expect(model['endAngle'], _closeTo(expected['e']!, 8));
      }
    });

    test('should draw all arcs', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
            },
          ],
          'labels': <dynamic>['label0', 'label1', 'label2', 'label3'],
        },
      });

      final meta = chart.getDatasetMeta(0);

      // PORT NOTE: `spyOn(meta.data[i], 'draw')` -> elements replaced by spies.
      for (var i = 0; i < 4; i++) {
        meta.data[i] = _DrawSpyArc(meta.data[i] as Arc);
      }

      chart.update();

      expect((meta.data[0] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[1] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[2] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[3] as _DrawSpyArc).drawCalls, 1);
    });

    test('should set the hover style of an arc', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
            },
          ],
          'labels': <dynamic>['label0', 'label1', 'label2', 'label3'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'arc': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(0);
      final arc = meta.data[0];
      final dataset = (chart.data['datasets'] as List)[0] as Map;

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(230, 0, 0)');
      expect(arc.$model!['borderColor'], 'rgb(0, 0, 230)');
      expect(arc.$model!['borderWidth'], 2);

      // Set a dataset style to take precedence
      dataset['hoverBackgroundColor'] = 'rgb(9, 9, 9)';
      dataset['hoverBorderColor'] = 'rgb(18, 18, 18)';
      dataset['hoverBorderWidth'] = 1.56;

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(9, 9, 9)');
      expect(arc.$model!['borderColor'], 'rgb(18, 18, 18)');
      expect(arc.$model!['borderWidth'], 1.56);

      // Dataset styles can be an array
      dataset['hoverBackgroundColor'] = <dynamic>['rgb(255, 255, 255)', 'rgb(9, 9, 9)'];
      dataset['hoverBorderColor'] = <dynamic>['rgb(18, 18, 18)'];
      dataset['hoverBorderWidth'] = <dynamic>[0.1, 1.56];

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(255, 255, 255)');
      expect(arc.$model!['borderColor'], 'rgb(18, 18, 18)');
      expect(arc.$model!['borderWidth'], 0.1);

      // Element custom styles also work
      arc.custom = <String, dynamic>{
        'hoverBackgroundColor': 'rgb(7, 7, 7)',
        'hoverBorderColor': 'rgb(17, 17, 17)',
        'hoverBorderWidth': 3.14159,
      };

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(7, 7, 7)');
      expect(arc.$model!['borderColor'], 'rgb(17, 17, 17)');
      expect(arc.$model!['borderWidth'], 3.14159);
    });

    test('should unset the hover style of an arc', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'doughnut',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
            },
          ],
          'labels': <dynamic>['label0', 'label1', 'label2', 'label3'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'arc': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(0);
      final arc = meta.data[0];
      final dataset = (chart.data['datasets'] as List)[0] as Map;

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(255, 0, 0)');
      expect(arc.$model!['borderColor'], 'rgb(0, 0, 255)');
      expect(arc.$model!['borderWidth'], 2);

      // Set a dataset style to take precedence
      dataset['backgroundColor'] = 'rgb(9, 9, 9)';
      dataset['borderColor'] = 'rgb(18, 18, 18)';
      dataset['borderWidth'] = 1.56;

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(9, 9, 9)');
      expect(arc.$model!['borderColor'], 'rgb(18, 18, 18)');
      expect(arc.$model!['borderWidth'], 1.56);

      // Dataset styles can be an array
      dataset['backgroundColor'] = <dynamic>['rgb(255, 255, 255)', 'rgb(9, 9, 9)'];
      dataset['borderColor'] = <dynamic>['rgb(18, 18, 18)'];
      dataset['borderWidth'] = <dynamic>[0.1, 1.56];

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(255, 255, 255)');
      expect(arc.$model!['borderColor'], 'rgb(18, 18, 18)');
      expect(arc.$model!['borderWidth'], 0.1);

      // Element custom styles also work
      arc.custom = <String, dynamic>{
        'backgroundColor': 'rgb(7, 7, 7)',
        'borderColor': 'rgb(17, 17, 17)',
        'borderWidth': 3.14159,
      };

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(7, 7, 7)');
      expect(arc.$model!['borderColor'], 'rgb(17, 17, 17)');
      expect(arc.$model!['borderWidth'], 3.14159);
    });
  });
}
