// Port of Chart.js 2.6.0 `test/specs/core.layoutService.tests.js`.
@TestOn('browser')
library;

import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

const String _xit = 'PORT: xit (pending) in the original spec';

Map<String, num> _canvas150x250() => <String, num>{'height': 150, 'width': 250};

void main() {
  setUpChartTests();

  // Tests of the scale service
  group('Test the layout service', () {
    // Disable tests which need to be rewritten based on changes introduced by
    // the following changes: https://github.com/chartjs/Chart.js/pull/2346
    // using xit marks the test as pending: http://jasmine.github.io/2.0/introduction.html#section-Pending_Specs
    test('should fit a simple chart with 2 scales', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 5, 0, 25, 78, -10]
            }
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale', 'type': 'category'}
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'yScale', 'type': 'linear'}
            ],
          },
        },
      }, <String, dynamic>{
        'canvas': _canvas150x250(),
      });

      expect(chart.chartArea!['bottom'], closeToPixel(112));
      expect(chart.chartArea!['left'], closeToPixel(41));
      expect(chart.chartArea!['right'], closeToPixel(250));
      expect(chart.chartArea!['top'], closeToPixel(32));

      // Is xScale at the right spot
      expect(chart.scales['xScale']!.bottom, closeToPixel(150));
      expect(chart.scales['xScale']!.left, closeToPixel(41));
      expect(chart.scales['xScale']!.right, closeToPixel(250));
      expect(chart.scales['xScale']!.top, closeToPixel(112));
      expect(chart.scales['xScale']!.labelRotation, closeTo(25, 0.005));

      // Is yScale at the right spot
      expect(chart.scales['yScale']!.bottom, closeToPixel(112));
      expect(chart.scales['yScale']!.left, closeToPixel(0));
      expect(chart.scales['yScale']!.right, closeToPixel(41));
      expect(chart.scales['yScale']!.top, closeToPixel(32));
      expect(chart.scales['yScale']!.labelRotation, closeTo(0, 0.005));
    }, skip: _xit);

    test('should fit scales that are in the top and right positions', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 5, 0, 25, 78, -10]
            }
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale', 'type': 'category', 'position': 'top'}
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'yScale', 'type': 'linear', 'position': 'right'}
            ],
          },
        },
      }, <String, dynamic>{
        'canvas': _canvas150x250(),
      });

      expect(chart.chartArea!['bottom'], closeToPixel(150));
      expect(chart.chartArea!['left'], closeToPixel(0));
      expect(chart.chartArea!['right'], closeToPixel(209));
      expect(chart.chartArea!['top'], closeToPixel(71));

      // Is xScale at the right spot
      expect(chart.scales['xScale']!.bottom, closeToPixel(71));
      expect(chart.scales['xScale']!.left, closeToPixel(0));
      expect(chart.scales['xScale']!.right, closeToPixel(209));
      expect(chart.scales['xScale']!.top, closeToPixel(32));
      expect(chart.scales['xScale']!.labelRotation, closeTo(25, 0.005));

      // Is yScale at the right spot
      expect(chart.scales['yScale']!.bottom, closeToPixel(150));
      expect(chart.scales['yScale']!.left, closeToPixel(209));
      expect(chart.scales['yScale']!.right, closeToPixel(250));
      expect(chart.scales['yScale']!.top, closeToPixel(71));
      expect(chart.scales['yScale']!.labelRotation, closeTo(0, 0.005));
    }, skip: _xit);

    test('should fit scales that overlap the chart area', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'radar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 5, 0, 25, 78, -10]
            },
            <String, dynamic>{
              'data': <dynamic>[-19, -20, 0, -99, -50, 0]
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
        },
      });

      expect(chart.chartArea!['bottom'], closeToPixel(512));
      expect(chart.chartArea!['left'], closeToPixel(0));
      expect(chart.chartArea!['right'], closeToPixel(512));
      expect(chart.chartArea!['top'], closeToPixel(32));

      expect(chart.scale!.bottom, closeToPixel(512));
      expect(chart.scale!.left, closeToPixel(0));
      expect(chart.scale!.right, closeToPixel(512));
      expect(chart.scale!.top, closeToPixel(32));
      expect(chart.scale!.width, closeToPixel(512));
      expect(chart.scale!.height, closeToPixel(480));
    });

    test('should fit multiple axes in the same position', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'yAxisID': 'yScale1',
              'data': <dynamic>[10, 5, 0, 25, 78, -10]
            },
            <String, dynamic>{
              'yAxisID': 'yScale2',
              'data': <dynamic>[-19, -20, 0, -99, -50, 0]
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale', 'type': 'category'}
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'yScale1', 'type': 'linear'},
              <String, dynamic>{'id': 'yScale2', 'type': 'linear'},
            ],
          },
        },
      }, <String, dynamic>{
        'canvas': _canvas150x250(),
      });

      expect(chart.chartArea!['bottom'], closeToPixel(102));
      expect(chart.chartArea!['left'], closeToPixel(86));
      expect(chart.chartArea!['right'], closeToPixel(250));
      expect(chart.chartArea!['top'], closeToPixel(32));

      // Is xScale at the right spot
      expect(chart.scales['xScale']!.bottom, closeToPixel(150));
      expect(chart.scales['xScale']!.left, closeToPixel(86));
      expect(chart.scales['xScale']!.right, closeToPixel(250));
      expect(chart.scales['xScale']!.top, closeToPixel(103));
      expect(chart.scales['xScale']!.labelRotation, closeTo(50, 0.005));

      // Are yScales at the right spot
      expect(chart.scales['yScale1']!.bottom, closeToPixel(102));
      expect(chart.scales['yScale1']!.left, closeToPixel(0));
      expect(chart.scales['yScale1']!.right, closeToPixel(41));
      expect(chart.scales['yScale1']!.top, closeToPixel(32));
      expect(chart.scales['yScale1']!.labelRotation, closeTo(0, 0.005));

      expect(chart.scales['yScale2']!.bottom, closeToPixel(102));
      expect(chart.scales['yScale2']!.left, closeToPixel(41));
      expect(chart.scales['yScale2']!.right, closeToPixel(86));
      expect(chart.scales['yScale2']!.top, closeToPixel(32));
      expect(chart.scales['yScale2']!.labelRotation, closeTo(0, 0.005));
    }, skip: _xit);

    test('should fix a full width box correctly', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale1',
              'data': <dynamic>[10, 5, 0, 25, 78, -10]
            },
            <String, dynamic>{
              'xAxisID': 'xScale2',
              'data': <dynamic>[-19, -20, 0, -99, -50, 0]
            },
          ],
          'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale1', 'type': 'category'},
              <String, dynamic>{'id': 'xScale2', 'type': 'category', 'position': 'top', 'fullWidth': true},
            ],
            'yAxes': <dynamic>[
              <String, dynamic>{'id': 'yScale', 'type': 'linear'}
            ],
          },
        },
      });

      expect(chart.chartArea!['bottom'], closeToPixel(484));
      expect(chart.chartArea!['left'], closeToPixel(45));
      expect(chart.chartArea!['right'], closeToPixel(512));
      expect(chart.chartArea!['top'], closeToPixel(60));

      // Are xScales at the right spot
      expect(chart.scales['xScale1']!.bottom, closeToPixel(512));
      expect(chart.scales['xScale1']!.left, closeToPixel(45));
      expect(chart.scales['xScale1']!.right, closeToPixel(512));
      expect(chart.scales['xScale1']!.top, closeToPixel(484));

      expect(chart.scales['xScale2']!.bottom, closeToPixel(60));
      expect(chart.scales['xScale2']!.left, closeToPixel(0));
      expect(chart.scales['xScale2']!.right, closeToPixel(512));
      expect(chart.scales['xScale2']!.top, closeToPixel(32));

      // Is yScale at the right spot
      expect(chart.scales['yScale']!.bottom, closeToPixel(484));
      expect(chart.scales['yScale']!.left, closeToPixel(0));
      expect(chart.scales['yScale']!.right, closeToPixel(45));
      expect(chart.scales['yScale']!.top, closeToPixel(60));
    }, skip: _xit);

    group('padding settings', () {
      Map<String, dynamic> paddingConfig(Object? padding) => <String, dynamic>{
            'type': 'bar',
            'data': <String, dynamic>{
              'datasets': <dynamic>[
                <String, dynamic>{
                  'data': <dynamic>[10, 5, 0, 25, 78, -10]
                }
              ],
              'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
            },
            'options': <String, dynamic>{
              'scales': <String, dynamic>{
                'xAxes': <dynamic>[
                  <String, dynamic>{'id': 'xScale', 'type': 'category', 'display': false}
                ],
                'yAxes': <dynamic>[
                  <String, dynamic>{'id': 'yScale', 'type': 'linear', 'display': false}
                ],
              },
              'legend': <String, dynamic>{'display': false},
              'title': <String, dynamic>{'display': false},
              'layout': <String, dynamic>{'padding': padding},
            },
          };

      test('should apply a single padding to all dimensions', () {
        final chart = acquireChart(paddingConfig(10), <String, dynamic>{
          'canvas': _canvas150x250(),
        });

        expect(chart.chartArea!['bottom'], closeToPixel(140));
        expect(chart.chartArea!['left'], closeToPixel(10));
        expect(chart.chartArea!['right'], closeToPixel(240));
        expect(chart.chartArea!['top'], closeToPixel(10));
      });

      test('should apply padding in all positions', () {
        final chart = acquireChart(
            paddingConfig(<String, dynamic>{
              'left': 5,
              'right': 15,
              'top': 8,
              'bottom': 12,
            }),
            <String, dynamic>{
              'canvas': _canvas150x250(),
            });

        expect(chart.chartArea!['bottom'], closeToPixel(138));
        expect(chart.chartArea!['left'], closeToPixel(5));
        expect(chart.chartArea!['right'], closeToPixel(235));
        expect(chart.chartArea!['top'], closeToPixel(8));
      });

      test('should default to 0 padding if no dimensions specified', () {
        final chart = acquireChart(paddingConfig(<String, dynamic>{}), <String, dynamic>{
          'canvas': _canvas150x250(),
        });

        expect(chart.chartArea!['bottom'], closeToPixel(150));
        expect(chart.chartArea!['left'], closeToPixel(0));
        expect(chart.chartArea!['right'], closeToPixel(250));
        expect(chart.chartArea!['top'], closeToPixel(0));
      });
    });

    group('ordering by weight', () {
      test('should keep higher weights outside', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'bar',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 5, 0, 25, 78, -10]
              }
            ],
            'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
          },
          'options': <String, dynamic>{
            'legend': <String, dynamic>{'display': true, 'position': 'left'},
            'title': <String, dynamic>{'display': true, 'position': 'bottom'},
          },
        }, <String, dynamic>{
          'canvas': _canvas150x250(),
        });

        final xAxis = chart.scales['x-axis-0']!;
        final yAxis = chart.scales['y-axis-0']!;
        final legend = chart.legend!;
        final title = chart.titleBlock!;

        expect(yAxis.left, legend.right);
        expect(xAxis.bottom, title.top);
      });

      test('should correctly set weights of scales and order them', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'bar',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 5, 0, 25, 78, -10]
              }
            ],
            'labels': <dynamic>['tick1', 'tick2', 'tick3', 'tick4', 'tick5', 'tick6'],
          },
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'id': 'xScale0', 'type': 'category', 'display': true, 'weight': 1},
                <String, dynamic>{'id': 'xScale1', 'type': 'category', 'display': true, 'weight': 2},
                <String, dynamic>{'id': 'xScale2', 'type': 'category', 'display': true},
                <String, dynamic>{'id': 'xScale3', 'type': 'category', 'display': true, 'position': 'top', 'weight': 1},
                <String, dynamic>{'id': 'xScale4', 'type': 'category', 'display': true, 'position': 'top', 'weight': 2},
              ],
              'yAxes': <dynamic>[
                <String, dynamic>{'id': 'yScale0', 'type': 'linear', 'display': true, 'weight': 1},
                <String, dynamic>{'id': 'yScale1', 'type': 'linear', 'display': true, 'weight': 2},
                <String, dynamic>{'id': 'yScale2', 'type': 'linear', 'display': true},
                <String, dynamic>{'id': 'yScale3', 'type': 'linear', 'display': true, 'position': 'right', 'weight': 1},
                <String, dynamic>{'id': 'yScale4', 'type': 'linear', 'display': true, 'position': 'right', 'weight': 2},
              ],
            },
          },
        }, <String, dynamic>{
          'canvas': _canvas150x250(),
        });

        final xScale0 = chart.scales['xScale0']!;
        final xScale1 = chart.scales['xScale1']!;
        final xScale2 = chart.scales['xScale2']!;
        final xScale3 = chart.scales['xScale3']!;
        final xScale4 = chart.scales['xScale4']!;

        final yScale0 = chart.scales['yScale0']!;
        final yScale1 = chart.scales['yScale1']!;
        final yScale2 = chart.scales['yScale2']!;
        final yScale3 = chart.scales['yScale3']!;
        final yScale4 = chart.scales['yScale4']!;

        expect(xScale0.weight, 1);
        expect(xScale1.weight, 2);
        expect(xScale2.weight, 0);

        expect(xScale3.weight, 1);
        expect(xScale4.weight, 2);

        expect(yScale0.weight, 1);
        expect(yScale1.weight, 2);
        expect(yScale2.weight, 0);

        expect(yScale3.weight, 1);
        expect(yScale4.weight, 2);

        var isOrderCorrect = false;

        // bottom axes
        isOrderCorrect = xScale2.top < xScale0.top && xScale0.top < xScale1.top;
        expect(isOrderCorrect, true);

        // top axes
        isOrderCorrect = xScale4.top < xScale3.top;
        expect(isOrderCorrect, true);

        // left axes
        isOrderCorrect = yScale1.left < yScale0.left && yScale0.left < yScale2.left;
        expect(isOrderCorrect, true);

        // right axes
        isOrderCorrect = yScale3.left < yScale4.left;
        expect(isOrderCorrect, true);
      });
    });
  });
}
