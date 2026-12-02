// Port of Chart.js 2.6.0 `test/specs/controller.bar.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map<String, dynamic> expected) =>
    allOf(expected.entries.map((e) => containsPair(e.key, e.value)).toList());

/// JS `spyOn(rectangle, 'draw')` (the spy replaces `draw`, without calling through).
class _DrawSpyRectangle extends Rectangle {
  _DrawSpyRectangle(Rectangle original)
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

/// PORT NOTE: Dart-only shorthand for the JS literal `{data: [], ...extra}`.
Map<String, dynamic> _ds([Map<String, dynamic>? extra]) {
  return <String, dynamic>{
    'data': <dynamic>[],
    ...?extra,
  };
}

/// PORT NOTE: Dart-only shorthand for the JS literal
/// `{scales: {xAxes: [{stacked: s}], yAxes: [{stacked: s}]}}`.
Map<String, dynamic> _stackedOptions(bool stacked) {
  return <String, dynamic>{
    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{'stacked': stacked},
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{'stacked': stacked},
      ],
    },
  };
}

/// JS `acquireChart({type: barType, data: {datasets: datasets, labels: []}, options: options})`.
Chart _acquireBarChart(String barType, List<dynamic> datasets, [Map<String, dynamic>? options]) {
  return acquireChart(<String, dynamic>{
    'type': barType,
    'data': <String, dynamic>{
      'datasets': datasets,
      'labels': <dynamic>[],
    },
    if (options != null) 'options': options,
  });
}

BarController _controller(Chart chart, int datasetIndex) =>
    chart.getDatasetMeta(datasetIndex).controller! as BarController;

/// JS `[...].forEach(function(values, i) { expect(meta.data[i]._model.base)... })`.
void _expectBars(ChartMeta meta, List<Map<String, num>> expecteds) {
  for (var i = 0; i < expecteds.length; i++) {
    final values = expecteds[i];
    final model = meta.data[i].$model!;
    if (values.containsKey('b')) {
      expect(model['base'], closeToPixel(values['b']!));
    }
    if (values.containsKey('w')) {
      expect(model['width'], closeToPixel(values['w']!));
    }
    expect(model['x'], closeToPixel(values['x']!));
    expect(model['y'], closeToPixel(values['y']!));
  }
}

const List<String> _barTypes = <String>['bar', 'horizontalBar'];

void main() {
  setUpChartTests();

  // Test the bar controller
  group('Bar controller tests', () {
    test('should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(1);
      expect(meta.type, 'bar');
      expect(meta.data, isEmpty);
      expect(meta.hidden, isNull);
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 1);
      expect(meta.xAxisID, isNotNull);
      expect(meta.yAxisID, isNotNull);

      meta.controller!.updateIndex(0);
      expect(meta.controller!.index, 0);
    });

    test('should use the first scale IDs if the dataset does not specify them', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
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

      final meta = chart.getDatasetMeta(1);
      expect(meta.xAxisID, 'firstXScaleID');
      expect(meta.yAxisID, 'firstYScaleID');
    });

    test('should correctly count the number of stacks ignoring datasets of other types and hidden datasets', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(<String, dynamic>{'type': 'line'}),
          _ds(<String, dynamic>{'hidden': true}),
          _ds(),
          _ds(),
        ]);

        expect(_controller(chart, 1).getStackCount(), 2);
      }
    });

    test('should correctly count the number of stacks when a group is not specified', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()]);

        expect(_controller(chart, 1).getStackCount(), 4);
      }
    });

    test('should correctly count the number of stacks when a group is not specified and the scale is stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()], _stackedOptions(true));

        expect(_controller(chart, 1).getStackCount(), 1);
      }
    });

    test('should correctly count the number of stacks when a group is not specified and the scale is not stacked',
        () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()], _stackedOptions(false));

        expect(_controller(chart, 1).getStackCount(), 4);
      }
    });

    test('should correctly count the number of stacks when a group is specified for some', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(),
          _ds(),
        ]);

        expect(_controller(chart, 3).getStackCount(), 3);
      }
    });

    test('should correctly count the number of stacks when a group is specified for some and the scale is stacked',
        () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(),
              _ds(),
            ],
            _stackedOptions(true));

        expect(_controller(chart, 3).getStackCount(), 2);
      }
    });

    test(
        'should correctly count the number of stacks when a group is specified for some and the scale is not stacked',
        () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(),
              _ds(),
            ],
            _stackedOptions(false));

        expect(_controller(chart, 3).getStackCount(), 4);
      }
    });

    test('should correctly count the number of stacks when a group is specified for all', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack2'}),
          _ds(<String, dynamic>{'stack': 'stack2'}),
        ]);

        expect(_controller(chart, 3).getStackCount(), 2);
      }
    });

    test('should correctly count the number of stacks when a group is specified for all and the scale is stacked',
        () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
            ],
            _stackedOptions(true));

        expect(_controller(chart, 3).getStackCount(), 2);
      }
    });

    test(
        'should correctly count the number of stacks when a group is specified for all and the scale is not stacked',
        () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
            ],
            _stackedOptions(false));

        expect(_controller(chart, 3).getStackCount(), 4);
      }
    });

    test('should correctly get the stack index accounting for datasets of other types and hidden datasets', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(),
          _ds(<String, dynamic>{'hidden': true}),
          _ds(<String, dynamic>{'type': 'line'}),
          _ds(),
        ]);

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(3), 1);
      }
    });

    test('should correctly get the stack index when a group is not specified', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()]);

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 1);
        expect(controller.getStackIndex(2), 2);
        expect(controller.getStackIndex(3), 3);
      }
    });

    test('should correctly get the stack index when a group is not specified and the scale is stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()], _stackedOptions(true));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 0);
        expect(controller.getStackIndex(2), 0);
        expect(controller.getStackIndex(3), 0);
      }
    });

    test('should correctly get the stack index when a group is not specified and the scale is not stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[_ds(), _ds(), _ds(), _ds()], _stackedOptions(false));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 1);
        expect(controller.getStackIndex(2), 2);
        expect(controller.getStackIndex(3), 3);
      }
    });

    test('should correctly get the stack index when a group is specified for some', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(),
          _ds(),
        ]);

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 0);
        expect(controller.getStackIndex(2), 1);
        expect(controller.getStackIndex(3), 2);
      }
    });

    test('should correctly get the stack index when a group is specified for some and the scale is stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(),
              _ds(),
            ],
            _stackedOptions(true));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 0);
        expect(controller.getStackIndex(2), 1);
        expect(controller.getStackIndex(3), 1);
      }
    });

    test('should correctly get the stack index when a group is specified for some and the scale is not stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(),
              _ds(),
            ],
            _stackedOptions(false));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 1);
        expect(controller.getStackIndex(2), 2);
        expect(controller.getStackIndex(3), 3);
      }
    });

    test('should correctly get the stack index when a group is specified for all', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(barType, <dynamic>[
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack1'}),
          _ds(<String, dynamic>{'stack': 'stack2'}),
          _ds(<String, dynamic>{'stack': 'stack2'}),
        ]);

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 0);
        expect(controller.getStackIndex(2), 1);
        expect(controller.getStackIndex(3), 1);
      }
    });

    test('should correctly get the stack index when a group is specified for all and the scale is stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
            ],
            _stackedOptions(true));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 0);
        expect(controller.getStackIndex(2), 1);
        expect(controller.getStackIndex(3), 1);
      }
    });

    test('should correctly get the stack index when a group is specified for all and the scale is not stacked', () {
      for (final barType in _barTypes) {
        final chart = _acquireBarChart(
            barType,
            <dynamic>[
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack1'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
              _ds(<String, dynamic>{'stack': 'stack2'}),
            ],
            _stackedOptions(false));

        final controller = _controller(chart, 1);
        expect(controller.getStackIndex(0), 0);
        expect(controller.getStackIndex(1), 1);
        expect(controller.getStackIndex(2), 2);
        expect(controller.getStackIndex(3), 3);
      }
    });

    test('should create rectangle elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(1);
      expect(meta.data.length, 4); // 4 rectangles created
      expect(meta.data[0], isA<Rectangle>());
      expect(meta.data[1], isA<Rectangle>());
      expect(meta.data[2], isA<Rectangle>());
      expect(meta.data[3], isA<Rectangle>());
    });

    test('should update elements when modifying data', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
              'borderColor': 'blue',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'rectangle': <String, dynamic>{
              'backgroundColor': 'red',
              'borderSkipped': 'top',
              'borderColor': 'green',
              'borderWidth': 2,
            },
          },
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'firstXScaleID', 'type': 'category'},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'firstYScaleID', 'type': 'linear'},
            ],
          },
        },
      });

      final meta = chart.getDatasetMeta(1);
      expect(meta.data.length, 4);

      final datasets = chart.data['datasets'] as List;
      final labels = chart.data['labels'] as List;
      (datasets[1] as Map)['data'] = <dynamic>[1, 2]; // remove 2 items
      (datasets[1] as Map)['borderWidth'] = 1;
      chart.update();

      expect(meta.data.length, 2);

      final expecteds = <Map<String, num>>[
        {'x': 113, 'y': 484},
        {'x': 229, 'y': 32},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        expect(meta.data[i].$datasetIndex, 1);
        expect(meta.data[i].$index, i);
        expect(meta.data[i].$xScale, same(chart.scales['firstXScaleID']));
        expect(meta.data[i].$yScale, same(chart.scales['firstYScaleID']));
        expect(meta.data[i].$model!['x'], closeToPixel(expected['x']!));
        expect(meta.data[i].$model!['y'], closeToPixel(expected['y']!));
        expect(meta.data[i].$model!['base'], closeToPixel(936));
        expect(meta.data[i].$model!['width'], closeToPixel(40));
        expect(
            meta.data[i].$model,
            _objectContaining(<String, dynamic>{
              'datasetLabel': (datasets[1] as Map)['label'],
              'label': labels[i],
              'backgroundColor': 'red',
              'borderSkipped': 'top',
              'borderColor': 'blue',
              'borderWidth': 1,
            }));
      }

      (datasets[1] as Map)['data'] = <dynamic>[1, 2, 3]; // add 1 items
      chart.update();

      expect(meta.data.length, 3); // should add a new meta data item
    });

    test('should get the correct bar points when datasets of different types exist', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'type': 'line',
              'data': <dynamic>[4, 6],
              'label': 'dataset2',
            },
            <String, dynamic>{
              'data': <dynamic>[8, 10],
              'label': 'dataset3',
            },
          ],
          'labels': <dynamic>['label1', 'label2'],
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

      final meta = chart.getDatasetMeta(2);
      expect(meta.data.length, 2);

      final bar1 = meta.data[0];
      final bar2 = meta.data[1];

      expect(bar1.$model!['x'], closeToPixel(187));
      expect(bar1.$model!['y'], closeToPixel(132));
      expect(bar2.$model!['x'], closeToPixel(422));
      expect(bar2.$model!['y'], closeToPixel(32));
    });

    test('should update elements when the scales are stacked', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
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
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'category'},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'linear', 'stacked': true},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 290, 'w': 83 / 2, 'x': 63, 'y': 161},
        {'b': 290, 'w': 83 / 2, 'x': 179, 'y': 419},
        {'b': 290, 'w': 83 / 2, 'x': 295, 'y': 161},
        {'b': 290, 'w': 83 / 2, 'x': 411, 'y': 419},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 161, 'w': 83 / 2, 'x': 109, 'y': 32},
        {'b': 290, 'w': 83 / 2, 'x': 225, 'y': 97},
        {'b': 161, 'w': 83 / 2, 'x': 341, 'y': 161},
        {'b': 419, 'w': 83 / 2, 'x': 457, 'y': 471},
      ]);
    });

    test('should update elements when the scales are stacked and the y axis has a user defined minimum', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[50, 20, 10, 100],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[50, 80, 90, 0],
              'label': 'dataset2',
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
              <String, dynamic>{
                'type': 'linear',
                'stacked': true,
                'ticks': <String, dynamic>{'min': 50, 'max': 100},
              },
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 936, 'w': 83 / 2, 'x': 65.5, 'y': 484},
        {'b': 936, 'w': 83 / 2, 'x': 180.5, 'y': 755},
        {'b': 936, 'w': 83 / 2, 'x': 296.5, 'y': 846},
        {'b': 936, 'w': 83 / 2, 'x': 411.5, 'y': 32},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 484, 'w': 83 / 2, 'x': 111.5, 'y': 32},
        {'b': 755, 'w': 83 / 2, 'x': 226.5, 'y': 32},
        {'b': 846, 'w': 83 / 2, 'x': 342.5, 'y': 32},
        {'b': 32, 'w': 83 / 2, 'x': 457.5, 'y': 32},
      ]);
    });

    test('should update elements when only the category scale is stacked', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[20, -10, 10, -10],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -14],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'category', 'stacked': true},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'linear'},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 290, 'w': 83, 'x': 86, 'y': 32},
        {'b': 290, 'w': 83, 'x': 202, 'y': 419},
        {'b': 290, 'w': 83, 'x': 318, 'y': 161},
        {'b': 290, 'w': 83, 'x': 434, 'y': 419},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 290, 'w': 83, 'x': 86, 'y': 161},
        {'b': 290, 'w': 83, 'x': 202, 'y': 97},
        {'b': 290, 'w': 83, 'x': 318, 'y': 290},
        {'b': 290, 'w': 83, 'x': 434, 'y': 471},
      ]);
    });

    test('should update elements when the scales are stacked and data is strings', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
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
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'category'},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'linear', 'stacked': true},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 290, 'w': 83 / 2, 'x': 63, 'y': 161},
        {'b': 290, 'w': 83 / 2, 'x': 179, 'y': 419},
        {'b': 290, 'w': 83 / 2, 'x': 295, 'y': 161},
        {'b': 290, 'w': 83 / 2, 'x': 411, 'y': 419},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 161, 'w': 83 / 2, 'x': 109, 'y': 32},
        {'b': 290, 'w': 83 / 2, 'x': 225, 'y': 97},
        {'b': 161, 'w': 83 / 2, 'x': 341, 'y': 161},
        {'b': 419, 'w': 83 / 2, 'x': 457, 'y': 471},
      ]);
    });

    test('should get the correct bar points for grouped stacked chart if the group name is same', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, -10, 10, -10],
              'label': 'dataset1',
              'stack': 'stack1',
            },
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
              'stack': 'stack1',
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
              <String, dynamic>{'type': 'linear', 'stacked': true},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 290, 'w': 83, 'x': 86, 'y': 161},
        {'b': 290, 'w': 83, 'x': 202, 'y': 419},
        {'b': 290, 'w': 83, 'x': 318, 'y': 161},
        {'b': 290, 'w': 83, 'x': 434, 'y': 419},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 161, 'w': 83, 'x': 86, 'y': 32},
        {'b': 290, 'w': 83, 'x': 202, 'y': 97},
        {'b': 161, 'w': 83, 'x': 318, 'y': 161},
        {'b': 419, 'w': 83, 'x': 434, 'y': 471},
      ]);
    });

    test('should get the correct bar points for grouped stacked chart if the group name is different', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2],
              'stack': 'stack1',
            },
            <String, dynamic>{
              'data': <dynamic>[1, 2],
              'stack': 'stack2',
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
              <String, dynamic>{'stacked': true, 'type': 'linear'},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 484, 'w': 40, 'x': 108, 'y': 258},
        {'b': 484, 'w': 40, 'x': 224, 'y': 32},
      ]);
    });

    test('should get the correct bar points for grouped stacked chart', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[1, 2],
              'stack': 'stack1',
            },
            <String, dynamic>{
              'data': <dynamic>[0.5, 1],
              'stack': 'stack2',
            },
            <String, dynamic>{
              'data': <dynamic>[0.5, 1],
              'stack': 'stack2',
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
              <String, dynamic>{'stacked': true, 'type': 'linear'},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(2), <Map<String, num>>[
        {'b': 371, 'w': 40, 'x': 108, 'y': 258},
        {'b': 258, 'w': 40, 'x': 224, 'y': 32},
      ]);
    });

    test('should update elements when the scales are stacked and the y axis is logarithmic', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 100, 10, 100],
              'label': 'dataset1',
            },
            <String, dynamic>{
              'data': <dynamic>[100, 10, 0, 100],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'category', 'stacked': true, 'barPercentage': 1},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'logarithmic', 'stacked': true},
            ],
          },
        },
      });

      _expectBars(chart.getDatasetMeta(0), <Map<String, num>>[
        {'b': 484, 'w': 92, 'x': 94, 'y': 484},
        {'b': 484, 'w': 92, 'x': 208, 'y': 136},
        {'b': 484, 'w': 92, 'x': 322, 'y': 484},
        {'b': 484, 'w': 92, 'x': 436, 'y': 136},
      ]);

      _expectBars(chart.getDatasetMeta(1), <Map<String, num>>[
        {'b': 484, 'w': 92, 'x': 94, 'y': 122},
        {'b': 136, 'w': 92, 'x': 208, 'y': 122},
        {'b': 484, 'w': 92, 'x': 322, 'y': 484},
        {'b': 136, 'w': 92, 'x': 436, 'y': 32},
      ]);
    });

    test('should draw all bars', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(1);

      // PORT NOTE: `spyOn(meta.data[i], 'draw')` -> elements replaced by spies.
      for (var i = 0; i < 4; i++) {
        meta.data[i] = _DrawSpyRectangle(meta.data[i] as Rectangle);
      }

      chart.update();

      expect((meta.data[0] as _DrawSpyRectangle).drawCalls, 1);
      expect((meta.data[1] as _DrawSpyRectangle).drawCalls, 1);
      expect((meta.data[2] as _DrawSpyRectangle).drawCalls, 1);
      expect((meta.data[3] as _DrawSpyRectangle).drawCalls, 1);
    });

    test('should set hover styles on rectangles', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'rectangle': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(1);
      final bar = meta.data[0];

      meta.controller!.setHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(230, 0, 0)');
      expect(bar.$model!['borderColor'], 'rgb(0, 0, 230)');
      expect(bar.$model!['borderWidth'], 2);

      // Set a dataset style
      final dataset = (chart.data['datasets'] as List)[1] as Map;
      dataset['hoverBackgroundColor'] = 'rgb(128, 128, 128)';
      dataset['hoverBorderColor'] = 'rgb(0, 0, 0)';
      dataset['hoverBorderWidth'] = 5;

      meta.controller!.setHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(128, 128, 128)');
      expect(bar.$model!['borderColor'], 'rgb(0, 0, 0)');
      expect(bar.$model!['borderWidth'], 5);

      // Should work with array styles so that we can set per bar
      dataset['hoverBackgroundColor'] = <dynamic>['rgb(255, 255, 255)', 'rgb(128, 128, 128)'];
      dataset['hoverBorderColor'] = <dynamic>['rgb(9, 9, 9)', 'rgb(0, 0, 0)'];
      dataset['hoverBorderWidth'] = <dynamic>[2.5, 5];

      meta.controller!.setHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(255, 255, 255)');
      expect(bar.$model!['borderColor'], 'rgb(9, 9, 9)');
      expect(bar.$model!['borderWidth'], 2.5);

      // Should allow a custom style
      bar.custom = <String, dynamic>{
        'hoverBackgroundColor': 'rgb(255, 0, 0)',
        'hoverBorderColor': 'rgb(0, 255, 0)',
        'hoverBorderWidth': 1.5,
      };

      meta.controller!.setHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(255, 0, 0)');
      expect(bar.$model!['borderColor'], 'rgb(0, 255, 0)');
      expect(bar.$model!['borderWidth'], 1.5);
    });

    test('should remove a hover style from a bar', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
        'options': <String, dynamic>{
          'elements': <String, dynamic>{
            'rectangle': <String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 0, 255)',
              'borderWidth': 2,
            },
          },
        },
      });

      final meta = chart.getDatasetMeta(1);
      final bar = meta.data[0];

      // Change default
      final rectangleOptions = (chart.options['elements'] as Map)['rectangle'] as Map;
      rectangleOptions['backgroundColor'] = 'rgb(128, 128, 128)';
      rectangleOptions['borderColor'] = 'rgb(15, 15, 15)';
      rectangleOptions['borderWidth'] = 3.14;

      // Remove to defaults
      meta.controller!.removeHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(128, 128, 128)');
      expect(bar.$model!['borderColor'], 'rgb(15, 15, 15)');
      expect(bar.$model!['borderWidth'], 3.14);

      // Should work with array styles so that we can set per bar
      final dataset = (chart.data['datasets'] as List)[1] as Map;
      dataset['backgroundColor'] = <dynamic>['rgb(255, 255, 255)', 'rgb(128, 128, 128)'];
      dataset['borderColor'] = <dynamic>['rgb(9, 9, 9)', 'rgb(0, 0, 0)'];
      dataset['borderWidth'] = <dynamic>[2.5, 5];

      meta.controller!.removeHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(255, 255, 255)');
      expect(bar.$model!['borderColor'], 'rgb(9, 9, 9)');
      expect(bar.$model!['borderWidth'], 2.5);

      // Should allow a custom style
      bar.custom = <String, dynamic>{
        'backgroundColor': 'rgb(255, 0, 0)',
        'borderColor': 'rgb(0, 255, 0)',
        'borderWidth': 1.5,
      };

      meta.controller!.removeHoverStyle(bar);
      expect(bar.$model!['backgroundColor'], 'rgb(255, 0, 0)');
      expect(bar.$model!['borderColor'], 'rgb(0, 255, 0)');
      expect(bar.$model!['borderWidth'], 1.5);
    });

    group('Bar width', () {
      // beforeEach: 2 datasets
      Map<String, dynamic> data() => <String, dynamic>{
            'labels': <dynamic>['January', 'February', 'March', 'April', 'May', 'June', 'July'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 40, 50, 60, 70],
              },
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 40, 50, 60, 70],
              },
            ],
          };

      // PORT NOTE: the jasmine `afterEach` (which does the actual checks) is
      // called at the end of each test.
      void afterEach(Map<String, dynamic> config) {
        final chart = acquireChart(config);
        final meta = chart.getDatasetMeta(0);
        final xScale = chart.scales[meta.xAxisID]! as CategoryScale;

        final categoryPercentage = xScale.options['categoryPercentage'] as num;
        final barPercentage = xScale.options['barPercentage'] as num;
        final stacked = xScale.options['stacked'];

        num totalBarWidth = 0;
        for (var i = 0; i < (chart.data['datasets'] as List).length; i++) {
          final bars = chart.getDatasetMeta(i).data;
          for (var j = xScale.minIndex; j <= xScale.maxIndex; j++) {
            totalBarWidth += bars[j].$model!['width'] as num;
          }
          if (stacked == true) {
            break;
          }
        }

        final actualValue = totalBarWidth;
        final expectedValue = xScale.width * categoryPercentage * barPercentage;
        expect(actualValue, closeToPixel(expectedValue));
      }

      test('should correctly set bar width when min and max option is set.', () {
        afterEach(<String, dynamic>{
          'type': 'bar',
          'data': data(),
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{
                  'ticks': <String, dynamic>{'min': 'March', 'max': 'May'},
                },
              ],
            },
          },
        });
      });

      test('should correctly set bar width when scale are stacked with min and max options.', () {
        afterEach(<String, dynamic>{
          'type': 'bar',
          'data': data(),
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{
                  'ticks': <String, dynamic>{'min': 'March', 'max': 'May'},
                },
              ],
              'yAxes': <dynamic>[
                <String, dynamic>{'stacked': true},
              ],
            },
          },
        });
      });
    });

    group('Bar height (horizontalBar type)', () {
      // beforeEach: 2 datasets
      Map<String, dynamic> data() => <String, dynamic>{
            'labels': <dynamic>['January', 'February', 'March', 'April', 'May', 'June', 'July'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 40, 50, 60, 70],
              },
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 40, 50, 60, 70],
              },
            ],
          };

      // PORT NOTE: the jasmine `afterEach` (which does the actual checks) is
      // called at the end of each test.
      void afterEach(Map<String, dynamic> config) {
        final chart = acquireChart(config);
        final meta = chart.getDatasetMeta(0);
        final yScale = chart.scales[meta.yAxisID]! as CategoryScale;

        final categoryPercentage = yScale.options['categoryPercentage'] as num;
        final barPercentage = yScale.options['barPercentage'] as num;
        final stacked = yScale.options['stacked'];

        num totalBarHeight = 0;
        for (var i = 0; i < (chart.data['datasets'] as List).length; i++) {
          final bars = chart.getDatasetMeta(i).data;
          for (var j = yScale.minIndex; j <= yScale.maxIndex; j++) {
            totalBarHeight += bars[j].$model!['height'] as num;
          }
          if (stacked == true) {
            break;
          }
        }

        final actualValue = totalBarHeight;
        final expectedValue = yScale.height * categoryPercentage * barPercentage;
        expect(actualValue, closeToPixel(expectedValue));
      }

      test('should correctly set bar height when min and max option is set.', () {
        afterEach(<String, dynamic>{
          'type': 'horizontalBar',
          'data': data(),
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'yAxes': <dynamic>[
                <String, dynamic>{
                  'ticks': <String, dynamic>{'min': 'March', 'max': 'May'},
                },
              ],
            },
          },
        });
      });

      test('should correctly set bar height when scale are stacked with min and max options.', () {
        afterEach(<String, dynamic>{
          'type': 'horizontalBar',
          'data': data(),
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'stacked': true},
              ],
              'yAxes': <dynamic>[
                <String, dynamic>{
                  'ticks': <String, dynamic>{'min': 'March', 'max': 'May'},
                },
              ],
            },
          },
        });
      });
    });
  });
}
