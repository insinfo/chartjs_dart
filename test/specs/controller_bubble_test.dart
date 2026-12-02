// Port of Chart.js 2.6.0 `test/specs/controller.bubble.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map<String, dynamic> expected) =>
    allOf(expected.entries.map((e) => containsPair(e.key, e.value)).toList());

/// JS `spyOn(point, 'draw')` (the spy replaces `draw`, without calling through).
class _DrawSpyPoint extends Point {
  _DrawSpyPoint(Point original)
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

  // Test the bubble controller
  group('Bubble controller tests', () {
    test('should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.type, 'bubble');
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 0);
      expect(meta.data, isEmpty);

      meta.controller!.updateIndex(1);
      expect(meta.controller!.index, 1);
    });

    test('should use the first scale IDs if the dataset does not specify them', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'firstXScaleID'},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'firstYScaleID'},
            ],
          },
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.xAxisID, 'firstXScaleID');
      expect(meta.yAxisID, 'firstYScaleID');
    });

    test('should create point elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
            },
          ],
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.data.length, 4); // 4 points created
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());
      expect(meta.data[2], isA<Point>());
      expect(meta.data[3], isA<Point>());
    });

    test('should draw all elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
            },
          ],
        },
        'options': <String, dynamic>{
          'animation': false,
          'showLines': true,
        },
      });

      final meta = chart.getDatasetMeta(0);

      // PORT NOTE: `spyOn(meta.data[i], 'draw')` -> elements replaced by spies.
      for (var i = 0; i < 4; i++) {
        meta.data[i] = _DrawSpyPoint(meta.data[i] as Point);
      }

      chart.update();

      expect((meta.data[0] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[1] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[2] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[3] as _DrawSpyPoint).drawCalls, 1);
    });

    test('should update elements when modifying style', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 10, 'r': 5},
                <String, dynamic>{'x': -15, 'y': -10, 'r': 1},
                <String, dynamic>{'x': 0, 'y': -9, 'r': 2},
                <String, dynamic>{'x': -4, 'y': 10, 'r': 1},
              ],
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'category'},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'linear'},
            ],
          },
        },
      });

      final meta = chart.getDatasetMeta(0);

      final expecteds = <Map<String, num>>[
        {'r': 5, 'x': 28, 'y': 32},
        {'r': 1, 'x': 183, 'y': 484},
        {'r': 2, 'x': 338, 'y': 461},
        {'r': 1, 'x': 492, 'y': 32},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        expect(meta.data[i].$model!['radius'], expected['r']);
        expect(meta.data[i].$model!['x'], closeToPixel(expected['x']!));
        expect(meta.data[i].$model!['y'], closeToPixel(expected['y']!));
        expect(
            meta.data[i].$model,
            _objectContaining(<String, dynamic>{
              'backgroundColor': Chart.defaults['global']['defaultColor'],
              'borderColor': Chart.defaults['global']['defaultColor'],
              'borderWidth': 1,
              'hitRadius': 1,
              'skip': false,
            }));
      }

      // Use dataset level styles for lines & points
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['backgroundColor'] = 'rgb(98, 98, 98)';
      dataset['borderColor'] = 'rgb(8, 8, 8)';
      dataset['borderWidth'] = 0.55;

      // point styles
      dataset['radius'] = 22;
      dataset['hitRadius'] = 3.3;

      chart.update();

      for (var i = 0; i < 4; ++i) {
        expect(
            meta.data[i].$model,
            _objectContaining(<String, dynamic>{
              'backgroundColor': 'rgb(98, 98, 98)',
              'borderColor': 'rgb(8, 8, 8)',
              'borderWidth': 0.55,
              'hitRadius': 3.3,
              'skip': false,
            }));
      }

      // point styles
      meta.data[0].custom = <String, dynamic>{
        'radius': 2.2,
        'backgroundColor': 'rgb(0, 1, 3)',
        'borderColor': 'rgb(4, 6, 8)',
        'borderWidth': 0.787,
        'tension': 0.15,
        'hitRadius': 5,
        'skip': true,
      };

      chart.update();

      expect(
          meta.data[0].$model,
          _objectContaining(<String, dynamic>{
            'backgroundColor': 'rgb(0, 1, 3)',
            'borderColor': 'rgb(4, 6, 8)',
            'borderWidth': 0.787,
            'hitRadius': 5,
            'skip': true,
          }));
    });

    test('should handle number of data point changes in update', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 10, 'r': 5},
                <String, dynamic>{'x': -15, 'y': -10, 'r': 1},
                <String, dynamic>{'x': 0, 'y': -9, 'r': 2},
                <String, dynamic>{'x': -4, 'y': 10, 'r': 1},
              ],
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.data.length, 4);

      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[
        <String, dynamic>{'x': 1, 'y': 1, 'r': 10},
        <String, dynamic>{'x': 10, 'y': 5, 'r': 2},
      ]; // remove 2 items

      chart.update();

      expect(meta.data.length, 2);
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());

      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[
        <String, dynamic>{'x': 10, 'y': 10, 'r': 5},
        <String, dynamic>{'x': -15, 'y': -10, 'r': 1},
        <String, dynamic>{'x': 0, 'y': -9, 'r': 2},
        <String, dynamic>{'x': -4, 'y': 10, 'r': 1},
        <String, dynamic>{'x': -5, 'y': 0, 'r': 3},
      ]; // add 3 items

      chart.update();

      expect(meta.data.length, 5);
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());
      expect(meta.data[2], isA<Point>());
      expect(meta.data[3], isA<Point>());
      expect(meta.data[4], isA<Point>());
    });

    test('should set hover styles', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 10, 'r': 5},
                <String, dynamic>{'x': -15, 'y': -10, 'r': 1},
                <String, dynamic>{'x': 0, 'y': -9, 'r': 2},
                <String, dynamic>{'x': -4, 'y': 10, 'r': 1},
              ],
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'point': <String, dynamic>{
              'backgroundColor': 'rgb(255, 255, 0)',
              'borderWidth': 1,
              'borderColor': 'rgb(255, 255, 255)',
              'hitRadius': 1,
              'hoverRadius': 4,
              'hoverBorderWidth': 1,
              'radius': 3,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(0);
      final point = meta.data[0];

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(229, 230, 0)');
      expect(point.$model!['borderColor'], 'rgb(230, 230, 230)');
      expect(point.$model!['borderWidth'], 1);
      expect(point.$model!['radius'], 9);

      // Can set hover style per dataset
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['hoverRadius'] = 3.3;
      dataset['hoverBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['hoverBorderColor'] = 'rgb(123, 125, 127)';
      dataset['hoverBorderWidth'] = 2.1;

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 8.3);

      // Custom style
      point.custom = <String, dynamic>{
        'hoverRadius': 4.4,
        'hoverBorderWidth': 5.5,
        'hoverBackgroundColor': 'rgb(0, 0, 0)',
        'hoverBorderColor': 'rgb(10, 10, 10)',
      };

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(0, 0, 0)');
      expect(point.$model!['borderColor'], 'rgb(10, 10, 10)');
      expect(point.$model!['borderWidth'], 5.5);
      expect(point.$model!['radius'], 4.4);
    });

    test('should remove hover styles', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bubble',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 10, 'r': 5},
                <String, dynamic>{'x': -15, 'y': -10, 'r': 1},
                <String, dynamic>{'x': 0, 'y': -9, 'r': 2},
                <String, dynamic>{'x': -4, 'y': 10, 'r': 1},
              ],
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'point': <String, dynamic>{
              'backgroundColor': 'rgb(255, 255, 0)',
              'borderWidth': 1,
              'borderColor': 'rgb(255, 255, 255)',
              'hitRadius': 1,
              'hoverRadius': 4,
              'hoverBorderWidth': 1,
              'radius': 3,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(0);
      final point = meta.data[0];

      final pointOptions = (chart.options['elements'] as Map)['point'] as Map;
      pointOptions['backgroundColor'] = 'rgb(45, 46, 47)';
      pointOptions['borderColor'] = 'rgb(50, 51, 52)';
      pointOptions['borderWidth'] = 10.1;
      pointOptions['radius'] = 1.01;

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(45, 46, 47)');
      expect(point.$model!['borderColor'], 'rgb(50, 51, 52)');
      expect(point.$model!['borderWidth'], 10.1);
      expect(point.$model!['radius'], 5);

      // Can set hover style per dataset
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['radius'] = 3.3;
      dataset['backgroundColor'] = 'rgb(77, 79, 81)';
      dataset['borderColor'] = 'rgb(123, 125, 127)';
      dataset['borderWidth'] = 2.1;

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 5);

      // Custom style
      point.custom = <String, dynamic>{
        'radius': 4.4,
        'borderWidth': 5.5,
        'backgroundColor': 'rgb(0, 0, 0)',
        'borderColor': 'rgb(10, 10, 10)',
      };

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(0, 0, 0)');
      expect(point.$model!['borderColor'], 'rgb(10, 10, 10)');
      expect(point.$model!['borderWidth'], 5.5);
      expect(point.$model!['radius'], 4.4);
    });
  });
}
