// Port of Chart.js 2.6.0 `test/specs/element.point.tests.js`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

// Test the point element

  group('Point element tests', () {
    test('Should be constructed', () {
      var point = Point(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      expect(point, isNot(null));
      expect(point.$datasetIndex, 2);
      expect(point.$index, 1);
    });

    test('Should correctly identify as in range', () {
      var point = Point(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Safely handles if these are called before the viewmodel is instantiated
      expect(point.inRange(5, double.nan), false); // PORT NOTE: JS inRange(5) (mouseY undefined)
      expect(point.inLabelRange(5), false);

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{'radius': 2, 'hitRadius': 3, 'x': 10, 'y': 15};

      expect(point.inRange(10, 15), true);
      expect(point.inRange(10, 10), false);
      expect(point.inRange(10, 5), false);
      expect(point.inRange(5, 5), false);

      expect(point.inLabelRange(5), false);
      expect(point.inLabelRange(7), true);
      expect(point.inLabelRange(10), true);
      expect(point.inLabelRange(12), true);
      expect(point.inLabelRange(15), false);
      expect(point.inLabelRange(20), false);
    });

    test('should get the correct tooltip position', () {
      var point = Point(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{'radius': 2, 'borderWidth': 6, 'x': 10, 'y': 15};

      expect(point.tooltipPosition(), equals(<String, dynamic>{'x': 10, 'y': 15, 'padding': 8}));
    });

    test('should get the correct area', () {
      var point = Point(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{
        'radius': 2,
      };

      expect(point.getArea(), equals(math.pi * 4));
    });

    test('should get the correct center point', () {
      var point = Point(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{'radius': 2, 'x': 10, 'y': 10};

      expect(point.getCenterPoint(), equals(<String, dynamic>{'x': 10, 'y': 10}));
    });

    test('should draw correctly', () {
      var mockContext = createMockContext();
      var point = Point(
          <String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{
        'radius': 2,
        'pointStyle': 'circle',
        'hitRadius': 3,
        'borderColor': 'rgba(1, 2, 3, 1)',
        'borderWidth': 6,
        'backgroundColor': 'rgba(0, 255, 0)',
        'x': 10,
        'y': 15,
        'ctx': mockContext
      };

      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 15, 2, 0, 2 * math.pi]
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'triangle';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[
                10 - 3 * 2 / math.sqrt(3) / 2,
                15 + 3 * 2 / math.sqrt(3) * math.sqrt(3) / 2 / 3
              ]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[
                10 + 3 * 2 / math.sqrt(3) / 2,
                15 + 3 * 2 / math.sqrt(3) * math.sqrt(3) / 2 / 3
              ],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10, 15 - 2 * 3 * 2 / math.sqrt(3) * math.sqrt(3) / 2 / 3],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'rect';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'fillRect',
              'args': <dynamic>[
                10 - 1 / math.sqrt2 * 2,
                15 - 1 / math.sqrt2 * 2,
                2 / math.sqrt2 * 2,
                2 / math.sqrt2 * 2
              ]
            },
            <String, dynamic>{
              'name': 'strokeRect',
              'args': <dynamic>[
                10 - 1 / math.sqrt2 * 2,
                15 - 1 / math.sqrt2 * 2,
                2 / math.sqrt2 * 2,
                2 / math.sqrt2 * 2
              ]
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      // PORT NOTE: JS replaces `Chart.helpers.drawRoundedRectangle` with a
      // jasmine spy; Dart top-level functions cannot be replaced, so the
      // calls recorded by the mock context for
      // drawRoundedRectangle(mockContext, 10 - offset, 15 - offset,
      // SQRT2 * 2, SQRT2 * 2, 2 / 2) are checked instead.
      var offset = point.$view!['radius'] / math.sqrt2;
      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'rectRounded';
      point.draw();

      final x = 10 - offset;
      final y = 15 - offset;
      const width = math.sqrt2 * 2;
      const height = math.sqrt2 * 2;
      const radius = 2 / 2;
      expect(
          mockContext.getCalls().sublist(3, 14),
          equals(<dynamic>[
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{'name': 'moveTo', 'args': <dynamic>[x + radius, y]},
            <String, dynamic>{'name': 'lineTo', 'args': <dynamic>[x + width - radius, y]},
            <String, dynamic>{
              'name': 'quadraticCurveTo',
              'args': <dynamic>[x + width, y, x + width, y + radius]
            },
            <String, dynamic>{'name': 'lineTo', 'args': <dynamic>[x + width, y + height - radius]},
            <String, dynamic>{
              'name': 'quadraticCurveTo',
              'args': <dynamic>[x + width, y + height, x + width - radius, y + height]
            },
            <String, dynamic>{'name': 'lineTo', 'args': <dynamic>[x + radius, y + height]},
            <String, dynamic>{
              'name': 'quadraticCurveTo',
              'args': <dynamic>[x, y + height, x, y + height - radius]
            },
            <String, dynamic>{'name': 'lineTo', 'args': <dynamic>[x, y + radius]},
            <String, dynamic>{
              'name': 'quadraticCurveTo',
              'args': <dynamic>[x, y, x + radius, y]
            },
            <String, dynamic>{'name': 'closePath', 'args': <dynamic>[]},
          ]));
      expect(
          mockContext.getCalls(),
          contains(equals(<String, dynamic>{
            'name': 'fill',
            'args': <dynamic>[],
          })));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'rectRot';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10 - 1 / math.sqrt2 * 2, 15]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10, 15 + 1 / math.sqrt2 * 2]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10 + 1 / math.sqrt2 * 2, 15],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10, 15 - 1 / math.sqrt2 * 2],
            },
            <String, dynamic>{'name': 'closePath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'cross';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10, 17]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10, 13],
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[8, 15],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 15],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'crossRot';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10 - math.cos(math.pi / 4) * 2, 15 - math.sin(math.pi / 4) * 2]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10 + math.cos(math.pi / 4) * 2, 15 + math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10 - math.cos(math.pi / 4) * 2, 15 + math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10 + math.cos(math.pi / 4) * 2, 15 - math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'star';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10, 17]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10, 13],
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[8, 15],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 15],
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10 - math.cos(math.pi / 4) * 2, 15 - math.sin(math.pi / 4) * 2]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10 + math.cos(math.pi / 4) * 2, 15 + math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10 - math.cos(math.pi / 4) * 2, 15 + math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[10 + math.cos(math.pi / 4) * 2, 15 - math.sin(math.pi / 4) * 2],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'line';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[8, 15]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 15],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));

      mockContext.resetCalls();
      point.$view!['pointStyle'] = 'dash';
      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(1, 2, 3, 1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[6]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0, 255, 0)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[10, 15]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 15],
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));
    });

    test('should draw correctly with default settings if necessary', () {
      var mockContext = createMockContext();
      var point = Point(
          <String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{
        'radius': 2,
        'hitRadius': 3,
        'x': 10,
        'y': 15,
        'ctx': mockContext
      };

      point.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[1]
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'arc',
              'args': <dynamic>[10, 15, 2, 0, 2 * math.pi]
            },
            <String, dynamic>{
              'name': 'closePath',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));
    });

    test('should not draw if skipped', () {
      var mockContext = createMockContext();
      var point = Point(
          <String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      point.$view = <String, dynamic>{
        'radius': 2,
        'hitRadius': 3,
        'x': 10,
        'y': 15,
        'ctx': mockContext,
        'skip': true
      };

      point.draw();

      expect(mockContext.getCalls(), equals(<dynamic>[]));
    });
  });
}
