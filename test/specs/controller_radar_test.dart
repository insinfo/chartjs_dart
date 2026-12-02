// Port of Chart.js 2.6.0 `test/specs/controller.radar.tests.js`.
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

/// JS `spyOn(line, 'draw')` (the spy replaces `draw`, without calling through).
class _DrawSpyLine extends Line {
  _DrawSpyLine(Line original)
      : super(<String, dynamic>{
          '_chart': original.$chart,
          '_datasetIndex': original.$datasetIndex,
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

/// The line/point element options of the hover specs (fresh literals).
Map<String, dynamic> _hoverOptions() {
  return <String, dynamic>{
    'showLines': true,
    'elements': <String, dynamic>{
      'line': <String, dynamic>{
        'backgroundColor': 'rgb(255, 0, 0)',
        'borderCapStyle': 'round',
        'borderColor': 'rgb(0, 255, 0)',
        'borderDash': <dynamic>[],
        'borderDashOffset': 0.1,
        'borderJoinStyle': 'bevel',
        'borderWidth': 1.2,
        'fill': true,
        'skipNull': true,
        'tension': 0.1,
      },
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
  };
}

Map<String, dynamic> _data() {
  return <String, dynamic>{
    'datasets': <dynamic>[
      <String, dynamic>{
        'data': <dynamic>[10, 15, 0, 4],
      },
    ],
    'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
  };
}

void main() {
  setUpChartTests();

  // Test the polar area controller
  group('Radar controller tests', () {
    test('Should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.type, 'radar');
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 0);
      expect(meta.data, isEmpty);

      meta.controller!.updateIndex(1);
      expect(meta.controller!.index, 1);
    });

    test('Should create arc elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': _data(),
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.dataset, isA<Line>()); // line element
      expect(meta.data.length, 4); // 4 points created
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());
      expect(meta.data[2], isA<Point>());
      expect(meta.data[3], isA<Point>());
    });

    test('should draw all elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': _data(),
      });

      final meta = chart.getDatasetMeta(0);

      // PORT NOTE: `spyOn(element, 'draw')` -> elements replaced by spies.
      meta.dataset = _DrawSpyLine(meta.dataset! as Line);
      for (var i = 0; i < 4; i++) {
        meta.data[i] = _DrawSpyPoint(meta.data[i] as Point);
      }

      chart.update();

      expect((meta.dataset! as _DrawSpyLine).drawCalls, 1);
      expect((meta.data[0] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[1] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[2] as _DrawSpyPoint).drawCalls, 1);
      expect((meta.data[3] as _DrawSpyPoint).drawCalls, 1);
    });

    test('should update elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': _data(),
        'options': <String, dynamic>{
          'showLines': true,
          'elements': <String, dynamic>{
            'line': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderCapStyle': 'round',
              'borderColor': 'rgb(0, 255, 0)',
              'borderDash': <dynamic>[],
              'borderDashOffset': 0.1,
              'borderJoinStyle': 'bevel',
              'borderWidth': 1.2,
              'fill': true,
              'tension': 0.1,
            },
            'point': <String, dynamic>{
              'backgroundColor': Chart.defaults['global']['defaultColor'],
              'borderWidth': 1,
              'borderColor': Chart.defaults['global']['defaultColor'],
              'hitRadius': 1,
              'hoverRadius': 4,
              'hoverBorderWidth': 1,
              'radius': 3,
              'pointStyle': 'circle',
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(0);

      meta.controller!.reset(); // reset first

      // Line element
      expect(
          meta.dataset!.$model,
          _objectContaining(<String, dynamic>{
            'backgroundColor': 'rgb(255, 0, 0)',
            'borderCapStyle': 'round',
            'borderColor': 'rgb(0, 255, 0)',
            'borderDash': <dynamic>[],
            'borderDashOffset': 0.1,
            'borderJoinStyle': 'bevel',
            'borderWidth': 1.2,
            'fill': true,
            'tension': 0.1,
          }));

      void checkPoints(List<Map<String, num>> expecteds, Map<String, dynamic> containing) {
        for (var i = 0; i < expecteds.length; i++) {
          final expected = expecteds[i];
          final model = meta.data[i].$model!;
          expect(model['x'], closeToPixel(expected['x']!));
          expect(model['y'], closeToPixel(expected['y']!));
          if (expected.containsKey('cppx')) {
            expect(model['controlPointPreviousX'], closeToPixel(expected['cppx']!));
            expect(model['controlPointPreviousY'], closeToPixel(expected['cppy']!));
            expect(model['controlPointNextX'], closeToPixel(expected['cpnx']!));
            expect(model['controlPointNextY'], closeToPixel(expected['cpny']!));
          }
          expect(model, _objectContaining(containing));
        }
      }

      checkPoints(<Map<String, num>>[
        {'x': 256, 'y': 272, 'cppx': 256, 'cppy': 272, 'cpnx': 256, 'cpny': 272},
        {'x': 256, 'y': 272, 'cppx': 256, 'cppy': 272, 'cpnx': 256, 'cpny': 272},
        {'x': 256, 'y': 272, 'cppx': 256, 'cppy': 272, 'cpnx': 256, 'cpny': 272},
        {'x': 256, 'y': 272, 'cppx': 256, 'cppy': 272, 'cpnx': 256, 'cpny': 272},
      ], <String, dynamic>{
        'backgroundColor': Chart.defaults['global']['defaultColor'],
        'borderWidth': 1,
        'borderColor': Chart.defaults['global']['defaultColor'],
        'hitRadius': 1,
        'radius': 3,
        'pointStyle': 'circle',
        'skip': false,
        'tension': 0.1,
      });

      // Now update controller and ensure proper updates
      meta.controller!.update();

      checkPoints(<Map<String, num>>[
        {'x': 256, 'y': 133, 'cppx': 246, 'cppy': 133, 'cpnx': 272, 'cpny': 133},
        {'x': 464, 'y': 272, 'cppx': 464, 'cppy': 264, 'cpnx': 464, 'cpny': 278},
        {'x': 256, 'y': 272, 'cppx': 276.9, 'cppy': 272, 'cpnx': 250.4, 'cpny': 272},
        {'x': 200, 'y': 272, 'cppx': 200, 'cppy': 275, 'cpnx': 200, 'cpny': 261},
      ], <String, dynamic>{
        'backgroundColor': Chart.defaults['global']['defaultColor'],
        'borderWidth': 1,
        'borderColor': Chart.defaults['global']['defaultColor'],
        'hitRadius': 1,
        'radius': 3,
        'pointStyle': 'circle',
        'skip': false,
        'tension': 0.1,
      });

      // Use dataset level styles for lines & points
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['lineTension'] = 0;
      dataset['backgroundColor'] = 'rgb(98, 98, 98)';
      dataset['borderColor'] = 'rgb(8, 8, 8)';
      dataset['borderWidth'] = 0.55;
      dataset['borderCapStyle'] = 'butt';
      dataset['borderDash'] = <dynamic>[2, 3];
      dataset['borderDashOffset'] = 7;
      dataset['borderJoinStyle'] = 'miter';
      dataset['fill'] = false;

      // point styles
      dataset['pointRadius'] = 22;
      dataset['hitRadius'] = 3.3;
      dataset['pointBackgroundColor'] = 'rgb(128, 129, 130)';
      dataset['pointBorderColor'] = 'rgb(56, 57, 58)';
      dataset['pointBorderWidth'] = 1.123;

      meta.controller!.update();

      expect(
          meta.dataset!.$model,
          _objectContaining(<String, dynamic>{
            'backgroundColor': 'rgb(98, 98, 98)',
            'borderCapStyle': 'butt',
            'borderColor': 'rgb(8, 8, 8)',
            'borderDash': <dynamic>[2, 3],
            'borderDashOffset': 7,
            'borderJoinStyle': 'miter',
            'borderWidth': 0.55,
            'fill': false,
            'tension': 0,
          }));

      // Since tension is now 0, we don't care about the control points
      checkPoints(<Map<String, num>>[
        {'x': 256, 'y': 133},
        {'x': 464, 'y': 272},
        {'x': 256, 'y': 272},
        {'x': 200, 'y': 272},
      ], <String, dynamic>{
        'backgroundColor': 'rgb(128, 129, 130)',
        'borderWidth': 1.123,
        'borderColor': 'rgb(56, 57, 58)',
        'hitRadius': 3.3,
        'radius': 22,
        'pointStyle': 'circle',
        'skip': false,
        'tension': 0,
      });

      // Use custom styles for lines & first point
      meta.dataset!.custom = <String, dynamic>{
        'tension': 0.25,
        'backgroundColor': 'rgb(55, 55, 54)',
        'borderColor': 'rgb(8, 7, 6)',
        'borderWidth': 0.3,
        'borderCapStyle': 'square',
        'borderDash': <dynamic>[4, 3],
        'borderDashOffset': 4.4,
        'borderJoinStyle': 'round',
        'fill': true,
      };

      // point styles
      meta.data[0].custom = <String, dynamic>{
        'radius': 2.2,
        'backgroundColor': 'rgb(0, 1, 3)',
        'borderColor': 'rgb(4, 6, 8)',
        'borderWidth': 0.787,
        'tension': 0.15,
        'skip': true,
        'hitRadius': 5,
      };

      meta.controller!.update();

      expect(
          meta.dataset!.$model,
          _objectContaining(<String, dynamic>{
            'backgroundColor': 'rgb(55, 55, 54)',
            'borderCapStyle': 'square',
            'borderColor': 'rgb(8, 7, 6)',
            'borderDash': <dynamic>[4, 3],
            'borderDashOffset': 4.4,
            'borderJoinStyle': 'round',
            'borderWidth': 0.3,
            'fill': true,
            'tension': 0.25,
          }));

      expect(meta.data[0].$model!['x'], closeToPixel(256));
      expect(meta.data[0].$model!['y'], closeToPixel(133));
      expect(meta.data[0].$model!['controlPointPreviousX'], closeToPixel(241));
      expect(meta.data[0].$model!['controlPointPreviousY'], closeToPixel(133));
      expect(meta.data[0].$model!['controlPointNextX'], closeToPixel(281));
      expect(meta.data[0].$model!['controlPointNextY'], closeToPixel(133));
      expect(
          meta.data[0].$model,
          _objectContaining(<String, dynamic>{
            'radius': 2.2,
            'backgroundColor': 'rgb(0, 1, 3)',
            'borderColor': 'rgb(4, 6, 8)',
            'borderWidth': 0.787,
            'tension': 0.15,
            'skip': true,
            'hitRadius': 5,
          }));
    });

    test('should set point hover styles', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': _data(),
        'options': _hoverOptions(),
      });

      final meta = chart.getDatasetMeta(0);

      meta.controller!.update(); // reset first

      final point = meta.data[0];

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(229, 230, 0)');
      expect(point.$model!['borderColor'], 'rgb(230, 230, 230)');
      expect(point.$model!['borderWidth'], 1);
      expect(point.$model!['radius'], 4);

      // Can set hover style per dataset
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['pointHoverRadius'] = 3.3;
      dataset['pointHoverBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['pointHoverBorderColor'] = 'rgb(123, 125, 127)';
      dataset['pointHoverBorderWidth'] = 2.1;

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 3.3);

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
        'type': 'radar',
        'data': _data(),
        'options': _hoverOptions(),
      });

      final meta = chart.getDatasetMeta(0);

      meta.controller!.update(); // reset first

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
      expect(point.$model!['radius'], 1.01);

      // Can set hover style per dataset
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['pointRadius'] = 3.3;
      dataset['pointBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['pointBorderColor'] = 'rgb(123, 125, 127)';
      dataset['pointBorderWidth'] = 2.1;

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 3.3);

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

    test('should allow pointBorderWidth to be set to 0', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
              'pointBorderWidth': 0,
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(0);
      final point = meta.data[0];
      expect(point.$model!['borderWidth'], 0);
    });

    test('should use the pointRadius setting over the radius setting', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, 4],
              'pointRadius': 10,
              'radius': 15,
            },
            <String, dynamic>{
              'data': <dynamic>[20, 20, 20, 20],
              'radius': 20,
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta0 = chart.getDatasetMeta(0);
      final meta1 = chart.getDatasetMeta(1);
      expect(meta0.data[0].$model!['radius'], 10);
      expect(meta1.data[0].$model!['radius'], 20);
    });
  });
}
