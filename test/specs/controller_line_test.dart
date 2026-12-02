// Port of Chart.js 2.6.0 `test/specs/controller.line.tests.js`.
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
    $children = original.$children;
    $scale = original.$scale;
  }

  int drawCalls = 0;

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    drawCalls++;
  }
}

/// PORT NOTE: `spyOn(meta.dataset, 'draw')` + `spyOn(meta.data[i], 'draw')`:
/// the elements are replaced by spies.
void _spyOnDraws(ChartMeta meta) {
  meta.dataset = _DrawSpyLine(meta.dataset! as Line);
  for (var i = 0; i < meta.data.length; i++) {
    meta.data[i] = _DrawSpyPoint(meta.data[i] as Point);
  }
}

int _pointDrawCalls(ChartMeta meta, int i) => (meta.data[i] as _DrawSpyPoint).drawCalls;

Map _dataset(Chart chart, int i) => (chart.data['datasets'] as List)[i] as Map;

void _expectPositions(ChartMeta meta, List<Map<String, num>> expecteds) {
  for (var i = 0; i < expecteds.length; i++) {
    final values = expecteds[i];
    expect(meta.data[i].$model!['x'], closeToPixel(values['x']!));
    expect(meta.data[i].$model!['y'], closeToPixel(values['y']!));
  }
}

void main() {
  setUpChartTests();

  // Test the line controller
  group('Line controller tests', () {
    test('should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.type, 'line');
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 0);
      expect(meta.data, isEmpty);

      meta.controller!.updateIndex(1);
      expect(meta.controller!.index, 1);
    });

    test('Should use the first scale IDs if the dataset does not specify them', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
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

    test('Should create line elements and point elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(0);
      expect(meta.data.length, 4); // 4 points created
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());
      expect(meta.data[2], isA<Point>());
      expect(meta.data[3], isA<Point>());
      expect(meta.dataset, isA<Line>()); // 1 line element
    });

    test('should draw all elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'showLines': true,
        },
      });

      final meta = chart.getDatasetMeta(0);
      _spyOnDraws(meta);

      chart.update();

      expect(_pointDrawCalls(meta, 0), 1);
      expect(_pointDrawCalls(meta, 1), 1);
      expect(_pointDrawCalls(meta, 2), 1);
      expect(_pointDrawCalls(meta, 3), 1);
    });

    test('should draw all elements except lines', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'showLines': false,
        },
      });

      final meta = chart.getDatasetMeta(0);
      _spyOnDraws(meta);

      chart.update();

      expect((meta.dataset! as _DrawSpyLine).drawCalls, 0);
      expect(_pointDrawCalls(meta, 0), 1);
      expect(_pointDrawCalls(meta, 1), 1);
      expect(_pointDrawCalls(meta, 2), 1);
      expect(_pointDrawCalls(meta, 3), 1);
    });

    test('should draw all elements except lines turned off per dataset', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
              'showLine': false,
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'showLines': true,
        },
      });

      final meta = chart.getDatasetMeta(0);
      _spyOnDraws(meta);

      chart.update();

      expect((meta.dataset! as _DrawSpyLine).drawCalls, 0);
      expect(_pointDrawCalls(meta, 0), 1);
      expect(_pointDrawCalls(meta, 1), 1);
      expect(_pointDrawCalls(meta, 2), 1);
      expect(_pointDrawCalls(meta, 3), 1);
    });

    test('should update elements when modifying data', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset',
              'xAxisID': 'firstXScaleID',
              'yAxisID': 'firstYScaleID',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'showLines': true,
          'elements': <String, dynamic>{
            'point': <String, dynamic>{
              'backgroundColor': 'red',
              'borderColor': 'blue',
            },
          },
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
      expect(meta.data.length, 4);

      _dataset(chart, 0)['data'] = <dynamic>[1, 2]; // remove 2 items
      _dataset(chart, 0)['borderWidth'] = 1;
      chart.update();

      expect(meta.data.length, 2);

      final expecteds = <Map<String, num>>[
        {'x': 33, 'y': 484},
        {'x': 186, 'y': 32},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        expect(meta.data[i].$datasetIndex, 0);
        expect(meta.data[i].$index, i);
        expect(meta.data[i].$xScale, same(chart.scales['firstXScaleID']));
        expect(meta.data[i].$yScale, same(chart.scales['firstYScaleID']));
        expect(meta.data[i].$model!['x'], closeToPixel(expected['x']!));
        expect(meta.data[i].$model!['y'], closeToPixel(expected['y']!));
        expect(
            meta.data[i].$model,
            _objectContaining(<String, dynamic>{
              'backgroundColor': 'red',
              'borderColor': 'blue',
            }));
      }

      _dataset(chart, 0)['data'] = <dynamic>[1, 2, 3]; // add 1 items
      chart.update();

      expect(meta.data.length, 3); // should add a new meta data item
    });

    test('should correctly calculate x scale for label and point', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'labels': <dynamic>['One'],
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1],
            },
          ],
        },
        'options': <String, dynamic>{
          'hover': <String, dynamic>{
            'mode': 'single',
          },
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{
                'ticks': <String, dynamic>{
                  'beginAtZero': true,
                },
              },
            ],
          },
        },
      });

      final meta = chart.getDatasetMeta(0);
      // 1 point
      final point = meta.data[0];
      expect(point.$model!['x'], closeToPixel(262));

      // 2 points
      chart.data['labels'] = <dynamic>['One', 'Two'];
      _dataset(chart, 0)['data'] = <dynamic>[1, 2];
      chart.update();

      var points = meta.data;

      expect(points[0].$model!['x'], closeToPixel(27));
      expect(points[1].$model!['x'], closeToPixel(498));

      // 3 points
      chart.data['labels'] = <dynamic>['One', 'Two', 'Three'];
      _dataset(chart, 0)['data'] = <dynamic>[1, 2, 3];
      chart.update();

      points = meta.data;

      expect(points[0].$model!['x'], closeToPixel(27));
      expect(points[1].$model!['x'], closeToPixel(260));
      expect(points[2].$model!['x'], closeToPixel(493));

      // 4 points
      chart.data['labels'] = <dynamic>['One', 'Two', 'Three', 'Four'];
      _dataset(chart, 0)['data'] = <dynamic>[1, 2, 3, 4];
      chart.update();

      points = meta.data;

      expect(points[0].$model!['x'], closeToPixel(27));
      expect(points[1].$model!['x'], closeToPixel(184));
      expect(points[2].$model!['x'], closeToPixel(340));
      expect(points[3].$model!['x'], closeToPixel(497));
    });

    test('should update elements when the y scale is stacked', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, -10, 10, -10],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
            ],
          },
        },
      });

      final meta0 = chart.getDatasetMeta(0);

      _expectPositions(meta0, <Map<String, num>>[
        {'x': 28, 'y': 161},
        {'x': 183, 'y': 419},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 419},
      ]);

      final meta1 = chart.getDatasetMeta(1);

      _expectPositions(meta1, <Map<String, num>>[
        {'x': 28, 'y': 32},
        {'x': 183, 'y': 97},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 471},
      ]);
    });

    test('should update elements when the y scale is stacked with multiple axes', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, -10, 10, -10],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 10, -10, -10],
              'label': 'dataset3',
              'yAxisID': 'secondAxis',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
              <String, dynamic>{'type': 'linear', 'id': 'secondAxis'},
            ],
          },
        },
      });

      final meta0 = chart.getDatasetMeta(0);

      _expectPositions(meta0, <Map<String, num>>[
        {'x': 56, 'y': 161},
        {'x': 202, 'y': 419},
        {'x': 347, 'y': 161},
        {'x': 492, 'y': 419},
      ]);

      final meta1 = chart.getDatasetMeta(1);

      _expectPositions(meta1, <Map<String, num>>[
        {'x': 56, 'y': 32},
        {'x': 202, 'y': 97},
        {'x': 347, 'y': 161},
        {'x': 492, 'y': 471},
      ]);
    });

    test('should update elements when the y scale is stacked and datasets is scatter data', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 0, 'y': 10},
                <String, dynamic>{'x': 1, 'y': -10},
                <String, dynamic>{'x': 2, 'y': 10},
                <String, dynamic>{'x': 3, 'y': -10},
              ],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 0, 'y': 10},
                <String, dynamic>{'x': 1, 'y': 15},
                <String, dynamic>{'x': 2, 'y': 0},
                <String, dynamic>{'x': 3, 'y': -4},
              ],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
            ],
          },
        },
      });

      final meta0 = chart.getDatasetMeta(0);

      _expectPositions(meta0, <Map<String, num>>[
        {'x': 28, 'y': 161},
        {'x': 183, 'y': 419},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 419},
      ]);

      final meta1 = chart.getDatasetMeta(1);

      _expectPositions(meta1, <Map<String, num>>[
        {'x': 28, 'y': 32},
        {'x': 183, 'y': 97},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 471},
      ]);
    });

    test('should update elements when the y scale is stacked and data is strings', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>['10', '-10', '10', '-10'],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>['10', '15', '0', '-4'],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
            ],
          },
        },
      });

      final meta0 = chart.getDatasetMeta(0);

      _expectPositions(meta0, <Map<String, num>>[
        {'x': 28, 'y': 161},
        {'x': 183, 'y': 419},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 419},
      ]);

      final meta1 = chart.getDatasetMeta(1);

      _expectPositions(meta1, <Map<String, num>>[
        {'x': 28, 'y': 32},
        {'x': 183, 'y': 97},
        {'x': 338, 'y': 161},
        {'x': 492, 'y': 471},
      ]);
    });

    test('should fall back to the line styles for points', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[0, 0],
              'label': 'dataset1',

              // line styles
              'backgroundColor': 'rgb(98, 98, 98)',
              'borderColor': 'rgb(8, 8, 8)',
              'borderWidth': 0.55,
            },
          ],
          'labels': <dynamic>['label1', 'label2'],
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.dataset!.$model!['backgroundColor'], 'rgb(98, 98, 98)');
      expect(meta.dataset!.$model!['borderColor'], 'rgb(8, 8, 8)');
      expect(meta.dataset!.$model!['borderWidth'], 0.55);
    });

    test('should handle number of data point changes in update', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(0);

      _dataset(chart, 0)['data'] = <dynamic>[1, 2]; // remove 2 items
      chart.update();
      expect(meta.data.length, 2);
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());

      _dataset(chart, 0)['data'] = <dynamic>[1, 2, 3, 4, 5]; // add 3 items
      chart.update();
      expect(meta.data.length, 5);
      expect(meta.data[0], isA<Point>());
      expect(meta.data[1], isA<Point>());
      expect(meta.data[2], isA<Point>());
      expect(meta.data[3], isA<Point>());
      expect(meta.data[4], isA<Point>());
    });

    test('should set point hover styles', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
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
      expect(point.$model!['radius'], 4);

      // Can set hover style per dataset
      final dataset = _dataset(chart, 0);
      dataset['pointHoverRadius'] = 3.3;
      dataset['pointHoverBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['pointHoverBorderColor'] = 'rgb(123, 125, 127)';
      dataset['pointHoverBorderWidth'] = 2.1;

      meta.controller!.setHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 3.3);

      // Use the consistent name "pointRadius", setting but overwriting
      // another value in "radius"
      dataset['pointRadius'] = 250;
      dataset['radius'] = 20;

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
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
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
      expect(point.$model!['radius'], 1.01);

      // Can set hover style per dataset
      final dataset = _dataset(chart, 0);
      dataset['radius'] = 3.3;
      dataset['pointBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['pointBorderColor'] = 'rgb(123, 125, 127)';
      dataset['pointBorderWidth'] = 2.1;

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 3.3);

      // Use the consistent name "pointRadius", setting but overwriting
      // another value in "radius"
      dataset['pointRadius'] = 250;
      dataset['radius'] = 20;

      meta.controller!.removeHoverStyle(point);
      expect(point.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(point.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(point.$model!['borderWidth'], 2.1);
      expect(point.$model!['radius'], 250);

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

    test('should allow 0 as a point border width', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset1',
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
  });
}
