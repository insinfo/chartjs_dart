// Port of Chart.js 2.6.0 `test/specs/scale.linear.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/scale_service.dart' as scaleService;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';
import 'scale_spec_helpers.dart';

/// `{scales: {yAxes: [...]}}` helper-free literal builders keep the JS shape.
Map<String, dynamic> _yAxis(String id, [Map<String, dynamic>? extra]) =>
    <String, dynamic>{'id': id, 'type': 'linear', ...?extra};

void main() {
  setUpChartTests();

  group('Linear Scale', () {
    setUp(ensureChartInitialized);

    test('Should register the constructor with the scale service', () {
      final constructor = scaleService.getScaleConstructor('linear');
      expect(constructor, isNotNull);
      expect(constructor, isA<Function>());
    });

    test('Should have the correct default config', () {
      final defaultConfig = scaleService.getScaleDefaults('linear');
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
          'callback': (defaultConfig['ticks'] as Map)['callback'], // make this work nicer, then check below
          'autoSkip': true,
          'autoSkipPadding': 0,
          'labelOffset': 0,
        },
      }));

      expect((defaultConfig['ticks'] as Map)['callback'], isA<Function>());
    });

    test('Should correctly determine the max & min data values', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 0, -5, 78, -100]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[-1000, 1000]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[150]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0'), _yAxis('yScale1')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -100);
      expect(chart.scales['yScale0']!.max, 150);
    });

    test('Should correctly determine the max & min of string data values', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>['10', '5', '0', '-5', '78', '-100']},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>['-1000', '1000']},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>['150']},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0'), _yAxis('yScale1')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -100);
      expect(chart.scales['yScale0']!.max, 150);
    });

    test('Should correctly determine the max & min when no values provided and suggested minimum and maximum are set', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'suggestedMin': -10, 'suggestedMax': 15},
              }),
            ],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -10);
      expect(chart.scales['yScale0']!.max, 15);
    });

    test('Should correctly determine the max & min data values ignoring hidden datasets', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>['10', '5', '0', '-5', '78', '-100']},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>['-1000', '1000']},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>['150'], 'hidden': true},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0'), _yAxis('yScale1')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -100);
      expect(chart.scales['yScale0']!.max, 80);
    });

    test('Should correctly determine the max & min data values ignoring data that is NaN', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'yAxisID': 'yScale0',
              'data': <dynamic>[null, 90, double.nan, null, 45, 30, double.infinity, double.negativeInfinity],
            },
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0')],
          },
        },
      });

      expect(chart.scales['yScale0']!.min, 30);
      expect(chart.scales['yScale0']!.max, 90);

      // Scale is now stacked
      chart.scales['yScale0']!.options['stacked'] = true;
      chart.update();

      expect(chart.scales['yScale0']!.min, 0);
      expect(chart.scales['yScale0']!.max, 90);
    });

    Map<String, dynamic> scatterConfig() => <String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'xAxisID': 'xScale0',
                'yAxisID': 'yScale0',
                'data': <dynamic>[
                  <String, dynamic>{'x': 10, 'y': 100},
                  <String, dynamic>{'x': -10, 'y': 0},
                  <String, dynamic>{'x': 0, 'y': 0},
                  <String, dynamic>{'x': 99, 'y': 7},
                ],
              },
            ],
          },
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'id': 'xScale0', 'type': 'linear', 'position': 'bottom'},
              ],
              'yAxes': <dynamic>[_yAxis('yScale0')],
            },
          },
        };

    test('Should correctly determine the max & min for scatter data', () {
      final chart = acquireChart(scatterConfig());
      chart.update();

      expect(chart.scales['xScale0']!.min, -20);
      expect(chart.scales['xScale0']!.max, 100);
      expect(chart.scales['yScale0']!.min, 0);
      expect(chart.scales['yScale0']!.max, 100);
    });

    test('Should correctly get the label for the given index', () {
      final chart = acquireChart(scatterConfig());
      chart.update();

      expect(chart.scales['yScale0']!.getLabelForIndex(3, 0), 7);
    });

    test('Should correctly determine the min and max data values when stacked mode is turned on', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 0, -5, 78, -100], 'type': 'bar'},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[-1000, 1000]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[150, 0, 0, -100, -10, 9], 'type': 'bar'},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 10, 10, 10, 10, 10], 'type': 'line'},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{'stacked': true}),
              _yAxis('yScale1'),
            ],
          },
        },
      });
      chart.update();

      expect(chart.scales['yScale0']!.min, -150);
      expect(chart.scales['yScale0']!.max, 200);
    });

    test('Should correctly determine the min and max data values when stacked mode is turned on and there are hidden datasets', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 0, -5, 78, -100]},
            <String, dynamic>{'yAxisID': 'yScale1', 'data': <dynamic>[-1000, 1000]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[150, 0, 0, -100, -10, 9]},
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 20, 30, 40, 50, 60], 'hidden': true},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{'stacked': true}),
              _yAxis('yScale1'),
            ],
          },
        },
      });
      chart.update();

      expect(chart.scales['yScale0']!.min, -150);
      expect(chart.scales['yScale0']!.max, 200);
    });

    test('Should correctly determine the min and max data values when stacked mode is turned on there are multiple types of datasets', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'type': 'bar', 'data': <dynamic>[10, 5, 0, -5, 78, -100]},
            <String, dynamic>{'type': 'line', 'data': <dynamic>[10, 10, 10, 10, 10, 10]},
            <String, dynamic>{'type': 'bar', 'data': <dynamic>[150, 0, 0, -100, -10, 9]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{'stacked': true}),
            ],
          },
        },
      });

      chart.scales['yScale0']!.determineDataLimits();
      expect(chart.scales['yScale0']!.min, -105);
      expect(chart.scales['yScale0']!.max, 160);
    });

    test('Should ensure that the scale has a max and min that are not equal', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -1);
      expect(chart.scales['yScale0']!.max, 1);
    });

    test('Should ensure that the scale has a max and min that are not equal when beginAtZero is set', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'beginAtZero': true},
              }),
            ],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, 0);
      expect(chart.scales['yScale0']!.max, 1);
    });

    test('Should use the suggestedMin and suggestedMax options', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[1, 1, 1, 2, 1, 0]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'suggestedMax': 10, 'suggestedMin': -10},
              }),
            ],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, -10);
      expect(chart.scales['yScale0']!.max, 10);
    });

    test('Should use the min and max options', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[1, 1, 1, 2, 1, 0]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'max': 1010, 'min': -1010},
              }),
            ],
          },
        },
      });

      final yScale0 = chart.scales['yScale0']!;
      expect(yScale0, isNotNull); // must construct
      expect(yScale0.min, -1010);
      expect(yScale0.max, 1010);
      expect(yScale0.ticks[0], '1010');
      expect(yScale0.ticks[yScale0.ticks.length - 1], '-1010');
    });

    test('Should use min, max and stepSize to create fixed spaced ticks', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 3, 6, 8, 3, 1]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd', 'e', 'f'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'min': 1, 'max': 11, 'stepSize': 2},
              }),
            ],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.min, 1);
      expect(chart.scales['yScale0']!.max, 11);
      expect(chart.scales['yScale0']!.ticks, equals(['11', '9', '7', '5', '3', '1']));
    });

    test('should forcibly include 0 in the range if the beginAtZero option is used', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[20, 30, 40, 50]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0')],
          },
        },
      });

      expect(chart.scales['yScale0'], isNotNull); // must construct
      expect(chart.scales['yScale0']!.ticks, equals(['50', '45', '40', '35', '30', '25', '20']));

      (chart.scales['yScale0']!.options['ticks'] as Map)['beginAtZero'] = true;
      chart.update();
      expect(chart.scales['yScale0']!.ticks, equals(['50', '45', '40', '35', '30', '25', '20', '15', '10', '5', '0']));

      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[-20, -30, -40, -50];
      chart.update();
      expect(chart.scales['yScale0']!.ticks,
          equals(['0', '-5', '-10', '-15', '-20', '-25', '-30', '-35', '-40', '-45', '-50']));

      (chart.scales['yScale0']!.options['ticks'] as Map)['beginAtZero'] = false;
      chart.update();
      expect(chart.scales['yScale0']!.ticks, equals(['-20', '-25', '-30', '-35', '-40', '-45', '-50']));
    });

    test('Should generate tick marks in the correct order in reversed mode', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 0, 25, 78]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
                'ticks': <String, dynamic>{'reverse': true},
              }),
            ],
          },
        },
      });

      expect(chart.scales['yScale0']!.ticks, equals(['0', '10', '20', '30', '40', '50', '60', '70', '80']));
      expect(chart.scales['yScale0']!.start, 80);
      expect(chart.scales['yScale0']!.end, 0);
    });

    test('should use the correct number of decimal places in the default format function', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[0.06, 0.005, 0, 0.025, 0.0078]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[_yAxis('yScale0')],
          },
        },
      });
      expect(chart.scales['yScale0']!.ticks, equals(['0.06', '0.05', '0.04', '0.03', '0.02', '0.01', '0']));
    });

    test('Should build labels using the user supplied callback', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'yAxisID': 'yScale0', 'data': <dynamic>[10, 5, 0, 25, 78]},
          ],
          'labels': <dynamic>['a', 'b', 'c', 'd'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              _yAxis('yScale0', <String, dynamic>{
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
      expect(chart.scales['yScale0']!.ticks, equals(['0', '1', '2', '3', '4', '5', '6', '7', '8']));
    });

    test('Should get the correct pixel value for a point', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'xAxisID': 'xScale0', 'yAxisID': 'yScale0', 'data': <dynamic>[]},
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale0', 'type': 'linear', 'position': 'bottom'},
            ],
            'yAxes': <dynamic>[_yAxis('yScale0')],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;
      expect(xScale.getPixelForValue(1, 0, 0), closeToPixel(501)); // right - paddingRight
      expect(xScale.getPixelForValue(-1, 0, 0), closeToPixel(31)); // left + paddingLeft
      expect(xScale.getPixelForValue(0, 0, 0), closeToPixel(266)); // halfway*/

      expect(xScale.getValueForPixel(501), jasmineCloseTo(1, 1e-2));
      expect(xScale.getValueForPixel(31), jasmineCloseTo(-1, 1e-2));
      expect(xScale.getValueForPixel(266), jasmineCloseTo(0, 1e-2));

      final yScale = chart.scales['yScale0']!;
      expect(yScale.getPixelForValue(1, 0, 0), closeToPixel(32)); // right - paddingRight
      expect(yScale.getPixelForValue(-1, 0, 0), closeToPixel(484)); // left + paddingLeft
      expect(yScale.getPixelForValue(0, 0, 0), closeToPixel(258)); // halfway*/

      expect(yScale.getValueForPixel(32), 1);
      expect(yScale.getValueForPixel(484), -1);
      expect(yScale.getValueForPixel(258), 0);
    });

    test('should fit correctly', () {
      final chart = acquireChart(scatterConfig());

      final xScale = chart.scales['xScale0']!;
      expect(xScale.paddingTop, closeToPixel(0));
      expect(xScale.paddingBottom, closeToPixel(0));
      expect(xScale.paddingLeft, closeToPixel(0));
      expect(xScale.paddingRight, closeToPixel(0));
      expect(xScale.width, closeToPixel(468));
      expect(xScale.height, closeToPixel(28));

      final yScale = chart.scales['yScale0']!;
      expect(yScale.paddingTop, closeToPixel(0));
      expect(yScale.paddingBottom, closeToPixel(0));
      expect(yScale.paddingLeft, closeToPixel(0));
      expect(yScale.paddingRight, closeToPixel(0));
      expect(yScale.width, closeToPixel(30));
      expect(yScale.height, closeToPixel(452));

      // Extra size when scale label showing
      (xScale.options['scaleLabel'] as Map)['display'] = true;
      (yScale.options['scaleLabel'] as Map)['display'] = true;
      chart.update();

      expect(xScale.paddingTop, closeToPixel(0));
      expect(xScale.paddingBottom, closeToPixel(0));
      expect(xScale.paddingLeft, closeToPixel(0));
      expect(xScale.paddingRight, closeToPixel(0));
      expect(xScale.width, closeToPixel(450));
      expect(xScale.height, closeToPixel(46));

      expect(yScale.paddingTop, closeToPixel(0));
      expect(yScale.paddingBottom, closeToPixel(0));
      expect(yScale.paddingLeft, closeToPixel(0));
      expect(yScale.paddingRight, closeToPixel(0));
      expect(yScale.width, closeToPixel(48));
      expect(yScale.height, closeToPixel(434));
    });

    test('should fit correctly when display is turned off', () {
      final config = scatterConfig();
      ((config['options'] as Map)['scales'] as Map)['yAxes'] = <dynamic>[
        _yAxis('yScale0', <String, dynamic>{
          'gridLines': <String, dynamic>{'drawTicks': false, 'drawBorder': false},
          'scaleLabel': <String, dynamic>{'display': false},
          'ticks': <String, dynamic>{'display': false, 'padding': 0},
        }),
      ];
      final chart = acquireChart(config);

      final yScale = chart.scales['yScale0']!;
      expect(yScale.width, closeToPixel(0));
    });

    test('max and min value should be valid and finite when charts datasets are hidden', () {
      final barData = <String, dynamic>{
        'labels': <dynamic>['S1', 'S2', 'S3'],
        'datasets': <dynamic>[
          <String, dynamic>{'label': 'Closed', 'backgroundColor': '#382765', 'data': <dynamic>[2500, 2000, 1500]},
          <String, dynamic>{'label': 'In Progress', 'backgroundColor': '#7BC225', 'data': <dynamic>[1000, 2000, 1500]},
          <String, dynamic>{'label': 'Assigned', 'backgroundColor': '#ffC225', 'data': <dynamic>[1000, 2000, 1500]},
        ],
      };

      final chart = acquireChart(<String, dynamic>{
        'type': 'horizontalBar',
        'data': barData,
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'stacked': true},
            ],
          },
        },
      });

      final datasets = barData['datasets'] as List;
      for (var index = 0; index < datasets.length; index++) {
        final meta = chart.getDatasetMeta(index);
        meta.hidden = true;
        chart.update();
      }

      expect(chart.scales['x-axis-0']!.min, 0);
      expect(chart.scales['x-axis-0']!.max, 1);
    });
  });
}
