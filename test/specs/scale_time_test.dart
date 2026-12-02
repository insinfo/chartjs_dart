// Port of Chart.js 2.6.0 `test/specs/scale.time.tests.js`.
// Time scale tests
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:chartjs_dart/scale_service.dart' as scaleService;
// ignore: implementation_imports
import 'package:chartjs_dart/src/moment/moment.dart' show momentUnix;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';
import 'scale_spec_helpers.dart';

Scale createScale(Map<String, dynamic> data, Map<String, dynamic> options) {
  const scaleID = 'myScale';
  final mockContext = createMockContext();
  final constructor = scaleService.getScaleConstructor('time')!;
  final scale = constructor(<String, dynamic>{
    'ctx': mockContext.ctx,
    'options': options,
    'chart': fakeChart(data),
    'id': scaleID,
  });

  scale.update(400, 50);
  return scale;
}

/// Need a time matcher for getValueFromPixel (JS custom matcher `toBeCloseToTime`).
Matcher closeToTime({required Moment value, required String unit, num? threshold}) {
  return predicate((Object? actual) {
    final diff = (actual as Moment).diff(value, unit, true);
    return diff.abs() < (threshold ?? 0.01);
  }, 'close to time ${value.format()} (unit: $unit, threshold: ${threshold ?? 0.01})');
}

Map<String, dynamic> _timeDefaults() => helpers.clone(scaleService.getScaleDefaults('time'));

void main() {
  setUpChartTests();

  group('Time scale tests', () {
    setUp(ensureChartInitialized);

    test('Should load moment.js as a dependency', () {
      expect(moment, isNotNull);
    }, skip: 'PORT: checks the global `window.moment`; moment is a Dart library dependency');

    test('Should register the constructor with the scale service', () {
      final constructor = scaleService.getScaleConstructor('time');
      expect(constructor, isNotNull);
      expect(constructor, isA<Function>());
    });

    test('Should have the correct default config', () {
      final defaultConfig = scaleService.getScaleDefaults('time');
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
          'callback': (defaultConfig['ticks'] as Map)['callback'], // make this nicer, then check explicitly below,
          'autoSkip': false,
          'autoSkipPadding': 0,
          'labelOffset': 0,
        },
        'time': <String, dynamic>{
          'parser': false,
          'format': false,
          'unit': false,
          'round': false,
          'isoWeekday': false,
          'displayFormat': false,
          'minUnit': 'millisecond',
          'displayFormats': <String, dynamic>{
            'millisecond': 'h:mm:ss.SSS a', // 11:20:01.123 AM
            'second': 'h:mm:ss a', // 11:20:01 AM
            'minute': 'h:mm:ss a', // 11:20:01 AM
            'hour': 'MMM D, hA', // Sept 4, 5PM
            'day': 'll', // Sep 4 2015
            'week': 'll', // Week 46, or maybe "[W]WW - YYYY" ?
            'month': 'MMM YYYY', // Sept 2015
            'quarter': '[Q]Q - YYYY', // Q3
            'year': 'YYYY', // 2015
          },
        },
      }));

      // Is this actually a function
      expect((defaultConfig['ticks'] as Map)['callback'], isA<Function>());
    });

    group('when given inputs of different types', () {
      // Helper to build date objects
      DateTime newDateFromRef(int days) {
        return moment('01/01/2015 12:00', 'DD/MM/YYYY HH:mm').add(days, 'd').toDate();
      }

      test('should accept labels as strings', () {
        final mockData = <String, dynamic>{
          'labels': <dynamic>[
            '2015-01-01T12:00:00', '2015-01-02T21:00:00', '2015-01-03T22:00:00', '2015-01-05T23:00:00', //
            '2015-01-07T03:00', '2015-01-08T10:00', '2015-01-10T12:00',
          ], // days
        };

        final scale = createScale(mockData, scaleService.getScaleDefaults('time'));
        scale.update(1000, 200);
        expect(scale.ticks, equals([
          'Jan 1, 2015', 'Jan 2, 2015', 'Jan 3, 2015', 'Jan 4, 2015', 'Jan 5, 2015', 'Jan 6, 2015', //
          'Jan 7, 2015', 'Jan 8, 2015', 'Jan 9, 2015', 'Jan 10, 2015', 'Jan 11, 2015',
        ]));
      });

      test('should accept labels as date objects', () {
        final mockData = <String, dynamic>{
          'labels': <dynamic>[
            newDateFromRef(0), newDateFromRef(1), newDateFromRef(2), newDateFromRef(4), //
            newDateFromRef(6), newDateFromRef(7), newDateFromRef(9),
          ], // days
        };
        final scale = createScale(mockData, scaleService.getScaleDefaults('time'));
        scale.update(1000, 200);
        expect(scale.ticks, equals([
          'Jan 1, 2015', 'Jan 2, 2015', 'Jan 3, 2015', 'Jan 4, 2015', 'Jan 5, 2015', 'Jan 6, 2015', //
          'Jan 7, 2015', 'Jan 8, 2015', 'Jan 9, 2015', 'Jan 10, 2015', 'Jan 11, 2015',
        ]));
      });

      test('should accept data as xy points', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'xAxisID': 'xScale0',
                'data': <dynamic>[
                  <String, dynamic>{'x': newDateFromRef(0), 'y': 1},
                  <String, dynamic>{'x': newDateFromRef(1), 'y': 10},
                  <String, dynamic>{'x': newDateFromRef(2), 'y': 0},
                  <String, dynamic>{'x': newDateFromRef(4), 'y': 5},
                  <String, dynamic>{'x': newDateFromRef(6), 'y': 77},
                  <String, dynamic>{'x': newDateFromRef(7), 'y': 9},
                  <String, dynamic>{'x': newDateFromRef(9), 'y': 5},
                ],
              },
            ],
          },
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'id': 'xScale0', 'type': 'time', 'position': 'bottom'},
              ],
            },
          },
        });

        final xScale = chart.scales['xScale0']!;
        xScale.update(800, 200);
        expect(xScale.ticks, equals([
          'Jan 1, 2015', 'Jan 2, 2015', 'Jan 3, 2015', 'Jan 4, 2015', 'Jan 5, 2015', 'Jan 6, 2015', //
          'Jan 7, 2015', 'Jan 8, 2015', 'Jan 9, 2015', 'Jan 10, 2015', 'Jan 11, 2015',
        ]));
      });
    });

    test('should allow custom time parsers', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'xAxisID': 'xScale0',
              'data': <dynamic>[
                <String, dynamic>{'x': 375068900, 'y': 1},
              ],
            },
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'id': 'xScale0',
                'type': 'time',
                'position': 'bottom',
                'time': <String, dynamic>{
                  'unit': 'day',
                  'round': true,
                  'parser': (Object? label) {
                    return momentUnix(label);
                  },
                },
              },
            ],
          },
        },
      });

      // Counts down because the lines are drawn top to bottom
      final xScale = chart.scales['xScale0']!;

      // Counts down because the lines are drawn top to bottom
      expect(xScale.ticks[0], equalOneOf(['Nov 19, 1981', 'Nov 20, 1981', 'Nov 21, 1981'])); // handle time zone changes
      expect(xScale.ticks[1], equalOneOf(['Nov 19, 1981', 'Nov 20, 1981', 'Nov 21, 1981'])); // handle time zone changes
    });

    test('should build ticks using the config unit', () {
      final mockData = <String, dynamic>{
        'labels': <dynamic>['2015-01-01T20:00:00', '2015-01-02T21:00:00'], // days
      };

      final config = _timeDefaults();
      (config['time'] as Map)['unit'] = 'hour';

      final scale = createScale(mockData, config);
      scale.update(2500, 200);
      expect(scale.ticks, equals([
        'Jan 1, 8PM', 'Jan 1, 9PM', 'Jan 1, 10PM', 'Jan 1, 11PM', 'Jan 2, 12AM', 'Jan 2, 1AM', 'Jan 2, 2AM', //
        'Jan 2, 3AM', 'Jan 2, 4AM', 'Jan 2, 5AM', 'Jan 2, 6AM', 'Jan 2, 7AM', 'Jan 2, 8AM', 'Jan 2, 9AM',
        'Jan 2, 10AM', 'Jan 2, 11AM', 'Jan 2, 12PM', 'Jan 2, 1PM', 'Jan 2, 2PM', 'Jan 2, 3PM', 'Jan 2, 4PM',
        'Jan 2, 5PM', 'Jan 2, 6PM', 'Jan 2, 7PM', 'Jan 2, 8PM', 'Jan 2, 9PM',
      ]));
    });

    test('build ticks honoring the minUnit', () {
      final mockData = <String, dynamic>{
        'labels': <dynamic>['2015-01-01T20:00:00', '2015-01-02T21:00:00'], // days
      };

      final config = _timeDefaults();
      (config['time'] as Map)['minUnit'] = 'day';

      final scale = createScale(mockData, config);
      expect(scale.ticks, equals(['Jan 1, 2015', 'Jan 2, 2015', 'Jan 3, 2015']));
    });

    test('should build ticks using the config diff', () {
      final mockData = <String, dynamic>{
        'labels': <dynamic>['2015-01-01T20:00:00', '2015-02-02T21:00:00', '2015-02-21T01:00:00'], // days
      };

      final config = _timeDefaults();
      (config['time'] as Map)['unit'] = 'week';
      (config['time'] as Map)['round'] = 'week';

      final scale = createScale(mockData, config);
      scale.update(800, 200);

      // last date is feb 15 because we round to start of week
      expect(scale.ticks, equals([
        'Dec 28, 2014', 'Jan 4, 2015', 'Jan 11, 2015', 'Jan 18, 2015', 'Jan 25, 2015', 'Feb 1, 2015', //
        'Feb 8, 2015', 'Feb 15, 2015',
      ]));
    });

    group('when specifying limits', () {
      final mockData = <String, dynamic>{
        'labels': <dynamic>['2015-01-01T20:00:00', '2015-01-02T20:00:00', '2015-01-03T20:00:00'],
      };

      late Map<String, dynamic> config;
      setUp(() {
        config = _timeDefaults();
      });

      test('should use the min option', () {
        (config['time'] as Map)['unit'] = 'day';
        (config['time'] as Map)['min'] = '2014-12-29T04:00:00';

        final scale = createScale(mockData, config);
        expect(scale.ticks[0], 'Dec 29, 2014');
      });

      test('should use the max option', () {
        (config['time'] as Map)['unit'] = 'day';
        (config['time'] as Map)['max'] = '2015-01-05T06:00:00';

        final scale = createScale(mockData, config);
        expect(scale.ticks[scale.ticks.length - 1], 'Jan 5, 2015');
      });
    });

    test('Should use the isoWeekday option', () {
      final mockData = <String, dynamic>{
        'labels': <dynamic>[
          '2015-01-01T20:00:00', // Thursday
          '2015-01-02T20:00:00', // Friday
          '2015-01-03T20:00:00', // Saturday
        ],
      };

      final config = _timeDefaults();
      (config['time'] as Map)['unit'] = 'week';
      // Wednesday
      (config['time'] as Map)['isoWeekday'] = 3;
      final scale = createScale(mockData, config);
      expect(scale.ticks, equals(['Dec 31, 2014', 'Jan 7, 2015']));
    });

    // PORT NOTE: the JS `describe` bodies below acquire their chart while the
    // suite is being defined; `setUpAll` is the closest equivalent (the chart
    // is released after the first test, as in JS, but the scale stays usable).
    group('when rendering several days', () {
      late Chart chart;
      late Scale xScale;
      setUpAll(() {
        ensureChartInitialized();
        chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'xAxisID': 'xScale0', 'data': <dynamic>[]},
            ],
            'labels': <dynamic>[
              '2015-01-01T20:00:00', '2015-01-02T21:00:00', '2015-01-03T22:00:00', '2015-01-05T23:00:00', //
              '2015-01-07T03:00', '2015-01-08T10:00', '2015-01-10T12:00',
            ], // days
          },
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'id': 'xScale0', 'type': 'time', 'position': 'bottom'},
              ],
            },
          },
        });

        xScale = chart.scales['xScale0']!;
      });

      test('should be bounded by the nearest day beginnings', () {
        final labels = chart.data['labels'] as List;
        expect(xScale.getValueForPixel(xScale.left), closeToTime(
          value: moment(labels[0]).startOf('day'),
          unit: 'hour',
        ));
        expect(xScale.getValueForPixel(xScale.right), closeToTime(
          value: moment(labels[labels.length - 1]).endOf('day'),
          unit: 'hour',
        ));
      });

      test('should convert between screen coordinates and times', () {
        final labels = chart.data['labels'] as List;
        final timeRange = moment('2015-01-11').valueOf() - moment('2015-01-01').valueOf();
        const msInHour = 3600000;
        final firstLabelAlong = 20 * msInHour / timeRange;
        final firstLabelPixel = xScale.left + (xScale.width * firstLabelAlong);
        final lastLabelAlong = (timeRange - (12 * msInHour)) / timeRange;
        final lastLabelPixel = xScale.left + (xScale.width * lastLabelAlong);

        expect(xScale.getPixelForValue('', 0, 0), closeToPixel(firstLabelPixel));
        expect(xScale.getPixelForValue(labels[0]), closeToPixel(firstLabelPixel));
        expect(xScale.getValueForPixel(firstLabelPixel), closeToTime(
          value: moment(labels[0]),
          unit: 'hour',
        ));

        expect(xScale.getPixelForValue('', 6, 0), closeToPixel(lastLabelPixel));
        expect(xScale.getValueForPixel(lastLabelPixel), closeToTime(
          value: moment(labels[6]),
          unit: 'hour',
        ));
      });
    });

    group('when rendering several years', () {
      late Chart chart;
      late Scale xScale;
      setUpAll(() {
        ensureChartInitialized();
        chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['2005-07-04', '2017-01-20'],
          },
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'id': 'xScale0', 'type': 'time', 'position': 'bottom'},
              ],
            },
          },
        });

        xScale = chart.scales['xScale0']!;
        xScale.update(800, 200);
      });

      test('should be bounded by nearest year starts', () {
        final labels = chart.data['labels'] as List;
        expect(xScale.getValueForPixel(xScale.left), closeToTime(
          value: moment(labels[0]).startOf('year'),
          unit: 'hour',
        ));
        // PORT NOTE: JS `chart.data.labels[chart.data.labels - 1]` reads
        // `labels[NaN]` === undefined, so `moment(undefined)` is "now".
        expect(xScale.getValueForPixel(xScale.right), closeToTime(
          value: moment(null).endOf('year'),
          unit: 'hour',
        ));
      },
          skip: 'PORT: the 2nd expect compares against moment(labels[labels - 1]) = moment(undefined) = '
              'the current date; it only passed in JS during 2017 (fails in Chart.js 2.6.0 too today)');

      test('should build the correct ticks', () {
        // Where 'correct' is a two year spacing, except the last tick which is the year end of the last point.
        expect(xScale.ticks, equals(['2005', '2007', '2009', '2011', '2013', '2015', '2017', '2018']));
      });

      test('should have ticks with accurate labels', () {
        final ticks = xScale.ticks;
        final pixelsPerYear = xScale.width / 13;

        for (var i = 0; i < ticks.length - 1; i++) {
          final offset = 2 * pixelsPerYear * i;
          expect(xScale.getValueForPixel(xScale.left + offset), closeToTime(
            value: moment('${ticks[i]}-01-01'),
            unit: 'day',
            threshold: 0.5,
          ));
        }
      });
    });

    test('should get the correct label for a data value', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'xAxisID': 'xScale0', 'data': <dynamic>[null, 10, 3]},
          ],
          'labels': <dynamic>[
            '2015-01-01T20:00:00', '2015-01-02T21:00:00', '2015-01-03T22:00:00', '2015-01-05T23:00:00', //
            '2015-01-07T03:00', '2015-01-08T10:00', '2015-01-10T12:00',
          ], // days
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale0', 'type': 'time', 'position': 'bottom'},
            ],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;
      // PORT NOTE: jasmine `toBeTruthy()` on a string label → non-null and non-empty.
      expect(xScale.getLabelForIndex(0, 0), allOf(isNotNull, isNotEmpty));
      expect(xScale.getLabelForIndex(0, 0), '2015-01-01T20:00:00');
      expect(xScale.getLabelForIndex(6, 0), '2015-01-10T12:00');
    });

    test('should get the correct pixel for only one data in the dataset', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'labels': <dynamic>['2016-05-27'],
          'datasets': <dynamic>[
            <String, dynamic>{'xAxisID': 'xScale0', 'data': <dynamic>[5]},
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'id': 'xScale0', 'display': true, 'type': 'time'},
            ],
          },
        },
      });

      final xScale = chart.scales['xScale0']!;

      expect(xScale.getPixelForValue('', 0, 0), closeToPixel(62));

      expect(xScale.getValueForPixel(62), closeToTime(
        value: moment((chart.data['labels'] as List)[0]),
        unit: 'day',
      ));
    });

    test('does not create a negative width chart when hidden', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
          ],
        },
        'options': <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{
                'type': 'time',
                'time': <String, dynamic>{
                  'min': moment().subtract(1, 'months'),
                  'max': moment(),
                },
              },
            ],
          },
          'responsive': true,
        },
      }, <String, dynamic>{
        'wrapper': <String, dynamic>{
          'style': 'display: none',
        },
      });
      expect(chart.scales['y-axis-0']!.width, 0);
      expect(chart.scales['y-axis-0']!.maxWidth, 0);
      expect(chart.width, 0);
    });
  });
}
