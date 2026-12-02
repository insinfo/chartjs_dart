// Port of Chart.js 2.6.0 `test/specs/element.arc.tests.js`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

// Test the rectangle element

  group('Arc element tests', () {
    test('Should be constructed', () {
      var arc = Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      expect(arc, isNot(null));
      expect(arc.$datasetIndex, 2);
      expect(arc.$index, 1);
    });

    test('should determine if in range', () {
      var arc = Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Make sure we can run these before the view is added
      expect(arc.inRange(2, 2), false);
      expect(arc.inLabelRange(2), false);

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 0,
        'y': 0,
        'innerRadius': 5,
        'outerRadius': 10,
      };

      expect(arc.inRange(2, 2), false);
      expect(arc.inRange(7, 0), true);
      expect(arc.inRange(0, 11), false);
      expect(arc.inRange(math.sqrt(32), math.sqrt(32)), true);
      expect(arc.inRange(-1.0 * math.sqrt(7), math.sqrt(7)), false);
    });

    test('should get the tooltip position', () {
      var arc = Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 0,
        'y': 0,
        'innerRadius': 0,
        'outerRadius': math.sqrt(2),
      };

      var pos = arc.tooltipPosition();
      expect(pos['x'], closeTo(0.5, 0.005));
      expect(pos['y'], closeTo(0.5, 0.005));
    });

    test('should get the area', () {
      var arc = Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 0,
        'y': 0,
        'innerRadius': 0,
        'outerRadius': math.sqrt(2),
      };

      expect(arc.getArea(), closeTo(0.5 * math.pi, 0.5 * math.pow(10, -6)));
    });

    test('should get the center', () {
      var arc = Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 0,
        'y': 0,
        'innerRadius': 0,
        'outerRadius': math.sqrt(2),
      };

      var center = arc.getCenterPoint();
      expect(center['x'], closeTo(0.5, 0.5 * math.pow(10, -6)));
      expect(center['y'], closeTo(0.5, 0.5 * math.pow(10, -6)));
    });

    test('should draw correctly with no border', () {
      var mockContext = createMockContext();
      var arc =
          Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 10,
        'y': 5,
        'innerRadius': 1,
        'outerRadius': 3,
        'backgroundColor': 'rgb(0, 0, 255)',
        'borderColor': 'rgb(255, 0, 0)',
      };

      arc.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 5, 3, 0, math.pi / 2]
            },
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 5, 1, math.pi / 2, 0, true]
            },
            <String, dynamic>{'name': 'closePath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgb(255, 0, 0)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[null]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgb(0, 0, 255)']
            },
            <String, dynamic>{'name': 'fill', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['bevel']
            }
          ]));
    });

    test('should draw correctly with a border', () {
      var mockContext = createMockContext();
      var arc =
          Arc(<String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Mock out the view as if the controller put it there
      arc.$view = <String, dynamic>{
        'startAngle': 0,
        'endAngle': math.pi / 2,
        'x': 10,
        'y': 5,
        'innerRadius': 1,
        'outerRadius': 3,
        'backgroundColor': 'rgb(0, 0, 255)',
        'borderColor': 'rgb(255, 0, 0)',
        'borderWidth': 5
      };

      arc.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 5, 3, 0, math.pi / 2]
            },
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 5, 1, math.pi / 2, 0, true]
            },
            <String, dynamic>{'name': 'closePath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgb(255, 0, 0)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[5]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgb(0, 0, 255)']
            },
            <String, dynamic>{'name': 'fill', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['bevel']
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));
    });
  });
}
