// Port of Chart.js 2.6.0 `test/specs/scale.radialLinear.tests.js`.
// Tests for the radial linear scale used by the polar area and radar charts
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/scale_service.dart' as scaleService;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';
import 'scale_spec_helpers.dart';

/// PORT NOTE: `chart.scale` is typed `Scale?` in Dart.
RadialLinearScale _scale(Chart chart) => chart.scale! as RadialLinearScale;

Map<String, dynamic> _radar(List<dynamic> datasets, List<dynamic> labels, Map<String, dynamic> options) =>
    <String, dynamic>{
      'type': 'radar',
      'data': <String, dynamic>{'datasets': datasets, 'labels': labels},
      'options': options,
    };

List<dynamic> _labels(int count) => <dynamic>[for (var i = 1; i <= count; i++) 'label$i'];

Map<String, dynamic> _indexPointLabelsOptions() => <String, dynamic>{
      'scale': <String, dynamic>{
        'pointLabels': <String, dynamic>{
          'callback': (Object? value, int index) {
            return index.toString();
          },
        },
      },
    };

void main() {
  setUpChartTests();

  group('Test the radial linear scale', () {
    setUp(ensureChartInitialized);

    test('Should register the constructor with the scale service', () {
      final constructor = scaleService.getScaleConstructor('radialLinear');
      expect(constructor, isNotNull);
      expect(constructor, isA<Function>());
    });

    test('Should have the correct default config', () {
      final defaultConfig = scaleService.getScaleDefaults('radialLinear');
      expect(defaultConfig, equals(<String, dynamic>{
        'angleLines': <String, dynamic>{
          'display': true,
          'color': 'rgba(0, 0, 0, 0.1)',
          'lineWidth': 1,
        },
        'animate': true,
        'display': true,
        'gridLines': <String, dynamic>{
          'circular': false,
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
        'pointLabels': <String, dynamic>{
          'display': true,
          'fontSize': 10,
          'callback': (defaultConfig['pointLabels'] as Map)['callback'], // make this nicer, then check explicitly below
        },
        'position': 'chartArea',
        'scaleLabel': <String, dynamic>{
          'labelString': '',
          'display': false,
        },
        'ticks': <String, dynamic>{
          'backdropColor': 'rgba(255,255,255,0.75)',
          'backdropPaddingY': 2,
          'backdropPaddingX': 2,
          'beginAtZero': false,
          'minRotation': 0,
          'maxRotation': 50,
          'mirror': false,
          'padding': 0,
          'reverse': false,
          'showLabelBackdrop': true,
          'display': true,
          'callback': (defaultConfig['ticks'] as Map)['callback'], // make this nicer, then check explicitly below
          'autoSkip': true,
          'autoSkipPadding': 0,
          'labelOffset': 0,
        },
      }));

      // Is this actually a function
      expect((defaultConfig['ticks'] as Map)['callback'], isA<Function>());
      expect((defaultConfig['pointLabels'] as Map)['callback'], isA<Function>());
    });

    test('Should correctly determine the max & min data values', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, -5, 78, -100]},
        <String, dynamic>{'data': <dynamic>[150]},
      ], _labels(6), <String, dynamic>{'scales': <String, dynamic>{}}));

      expect(_scale(chart).min, -100);
      expect(_scale(chart).max, 150);
    });

    test('Should correctly determine the max & min of string data values', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>['10', '5', '0', '-5', '78', '-100']},
        <String, dynamic>{'data': <dynamic>['150']},
      ], _labels(6), <String, dynamic>{'scales': <String, dynamic>{}}));

      expect(_scale(chart).min, -100);
      expect(_scale(chart).max, 150);
    });

    test('Should correctly determine the max & min data values when there are hidden datasets', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>['10', '5', '0', '-5', '78', '-100']},
        <String, dynamic>{'data': <dynamic>['150']},
        <String, dynamic>{'data': <dynamic>[1000], 'hidden': true},
      ], _labels(6), <String, dynamic>{'scales': <String, dynamic>{}}));

      expect(_scale(chart).min, -100);
      expect(_scale(chart).max, 150);
    });

    test('Should correctly determine the max & min data values when there is NaN data', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{
          'data': <dynamic>[50, 60, double.nan, 70, null, null, double.infinity, double.negativeInfinity],
        },
      ], _labels(8), <String, dynamic>{'scales': <String, dynamic>{}}));

      expect(_scale(chart).min, 50);
      expect(_scale(chart).max, 70);
    });

    test('Should ensure that the scale has a max and min that are not equal', () {
      const scaleID = 'myScale';

      final mockData = <String, dynamic>{
        'datasets': <dynamic>[],
        'labels': <dynamic>[],
      };

      final mockContext = createMockContext();
      final constructor = scaleService.getScaleConstructor('radialLinear')!;
      final scale = constructor(<String, dynamic>{
        'ctx': mockContext.ctx,
        'options': scaleService.getScaleDefaults('radialLinear'), // use default config for scale
        'chart': fakeChart(mockData),
        'id': scaleID,
      });

      scale.update(200, 300);
      expect(scale.min, -1);
      expect(scale.max, 1);
    });

    test('Should use the suggestedMin and suggestedMax options', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[1, 1, 1, 2, 1, 0]},
      ], _labels(6), <String, dynamic>{
        'scale': <String, dynamic>{
          'ticks': <String, dynamic>{'suggestedMin': -10, 'suggestedMax': 10},
        },
      }));

      expect(_scale(chart).min, -10);
      expect(_scale(chart).max, 10);
    });

    test('Should use the min and max options', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[1, 1, 1, 2, 1, 0]},
      ], _labels(6), <String, dynamic>{
        'scale': <String, dynamic>{
          'ticks': <String, dynamic>{'min': -1010, 'max': 1010},
        },
      }));

      expect(_scale(chart).min, -1010);
      expect(_scale(chart).max, 1010);
      expect(_scale(chart).ticks, equals(['-1010', '-1000', '-500', '0', '500', '1000', '1010']));
    });

    test('should forcibly include 0 in the range if the beginAtZero option is used', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[20, 30, 40, 50]},
      ], _labels(4), <String, dynamic>{
        'scale': <String, dynamic>{
          'ticks': <String, dynamic>{'beginAtZero': false},
        },
      }));

      expect(_scale(chart).ticks, equals(['20', '25', '30', '35', '40', '45', '50']));

      (_scale(chart).options['ticks'] as Map)['beginAtZero'] = true;
      chart.update();

      expect(_scale(chart).ticks, equals(['0', '5', '10', '15', '20', '25', '30', '35', '40', '45', '50']));

      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[-20, -30, -40, -50];
      chart.update();

      expect(_scale(chart).ticks,
          equals(['-50', '-45', '-40', '-35', '-30', '-25', '-20', '-15', '-10', '-5', '0']));

      (_scale(chart).options['ticks'] as Map)['beginAtZero'] = false;
      chart.update();

      expect(_scale(chart).ticks, equals(['-50', '-45', '-40', '-35', '-30', '-25', '-20']));
    });

    test('Should generate tick marks in the correct order in reversed mode', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), <String, dynamic>{
        'scale': <String, dynamic>{
          'ticks': <String, dynamic>{'reverse': true},
        },
      }));

      expect(_scale(chart).ticks, equals(['80', '70', '60', '50', '40', '30', '20', '10', '0']));
      expect(_scale(chart).start, 80);
      expect(_scale(chart).end, 0);
    });

    test('Should build labels using the user supplied callback', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), <String, dynamic>{
        'scale': <String, dynamic>{
          'ticks': <String, dynamic>{
            'callback': (Object? value, int index) {
              return index.toString();
            },
          },
        },
      }));

      expect(_scale(chart).ticks, equals(['0', '1', '2', '3', '4', '5', '6', '7', '8']));
      expect(_scale(chart).pointLabels, equals(['label1', 'label2', 'label3', 'label4', 'label5']));
    });

    test('Should build point labels using the user supplied callback', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), _indexPointLabelsOptions()));

      expect(_scale(chart).pointLabels, equals(['0', '1', '2', '3', '4']));
    });

    test('should correctly set the center point', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), _indexPointLabelsOptions()));

      expect(_scale(chart).drawingArea, 233);
      expect(_scale(chart).xCenter, 256);
      expect(_scale(chart).yCenter, 280);
    });

    test('should correctly get the label for a given data index', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), _indexPointLabelsOptions()));
      expect(_scale(chart).getLabelForIndex(1, 0), 5);
    });

    test('should get the correct distance from the center point', () {
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), _indexPointLabelsOptions()));

      expect(_scale(chart).getDistanceFromCenterForValue(_scale(chart).min), 0);
      expect(_scale(chart).getDistanceFromCenterForValue(_scale(chart).max), 233);
      expect(_scale(chart).getPointPositionForValue(1, 5), equals(<String, dynamic>{
        'x': 270,
        'y': 275,
      }));

      _scale(chart).options['reverse'] = true;
      chart.update();

      expect(_scale(chart).getDistanceFromCenterForValue(_scale(chart).min), 233);
      expect(_scale(chart).getDistanceFromCenterForValue(_scale(chart).max), 0);
    });

    test('should correctly get angles for all points', () {
      final options = _indexPointLabelsOptions();
      options['startAngle'] = 15;
      final chart = acquireChart(_radar(<dynamic>[
        <String, dynamic>{'data': <dynamic>[10, 5, 0, 25, 78]},
      ], _labels(5), options));

      int radToNearestDegree(num rad) {
        return ((360 * rad) / (2 * math.pi)).round();
      }

      const slice = 72; // (360 / 5)

      for (var i = 0; i < 5; i++) {
        expect(radToNearestDegree(_scale(chart).getIndexAngle(i)), 15 + (slice * i));
      }

      chart.options['startAngle'] = 0;
      chart.update();

      for (var x = 0; x < 5; x++) {
        expect(radToNearestDegree(_scale(chart).getIndexAngle(x)), (slice * x));
      }
    });
  });
}
