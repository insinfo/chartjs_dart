// Port of Chart.js 2.6.0 `test/specs/global.defaults.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// PORT NOTE: `fn.call(thisArg, ...)` is `helpers.callback(fn, args, thisArg)`.
/// Replaces jasmine `spyOn(chart, 'update').and.callThrough()`
/// (Dart methods cannot be replaced): a global plugin, registered for the
/// duration of [body], counts the `beforeUpdate` notifications of [chart]
/// (`Chart.update()` notifies it on every call).
int _countUpdates(Chart chart, void Function() body) {
  var count = 0;
  final spy = ChartPlugin(id: 'updateSpy', hooks: <String, Function>{
    'beforeUpdate': (Chart c) {
      if (identical(c, chart)) count++;
    },
  });
  Chart.plugins.register(spy);
  try {
    body();
  } finally {
    Chart.plugins.unregister(spy);
  }
  return count;
}

// Test the bubble chart default config
void main() {
  setUpChartTests();

  group('Default Configs', () {
    group('Bubble Chart', () {
      test('should return correct tooltip strings', () {
        final config = Chart.defaults['bubble'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'bubble',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'My dataset',
                'data': <dynamic>[
                  <String, dynamic>{
                    'x': 10,
                    'y': 12,
                    'r': 5,
                  },
                ],
              },
            ],
          },
          'options': config,
        });

        // fake out the tooltip hover and force the tooltip to update
        chart.tooltip!.$active = <Element>[chart.getDatasetMeta(0).data[0]];
        chart.tooltip!.update();

        // Title is always blank
        expect(chart.tooltip!.$model!['title'], equals(<dynamic>[]));
        expect(
            chart.tooltip!.$model!['body'],
            equals(<dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['My dataset: (10, 12, 5)'],
                'after': <dynamic>[],
              },
            ]));
      });
    });

    group('Doughnut Chart', () {
      test('should return correct tooltip strings', () {
        final config = Chart.defaults['doughnut'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30],
              },
            ],
          },
          'options': config,
        });

        // fake out the tooltip hover and force the tooltip to update
        chart.tooltip!.$active = <Element>[chart.getDatasetMeta(0).data[1]];
        chart.tooltip!.update();

        // Title is always blank
        expect(chart.tooltip!.$model!['title'], equals(<dynamic>[]));
        expect(
            chart.tooltip!.$model!['body'],
            equals(<dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['label2: 20'],
                'after': <dynamic>[],
              },
            ]));
      });

      test('should return correct tooltip string for a multiline label', () {
        final config = Chart.defaults['doughnut'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'data': <String, dynamic>{
            'labels': <dynamic>[
              'label1',
              <dynamic>['row1', 'row2', 'row3'],
              'label3',
            ],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30],
              },
            ],
          },
          'options': config,
        });

        // fake out the tooltip hover and force the tooltip to update
        chart.tooltip!.$active = <Element>[chart.getDatasetMeta(0).data[1]];
        chart.tooltip!.update();

        // Title is always blank
        expect(chart.tooltip!.$model!['title'], equals(<dynamic>[]));
        expect(
            chart.tooltip!.$model!['body'],
            equals(<dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['row1: 20', 'row2', 'row3'],
                'after': <dynamic>[],
              },
            ]));
      });

      test('should return the correct html legend', () {
        final config = Chart.defaults['doughnut'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20],
                'backgroundColor': <dynamic>['red', 'green'],
              },
            ],
          },
          'options': config,
        });

        final expectedLegend = '<ul class="${chart.id}-legend">'
            '<li><span style="background-color:red"></span>label1</li>'
            '<li><span style="background-color:green"></span>label2</li></ul>';
        expect(chart.generateLegend(), expectedLegend);
      });

      test('should return correct legend label objects', () {
        final config = Chart.defaults['doughnut'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, double.nan],
                'backgroundColor': <dynamic>['red', 'green', 'blue'],
                'borderWidth': 2,
                'borderColor': '#000',
              },
            ],
          },
          'options': config,
        });

        final expected = <dynamic>[
          <String, dynamic>{
            'text': 'label1',
            'fillStyle': 'red',
            'hidden': false,
            'index': 0,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
          <String, dynamic>{
            'text': 'label2',
            'fillStyle': 'green',
            'hidden': false,
            'index': 1,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
          <String, dynamic>{
            'text': 'label3',
            'fillStyle': 'blue',
            'hidden': true,
            'index': 2,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
        ];
        expect(chart.legend!.legendItems, equals(expected));
      });

      test('should hide the correct arc when a legend item is clicked', () {
        final config = Chart.defaults['doughnut'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, double.nan],
                'backgroundColor': <dynamic>['red', 'green', 'blue'],
                'borderWidth': 2,
                'borderColor': '#000',
              },
            ],
          },
          'options': config,
        });
        final meta = chart.getDatasetMeta(0);

        final legendItem = chart.legend!.legendItems[0];
        final onClick = (config['legend'] as Map)['onClick'];
        final updates = _countUpdates(chart, () {
          helpers.callback(onClick, [null, legendItem], chart.legend);
        });

        expect(meta.data[0].hidden, isTrue);
        expect(updates, greaterThan(0));

        helpers.callback(onClick, [null, legendItem], chart.legend);
        expect(meta.data[0].hidden, isFalse);
      });
    });

    group('Polar Area Chart', () {
      test('should return correct tooltip strings', () {
        final config = Chart.defaults['polarArea'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'polarArea',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30],
              },
            ],
          },
          'options': config,
        });

        // fake out the tooltip hover and force the tooltip to update
        chart.tooltip!.$active = <Element>[chart.getDatasetMeta(0).data[1]];
        chart.tooltip!.update();

        // Title is always blank
        expect(chart.tooltip!.$model!['title'], equals(<dynamic>[]));
        expect(
            chart.tooltip!.$model!['body'],
            equals(<dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['label2: 20'],
                'after': <dynamic>[],
              },
            ]));
      });

      test('should return the correct html legend', () {
        final config = Chart.defaults['polarArea'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'polarArea',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20],
                'backgroundColor': <dynamic>['red', 'green'],
              },
            ],
          },
          'options': config,
        });

        final expectedLegend = '<ul class="${chart.id}-legend">'
            '<li><span style="background-color:red"></span>label1</li>'
            '<li><span style="background-color:green"></span>label2</li></ul>';
        expect(chart.generateLegend(), expectedLegend);
      });

      test('should return correct legend label objects', () {
        final config = Chart.defaults['polarArea'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'polarArea',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, double.nan],
                'backgroundColor': <dynamic>['red', 'green', 'blue'],
                'borderWidth': 2,
                'borderColor': '#000',
              },
            ],
          },
          'options': config,
        });

        final expected = <dynamic>[
          <String, dynamic>{
            'text': 'label1',
            'fillStyle': 'red',
            'hidden': false,
            'index': 0,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
          <String, dynamic>{
            'text': 'label2',
            'fillStyle': 'green',
            'hidden': false,
            'index': 1,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
          <String, dynamic>{
            'text': 'label3',
            'fillStyle': 'blue',
            'hidden': true,
            'index': 2,
            'strokeStyle': '#000',
            'lineWidth': 2,
          },
        ];
        expect(chart.legend!.legendItems, equals(expected));
      });

      test('should hide the correct arc when a legend item is clicked', () {
        final config = Chart.defaults['polarArea'] as Map<String, dynamic>;
        final chart = acquireChart(<String, dynamic>{
          'type': 'polarArea',
          'data': <String, dynamic>{
            'labels': <dynamic>['label1', 'label2', 'label3'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, double.nan],
                'backgroundColor': <dynamic>['red', 'green', 'blue'],
                'borderWidth': 2,
                'borderColor': '#000',
              },
            ],
          },
          'options': config,
        });
        final meta = chart.getDatasetMeta(0);

        final legendItem = chart.legend!.legendItems[0];
        final onClick = (config['legend'] as Map)['onClick'];
        final updates = _countUpdates(chart, () {
          helpers.callback(onClick, [null, legendItem], chart.legend);
        });

        expect(meta.data[0].hidden, isTrue);
        expect(updates, greaterThan(0));

        helpers.callback(onClick, [null, legendItem], chart.legend);
        expect(meta.data[0].hidden, isFalse);
      });
    });
  });
}
