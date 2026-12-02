// Port of Chart.js 2.6.0 `test/specs/plugin.legend.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map expected) => allOf(<Matcher>[
      for (final entry in expected.entries) containsPair(entry.key, equals(entry.value)),
    ]);

// Test the rectangle element
void main() {
  setUpChartTests();

  group('Legend block tests', () {
    test('Should be constructed', () {
      final legend = Legend(<String, dynamic>{});
      expect(legend, isNotNull);
    });

    test('should have the correct default config', () {
      expect(
          (Chart.defaults['global'] as Map)['legend'],
          equals(<String, dynamic>{
            'display': true,
            'position': 'top',
            'fullWidth': true, // marks that this box should take the full width of the canvas (pushing down other boxes)
            'reverse': false,
            'weight': 1000,

            // a callback that will handle
            'onClick': isA<Function>(),
            'onHover': null,

            'labels': <String, dynamic>{
              'boxWidth': 40,
              'padding': 10,
              'generateLabels': isA<Function>(),
            },
          }));
    });

    test('should update correctly', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'label': 'dataset1',
              'backgroundColor': '#f31',
              'borderCapStyle': 'butt',
              'borderDash': <dynamic>[2, 2],
              'borderDashOffset': 5.5,
              'data': <dynamic>[],
            },
            <String, dynamic>{
              'label': 'dataset2',
              'hidden': true,
              'borderJoinStyle': 'miter',
              'data': <dynamic>[],
            },
            <String, dynamic>{
              'label': 'dataset3',
              'borderWidth': 10,
              'borderColor': 'green',
              'pointStyle': 'crossRot',
              'data': <dynamic>[],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      expect(
          chart.legend!.legendItems,
          equals(<dynamic>[
            <String, dynamic>{
              'text': 'dataset1',
              'fillStyle': '#f31',
              'hidden': false,
              'lineCap': 'butt',
              'lineDash': <dynamic>[2, 2],
              'lineDashOffset': 5.5,
              'lineJoin': null,
              'lineWidth': null,
              'strokeStyle': null,
              'pointStyle': null,
              'datasetIndex': 0,
            },
            <String, dynamic>{
              'text': 'dataset2',
              'fillStyle': null,
              'hidden': true,
              'lineCap': null,
              'lineDash': null,
              'lineDashOffset': null,
              'lineJoin': 'miter',
              'lineWidth': null,
              'strokeStyle': null,
              'pointStyle': null,
              'datasetIndex': 1,
            },
            <String, dynamic>{
              'text': 'dataset3',
              'fillStyle': null,
              'hidden': false,
              'lineCap': null,
              'lineDash': null,
              'lineDashOffset': null,
              'lineJoin': null,
              'lineWidth': 10,
              'strokeStyle': 'green',
              'pointStyle': 'crossRot',
              'datasetIndex': 2,
            },
          ]));
    });

    test('should filter items', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'label': 'dataset1',
              'backgroundColor': '#f31',
              'borderCapStyle': 'butt',
              'borderDash': <dynamic>[2, 2],
              'borderDashOffset': 5.5,
              'data': <dynamic>[],
            },
            <String, dynamic>{
              'label': 'dataset2',
              'hidden': true,
              'borderJoinStyle': 'miter',
              'data': <dynamic>[],
              'legendHidden': true,
            },
            <String, dynamic>{
              'label': 'dataset3',
              'borderWidth': 10,
              'borderColor': 'green',
              'pointStyle': 'crossRot',
              'data': <dynamic>[],
            },
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'legend': <String, dynamic>{
            'labels': <String, dynamic>{
              'filter': (dynamic legendItem, dynamic data) {
                final dataset = ((data as Map)['datasets'] as List)[(legendItem as Map)['datasetIndex'] as int] as Map;
                return dataset['legendHidden'] != true;
              },
            },
          },
        },
      });

      expect(
          chart.legend!.legendItems,
          equals(<dynamic>[
            <String, dynamic>{
              'text': 'dataset1',
              'fillStyle': '#f31',
              'hidden': false,
              'lineCap': 'butt',
              'lineDash': <dynamic>[2, 2],
              'lineDashOffset': 5.5,
              'lineJoin': null,
              'lineWidth': null,
              'strokeStyle': null,
              'pointStyle': null,
              'datasetIndex': 0,
            },
            <String, dynamic>{
              'text': 'dataset3',
              'fillStyle': null,
              'hidden': false,
              'lineCap': null,
              'lineDash': null,
              'lineDashOffset': null,
              'lineJoin': null,
              'lineWidth': 10,
              'strokeStyle': 'green',
              'pointStyle': 'crossRot',
              'datasetIndex': 2,
            },
          ]));
    });

    test('should draw correctly', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'label': 'dataset1',
              'backgroundColor': '#f31',
              'borderCapStyle': 'butt',
              'borderDash': <dynamic>[2, 2],
              'borderDashOffset': 5.5,
              'data': <dynamic>[],
            },
            <String, dynamic>{
              'label': 'dataset2',
              'hidden': true,
              'borderJoinStyle': 'miter',
              'data': <dynamic>[],
            },
            <String, dynamic>{
              'label': 'dataset3',
              'borderWidth': 10,
              'borderColor': 'green',
              'data': <dynamic>[],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      expect(chart.legend!.legendHitBoxes.length, 3);

      final expecteds = <Map<String, num>>[
        {'h': 12, 'l': 101, 't': 10, 'w': 93},
        {'h': 12, 'l': 205, 't': 10, 'w': 93},
        {'h': 12, 'l': 308, 't': 10, 'w': 93},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        final hitBox = chart.legend!.legendHitBoxes[i];
        expect(hitBox['height'], closeToPixel(expected['h']!));
        expect(hitBox['left'], closeToPixel(expected['l']!));
        expect(hitBox['top'], closeToPixel(expected['t']!));
        expect(hitBox['width'], closeToPixel(expected['w']!));
      }

      // NOTE(SB) We should get ride of the following tests and use image diff instead.
      // For now, as discussed with Evert Timberg, simply comment out.
      // See http://humblesoftware.github.io/js-imagediff/test.html
      // PORT: the mock context call list of the JS spec is commented out there too.
    });

    group('config update', () {
      test('should update the options', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
          'options': <String, dynamic>{
            'legend': <String, dynamic>{
              'display': true,
            },
          },
        });
        expect(chart.legend!.options['display'], isTrue);

        (chart.options['legend'] as Map)['display'] = false;
        chart.update();
        expect(chart.legend!.options['display'], isFalse);
      });

      test('should update the associated layout item', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{},
          'options': <String, dynamic>{
            'legend': <String, dynamic>{
              'fullWidth': true,
              'position': 'top',
              'weight': 150,
            },
          },
        });

        expect(chart.legend!.fullWidth, isTrue);
        expect(chart.legend!.position, 'top');
        expect(chart.legend!.weight, 150);

        final legendOptions = chart.options['legend'] as Map;
        legendOptions['fullWidth'] = false;
        legendOptions['position'] = 'left';
        legendOptions['weight'] = 42;
        chart.update();

        expect(chart.legend!.fullWidth, isFalse);
        expect(chart.legend!.position, 'left');
        expect(chart.legend!.weight, 42);
      });

      test('should remove the legend if the new options are false', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
        });
        expect(chart.legend, isNotNull);

        chart.options['legend'] = false;
        chart.update();
        expect(chart.legend, isNull);
      });

      test('should create the legend if the legend options are changed to exist', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
          'options': <String, dynamic>{
            'legend': false,
          },
        });
        expect(chart.legend, isNull);

        chart.options['legend'] = <String, dynamic>{};
        chart.update();
        expect(chart.legend, isNotNull);
        expect(chart.legend!.options, _objectContaining((Chart.defaults['global'] as Map)['legend'] as Map));
      });
    });
  });
}
