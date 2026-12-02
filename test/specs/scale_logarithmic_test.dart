// Port of Chart.js 2.6.0 `test/specs/scale.logarithmic.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/scale_service.dart' as scaleService;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';
import 'scale_spec_helpers.dart';

Map<String, dynamic> _logAxis(String id, [Map<String, dynamic>? extra]) =>
    <String, dynamic>{'id': id, 'type': 'logarithmic', ...?extra};

Object? _identity(Object? value) => value;

/// PORT NOTE: `expect(scale).toEqual(jasmine.objectContaining({ticks, start, end}))`
/// is checked field by field.
void _expectTicksStartEnd(Scale scale, List<Object> ticks, num start, num end) {
  expect(scale.ticks, equals(ticks));
  expect(scale.start, start);
  expect(scale.end, end);
}

void main() {
  setUpChartTests();

  group('Logarithmic Scale tests', () {
    setUp(ensureChartInitialized);

    test('should register the constructor with the scale service', () {
      final constructor = scaleService.getScaleConstructor('logarithmic');
      expect(constructor, isNotNull);
      expect(constructor, isA<Function>());
    });

    test('should have the correct default config', () {
      final defaultConfig = scaleService.getScaleDefaults('logarithmic');
      expect(defaultConfig, equals(<String, dynamic>{
        'display': true,
        'gridLines': <String, dynamic>{
          'color': 'rgba(0, 0, 0, 0.1)',
          'drawBorder': true,
          'drawOnChartArea': true,
          'drawTicks': true,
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
        'position': 'left',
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

    test('should correctly determine the max & min data values', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[42, 1000, 64, 100]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[10, 5, 5000, 78, 450]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[150]},
            <String, dynamic>{'yAxisID': 'yScale2', 'data': <dynamic>[20, 0, 150, 1800, 3040]},
            <String, dynamic>{'yAxisID': 'yScale3', 'data': <dynamic>[67, 0.0004, 0, 820, 0.001]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale0'), _logAxis('yScale1'), _logAxis('yScale2'), _logAxis('yScale3')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, 10);
      expect(chart.scales['yScale0']!.max, 1000);

      expect(chart.scales['yScale1'], isNotNull); // must construct
      expect(chart.scales['yScale1']!.min, 1);
      expect(chart.scales['yScale1']!.max, 5000);

      expect(chart.scales['yScale2'], isNotNull); // must construct
      expect(chart.scales['yScale2']!.min, 0);
      expect(chart.scales['yScale2']!.max, 4000);

      expect(chart.scales['yScale3'], isNotNull); // must construct
      expect(chart.scales['yScale3']!.min, 0);
      expect(chart.scales['yScale3']!.max, 900);
    });

    test('should correctly determine the max & min of string data values', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>['42', '1000', '64', '100']},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>['10', '5', '5000', '78', '450']},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>['150']},
            <String, dynamic>{'yAxisID': 'yScale2', 'data': <dynamic>['20', '0', '150', '1800', '3040']},
            <String, dynamic>{'yAxisID': 'yScale3', 'data': <dynamic>['67', '0.0004', '0', '820', '0.001']},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale0'), _logAxis('yScale1'), _logAxis('yScale2'), _logAxis('yScale3')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, 10);
      expect(chart.scales['yScale0']!.max, 1000);

      expect(chart.scales['yScale1'], isNotNull); // must construct
      expect(chart.scales['yScale1']!.min, 1);
      expect(chart.scales['yScale1']!.max, 5000);

      expect(chart.scales['yScale2'], isNotNull); // must construct
      expect(chart.scales['yScale2']!.min, 0);
      expect(chart.scales['yScale2']!.max, 4000);

      expect(chart.scales['yScale3'], isNotNull); // must construct
      expect(chart.scales['yScale3']!.min, 0);
      expect(chart.scales['yScale3']!.max, 900);
    });

    test('should correctly determine the max & min data values when there are hidden datasets', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[10, 5, 5000, 78, 450]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[42, 1000, 64, 100]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[50000], 'hidden': true},
            <String, dynamic>{'yAxisID': 'yScale2', 'data': <dynamic>[20, 0, 7400, 14, 291]},
            <String, dynamic>{'yAxisID': 'yScale2', 'data': <dynamic>[6, 0.0007, 9, 890, 60000], 'hidden': true},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale0'), _logAxis('yScale1'), _logAxis('yScale2')],
          },
        },
      });

      expect(chart.scales['yScale1'], isNotNull); // must construct
      expect(chart.scales['yScale1']!.min, 1);
      expect(chart.scales['yScale1']!.max, 5000);

      expect(chart.scales['yScale2'], isNotNull); // must construct
      expect(chart.scales['yScale2']!.min, 0);
      expect(chart.scales['yScale2']!.max, 8000);
    });

    test('should correctly determine the max & min data values when there is NaN data', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[null, 10, null, 5, 5000, double.nan, 78, 450]},
            <String, dynamic>{
              'yAxisID': 'yScale0',
              'data': <dynamic>[null, 28, null, 1000, 500, double.nan, 50, 42, double.infinity, double.negativeInfinity],
            },
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[null, 30, null, 9400, 0, double.nan, 54, 836]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[null, 0, null, 800, 9, double.nan, 894, 21]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale0'), _logAxis('yScale1')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, 1);
      expect(chart.scales['yScale0']!.max, 5000);

      // Turn on stacked mode since it uses it's own
      (((chart.options['scales'] as Map)['yAxes'] as List)[0] as Map)['stacked'] = true;
      chart.update();

      expect(chart.scales['yScale0']!.min, 10);
      expect(chart.scales['yScale0']!.max, 6000);

      expect(chart.scales['yScale1'], isNotNull); // must construct
      expect(chart.scales['yScale1']!.min, 0);
      expect(chart.scales['yScale1']!.max, 10000);
    });

    test('should correctly determine the max & min for scatter data', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 100},
                <String, dynamic>{'x': 2, 'y': 6},
                <String, dynamic>{'x': 65, 'y': 121},
                <String, dynamic>{'x': 99, 'y': 7},
              ],
            },
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[_logAxis('xScale', <String, dynamic>{'position': 'bottom'})],
            'yAxes': <dynamic>[_logAxis('yScale')],
          },
        },
      });

      expect(chart.scales['xScale']!.min, 1);
      expect(chart.scales['xScale']!.max, 100);

      expect(chart.scales['yScale']!.min, 1);
      expect(chart.scales['yScale']!.max, 200);
    });

    test('should correctly determine the max & min for scatter data when 0 values are present', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[
                <String, dynamic>{'x': 7, 'y': 950},
                <String, dynamic>{'x': 289, 'y': 0},
                <String, dynamic>{'x': 0, 'y': 8},
                <String, dynamic>{'x': 23, 'y': 0.04},
              ],
            },
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[_logAxis('xScale', <String, dynamic>{'position': 'bottom'})],
            'yAxes': <dynamic>[_logAxis('yScale')],
          },
        },
      });

      expect(chart.scales['xScale']!.min, 0);
      expect(chart.scales['xScale']!.max, 300);

      expect(chart.scales['yScale']!.min, 0);
      expect(chart.scales['yScale']!.max, 1000);
    });

    test('should correctly determine the min and max data values when stacked mode is turned on', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'type': 'bar', 'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 1, 5, 78, 100]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[0, 1000]},
            <String, dynamic>{'type': 'bar', 'yAxisID': 'yScale0', 'data': <dynamic>[150, 10, 10, 100, 10, 9]},
            <String, dynamic>{'type': 'line', 'yAxisID': 'yScale0', 'data': <dynamic>[100, 100, 100, 100, 100, 100]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale0', <String, dynamic>{'stacked': true}),
              _logAxis('yScale1'),
            ],
          },
        },
      });

      expect(chart.scales['yScale0']!.min, 10);
      expect(chart.scales['yScale0']!.max, 200);
    });

    test('should correctly determine the min and max data values when stacked mode is turned on ignoring hidden datasets', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 1, 5, 78, 100], 'type': 'bar'},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[0, 1000], 'type': 'bar'},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[150, 10, 10, 100, 10, 9], 'type': 'bar'},
            <String, dynamic>{
              'yAxisID': 'yScale0',
              'data': <dynamic>[10000, 10000, 10000, 10000, 10000, 10000],
              'hidden': true,
              'type': 'bar',
            },
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale0', <String, dynamic>{'stacked': true}),
              _logAxis('yScale1'),
            ],
          },
        },
      });

      expect(chart.scales['yScale0']!.min, 10);
      expect(chart.scales['yScale0']!.max, 200);
    });

    test('should ensure that the scale has a max and min that are not equal', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale')],
          },
        },
      });

      expect(chart.scales['yScale']!.min, 1);
      expect(chart.scales['yScale']!.max, 10);

      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[0.15, 0.15];
      chart.update();

      expect(chart.scales['yScale']!.min, 0.01);
      expect(chart.scales['yScale']!.max, 1);
    });

    test('should use the min and max options', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[1, 1, 1, 2, 1, 0]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'min': 10, 'max': 1010, 'callback': _identity},
              }),
            ],
          },
        },
      });

      final yScale = chart.scales['yScale']!;
      final tickCount = yScale.ticks.length;
      expect(yScale.min, 10);
      expect(yScale.max, 1010);
      expect(yScale.ticks[0], 1010);
      expect(yScale.ticks[tickCount - 1], 10);
    });

    test('should generate tick marks', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[10, 5, 1, 25, 78]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'callback': _identity},
              }),
            ],
          },
        },
      });

      // Counts down because the lines are drawn top to bottom
      _expectTicksStartEnd(chart.scales['yScale']!,
          [80, 70, 60, 50, 40, 30, 20, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1], 1, 80);
    });

    test('should generate tick marks when 0 values are present', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[11, 0.8, 0, 28, 7]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'callback': _identity},
              }),
            ],
          },
        },
      });

      // Counts down because the lines are drawn top to bottom
      _expectTicksStartEnd(chart.scales['yScale']!,
          [30, 20, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0.9, 0.8, 0], 0, 30);
    });

    test('should generate tick marks in the correct order in reversed mode', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[10, 5, 1, 25, 78]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'reverse': true, 'callback': _identity},
              }),
            ],
          },
        },
      });

      // Counts down because the lines are drawn top to bottom
      _expectTicksStartEnd(chart.scales['yScale']!,
          [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 20, 30, 40, 50, 60, 70, 80], 80, 1);
    });

    test('should generate tick marks in the correct order in reversed mode when 0 values are present', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[21, 9, 0, 10, 25]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'reverse': true, 'callback': _identity},
              }),
            ],
          },
        },
      });

      // Counts down because the lines are drawn top to bottom
      _expectTicksStartEnd(chart.scales['yScale']!, [0, 9, 10, 20, 30], 30, 0);
    });

    test('should build labels using the default template', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[10, 5, 1, 25, 0, 78]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale')],
          },
        },
      });

      expect(chart.scales['yScale']!.ticks,
          equals(['8e+1', '', '', '5e+1', '', '', '2e+1', '1e+1', '', '', '', '', '5e+0', '', '', '2e+0', '1e+0', '0']));
    });

    test('should build labels using the user supplied callback', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[10, 5, 1, 25, 78]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{
                  'callback': (Object? value, int index) {
                    return index.toString();
                  },
                },
              }),
            ],
          },
        },
      });

      // Just the index
      expect(chart.scales['yScale']!.ticks,
          equals(['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13', '14', '15', '16']));
    });

    test('should correctly get the correct label for a data item', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 5000, 78, 450]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[1, 1000, 10, 100]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[150]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_logAxis('yScale0'), _logAxis('yScale1')],
          },
        },
      });

      expect(chart.scales['yScale1']!.getLabelForIndex(0, 2), 150);
    });

    test('should get the correct pixel value for a point', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale', // for the horizontal scale
              'yAxisID': 'yScale',
              'data': <dynamic>[
                <String, dynamic>{'x': 10, 'y': 10},
                <String, dynamic>{'x': 5, 'y': 5},
                <String, dynamic>{'x': 1, 'y': 1},
                <String, dynamic>{'x': 25, 'y': 25},
                <String, dynamic>{'x': 78, 'y': 78},
              ],
            },
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[_logAxis('xScale')],
            'yAxes': <dynamic>[_logAxis('yScale')],
          },
        },
      });

      final xScale = chart.scales['xScale']!;
      expect(xScale.getPixelForValue(80, 0, 0), closeToPixel(495)); // right - paddingRight
      expect(xScale.getPixelForValue(1, 0, 0), closeToPixel(37)); // left + paddingLeft
      expect(xScale.getPixelForValue(10, 0, 0), closeToPixel(278)); // halfway
      expect(xScale.getPixelForValue(0, 0, 0), closeToPixel(37)); // 0 is invalid, put it on the left.

      expect(xScale.getValueForPixel(495), closeToPixel(80));
      expect(xScale.getValueForPixel(48), jasmineCloseTo(1, 1e-4));
      expect(xScale.getValueForPixel(278), jasmineCloseTo(10, 1e-4));

      final yScale = chart.scales['yScale']!;
      expect(yScale.getPixelForValue(80, 0, 0), closeToPixel(32)); // top + paddingTop
      expect(yScale.getPixelForValue(1, 0, 0), closeToPixel(484)); // bottom - paddingBottom
      expect(yScale.getPixelForValue(10, 0, 0), closeToPixel(246)); // halfway
      expect(yScale.getPixelForValue(0, 0, 0), closeToPixel(484)); // 0 is invalid. force it on bottom

      expect(yScale.getValueForPixel(32), jasmineCloseTo(80, 1e-4));
      expect(yScale.getValueForPixel(484), jasmineCloseTo(1, 1e-4));
      expect(yScale.getValueForPixel(246), jasmineCloseTo(10, 1e-4));
    });

    test('should get the correct pixel value for a point when 0 values are present', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale', 'data': <dynamic>[0.063, 4, 0, 63, 10, 0.5]},
          ],
          'labels': <dynamic>[],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _logAxis('yScale', <String, dynamic>{
                'ticks': <String, dynamic>{'reverse': false},
              }),
            ],
          },
        },
      });

      final yScale = chart.scales['yScale']!;
      expect(yScale.getPixelForValue(70, 0, 0), closeToPixel(32)); // top + paddingTop
      expect(yScale.getPixelForValue(0, 0, 0), closeToPixel(484)); // bottom - paddingBottom
      expect(yScale.getPixelForValue(0.063, 0, 0), closeToPixel(475)); // minNotZero 2% from range
      expect(yScale.getPixelForValue(0.5, 0, 0), closeToPixel(344));
      expect(yScale.getPixelForValue(4, 0, 0), closeToPixel(213));
      expect(yScale.getPixelForValue(10, 0, 0), closeToPixel(155));
      expect(yScale.getPixelForValue(63, 0, 0), closeToPixel(38.5));

      ((((chart.options['scales'] as Map)['yAxes'] as List)[0] as Map)['ticks'] as Map)['reverse'] = true; // Reverse mode
      chart.update();

      expect(yScale.getPixelForValue(70, 0, 0), closeToPixel(484)); // bottom - paddingBottom
      expect(yScale.getPixelForValue(0, 0, 0), closeToPixel(32)); // top + paddingTop
      expect(yScale.getPixelForValue(0.063, 0, 0), closeToPixel(41)); // minNotZero 2% from range
      expect(yScale.getPixelForValue(0.5, 0, 0), closeToPixel(172));
      expect(yScale.getPixelForValue(4, 0, 0), closeToPixel(303));
      expect(yScale.getPixelForValue(10, 0, 0), closeToPixel(361));
      expect(yScale.getPixelForValue(63, 0, 0), closeToPixel(477));
    });
  });
}
