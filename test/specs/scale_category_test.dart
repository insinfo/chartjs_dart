// Port of Chart.js 2.6.0 `test/specs/scale.category.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:chartjs_dart/scale_service.dart' as scaleService;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';
import 'scale_spec_helpers.dart';

void main() {
  setUpChartTests();

  // Test the category scale

  group('Category scale tests', () {
    setUp(ensureChartInitialized);

    test('Should register the constructor with the scale service', () {
      final constructor = scaleService.getScaleConstructor('category');
      expect(constructor, isNotNull);
      expect(constructor, isA<Function>());
    });

    test('Should have the correct default config', () {
      final defaultConfig = scaleService.getScaleDefaults('category');
      expect(defaultConfig, equals(<String, dynamic>{
        'display': true,

        'gridLines': <String, dynamic>{
          'color': 'rgba(0, 0, 0, 0.1)',
          'drawBorder': true,
          'drawOnChartArea': true,
          'drawTicks': true, // draw ticks extending towards the label
          'tickMarkLength': 10,
          'lineWidth': 1,
          'offsetGridLines': false,
          'display': true,
          'zeroLineColor': 'rgba(0,0,0,0.25)',
          'zeroLineWidth': 1,
          'zeroLineBorderDash': <dynamic>[],
          'zeroLineBorderDashOffset': 0.0,
          'borderDash': <dynamic>[],
          'borderDashOffset': 0.0,
        },
        'position': 'bottom',
        'scaleLabel': <String, dynamic>{
          'labelString': '',
          'display': false,
        },
        'ticks': <String, dynamic>{
          'beginAtZero': false,
          'minRotation': 0,
          'maxRotation': 50,
          'mirror': false,
          'padding': 0,
          'reverse': false,
          'display': true,
          'callback': (defaultConfig['ticks'] as Map)['callback'], // make this nicer, then check explicitly below
          'autoSkip': true,
          'autoSkipPadding': 0,
          'labelOffset': 0,
        },
      }));

      // Is this actually a function
      expect((defaultConfig['ticks'] as Map)['callback'], isA<Function>());
    });

    test('Should generate ticks from the data labels', () {
      const scaleID = 'myScale';

      final mockData = <String, dynamic>{
        'datasets': <dynamic>[
          <String, dynamic>{
            'yAxisID': scaleID,
            'data': <dynamic>[10, 5, 0, 25, 78],
          },
        ],
        'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
      };

      final config = helpers.clone(scaleService.getScaleDefaults('category'));
      final constructor = scaleService.getScaleConstructor('category')!;
      final scale = constructor(<String, dynamic>{
        'ctx': null, // PORT NOTE: JS `ctx: {}` (not used by these methods)
        'options': config,
        'chart': fakeChart(mockData),
        'id': scaleID,
      });

      scale.determineDataLimits();
      scale.buildTicks();
      expect(scale.ticks, equals(mockData['labels']));
    });

    test('Should generate ticks from the data xLabels', () {
      const scaleID = 'myScale';

      final mockData = <String, dynamic>{
        'datasets': <dynamic>[
          <String, dynamic>{
            'yAxisID': scaleID,
            'data': <dynamic>[10, 5, 0, 25, 78],
          },
        ],
        'xLabels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
      };

      final config = helpers.clone(scaleService.getScaleDefaults('category'));
      final constructor = scaleService.getScaleConstructor('category')!;
      final scale = constructor(<String, dynamic>{
        'ctx': null,
        'options': config,
        'chart': fakeChart(mockData),
        'id': scaleID,
      });

      scale.determineDataLimits();
      scale.buildTicks();
      expect(scale.ticks, equals(mockData['xLabels']));
    });

    test('Should generate ticks from the data xLabels', () {
      const scaleID = 'myScale';

      final mockData = <String, dynamic>{
        'datasets': <dynamic>[
          <String, dynamic>{
            'yAxisID': scaleID,
            'data': <dynamic>[10, 5, 0, 25, 78],
          },
        ],
        'yLabels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
      };

      final config = helpers.clone(scaleService.getScaleDefaults('category'));
      config['position'] = 'left'; // y axis
      final constructor = scaleService.getScaleConstructor('category')!;
      final scale = constructor(<String, dynamic>{
        'ctx': null,
        'options': config,
        'chart': fakeChart(mockData),
        'id': scaleID,
      });

      scale.determineDataLimits();
      scale.buildTicks();
      expect(scale.ticks, equals(mockData['yLabels']));
    });

    test('should get the correct label for the index', () {
      const scaleID = 'myScale';

      final mockData = <String, dynamic>{
        'datasets': <dynamic>[
          <String, dynamic>{
            'yAxisID': scaleID,
            'data': <dynamic>[10, 5, 0, 25, 78],
          },
        ],
        'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
      };

      final config = helpers.clone(scaleService.getScaleDefaults('category'));
      final constructor = scaleService.getScaleConstructor('category')!;
      final scale = constructor(<String, dynamic>{
        'ctx': null,
        'options': config,
        'chart': fakeChart(mockData),
        'id': scaleID,
      });

      scale.determineDataLimits();
      scale.buildTicks();

      // PORT NOTE: JS calls `getLabelForIndex(1)` (datasetIndex undefined); the
      // Dart signature requires it (not used for a horizontal category scale).
      expect(scale.getLabelForIndex(1, 0), 'tick2');
    });

    test('Should get the correct pixel for a value when horizontal', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'yAxisID': 'yScale0',
              'data': <dynamic>[10, 5, 0, 25, 78],
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick_last'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'category',
                'position': 'bottom',
              },
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{
                'id': 'yScale0',
                'type': 'linear',
              },
            ],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;
      expect(xScale.getPixelForValue(0, 0, 0, false), closeToPixel(23));
      expect(xScale.getPixelForValue(0, 0, 0, true), closeToPixel(23));
      expect(xScale.getValueForPixel(33), 0);

      expect(xScale.getPixelForValue(0, 4, 0, false), closeToPixel(487));
      expect(xScale.getPixelForValue(0, 4, 0, true), closeToPixel(487));
      expect(xScale.getValueForPixel(487), 4);

      (xScale.options['gridLines'] as Map)['offsetGridLines'] = true;

      expect(xScale.getPixelForValue(0, 0, 0, false), closeToPixel(23));
      expect(xScale.getPixelForValue(0, 0, 0, true), closeToPixel(69));
      expect(xScale.getValueForPixel(33), 0);
      expect(xScale.getValueForPixel(78), 0);

      expect(xScale.getPixelForValue(0, 4, 0, false), closeToPixel(395));
      expect(xScale.getPixelForValue(0, 4, 0, true), closeToPixel(441));
      expect(xScale.getValueForPixel(397), 4);
      expect(xScale.getValueForPixel(441), 4);
    });

    test('Should get the correct pixel for a value when there are repeated labels', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'yAxisID': 'yScale0',
              'data': <dynamic>[10, 5, 0, 25, 78],
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick_last'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'category',
                'position': 'bottom',
              },
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{
                'id': 'yScale0',
                'type': 'linear',
              },
            ],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;
      expect(xScale.getPixelForValue('tick_1', 0, 0, false), closeToPixel(23));
      expect(xScale.getPixelForValue('tick_1', 1, 0, false), closeToPixel(139));
    });

    test('Should get the correct pixel for a value when horizontal and zoomed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'yAxisID': 'yScale0',
              'data': <dynamic>[10, 5, 0, 25, 78],
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick_last'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'category',
                'position': 'bottom',
                'ticks': <String, dynamic>{
                  'min': 'tick2',
                  'max': 'tick4',
                },
              },
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{
                'id': 'yScale0',
                'type': 'linear',
              },
            ],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;
      expect(xScale.getPixelForValue(0, 1, 0, false), closeToPixel(23));
      expect(xScale.getPixelForValue(0, 1, 0, true), closeToPixel(23));

      expect(xScale.getPixelForValue(0, 3, 0, false), closeToPixel(496));
      expect(xScale.getPixelForValue(0, 3, 0, true), closeToPixel(496));

      (xScale.options['gridLines'] as Map)['offsetGridLines'] = true;

      expect(xScale.getPixelForValue(0, 1, 0, false), closeToPixel(23));
      expect(xScale.getPixelForValue(0, 1, 0, true), closeToPixel(102));

      expect(xScale.getPixelForValue(0, 3, 0, false), closeToPixel(338));
      expect(xScale.getPixelForValue(0, 3, 0, true), closeToPixel(419));
    });

    test('should get the correct pixel for a value when vertical', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'yAxisID': 'yScale0',
              'data': <dynamic>['3', '5', '1', '4', '2'],
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
          'yLabels': <dynamic>['1', '2', '3', '4', '5'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'category',
                'position': 'bottom',
              },
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{
                'id': 'yScale0',
                'type': 'category',
                'position': 'left',
              },
            ],
          },
        },
      });

      final yScale = chart.scales['yScale0']!;
      expect(yScale.getPixelForValue(0, 0, 0, false), 32);
      expect(yScale.getPixelForValue(0, 0, 0, true), 32);
      expect(yScale.getValueForPixel(32), 0);

      expect(yScale.getPixelForValue(0, 4, 0, false), 484);
      expect(yScale.getPixelForValue(0, 4, 0, true), 484);
      expect(yScale.getValueForPixel(484), 4);

      (yScale.options['gridLines'] as Map)['offsetGridLines'] = true;

      expect(yScale.getPixelForValue(0, 0, 0, false), 32);
      expect(yScale.getPixelForValue(0, 0, 0, true), 77);
      expect(yScale.getValueForPixel(32), 0);
      expect(yScale.getValueForPixel(77), 0);

      expect(yScale.getPixelForValue(0, 4, 0, false), 394);
      expect(yScale.getPixelForValue(0, 4, 0, true), 439);
      expect(yScale.getValueForPixel(394), 4);
      expect(yScale.getValueForPixel(439), 4);
    });

    test('should get the correct pixel for a value when vertical and zoomed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'yAxisID': 'yScale0',
              'data': <dynamic>['3', '5', '1', '4', '2'],
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5'],
          'yLabels': <dynamic>['1', '2', '3', '4', '5'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'category',
                'position': 'bottom',
              },
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{
                'id': 'yScale0',
                'type': 'category',
                'position': 'left',
                'ticks': <String, dynamic>{
                  'min': '2',
                  'max': '4',
                },
              },
            ],
          },
        },
      });

      final yScale = chart.scales['yScale0']!;

      expect(yScale.getPixelForValue(0, 1, 0, false), 32);
      expect(yScale.getPixelForValue(0, 1, 0, true), 32);

      expect(yScale.getPixelForValue(0, 3, 0, false), 484);
      expect(yScale.getPixelForValue(0, 3, 0, true), 484);

      (yScale.options['gridLines'] as Map)['offsetGridLines'] = true;

      expect(yScale.getPixelForValue(0, 1, 0, false), 32);
      expect(yScale.getPixelForValue(0, 1, 0, true), 107);

      expect(yScale.getPixelForValue(0, 3, 0, false), 333);
      expect(yScale.getPixelForValue(0, 3, 0, true), 409);
    });
  });
}
