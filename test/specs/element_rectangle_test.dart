// Port of Chart.js 2.6.0 `test/specs/element.rectangle.tests.js`.
@TestOn('browser')
library;


import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

// Test the rectangle element

  group('Rectangle element tests', () {
    test('Should be constructed', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      expect(rectangle, isNot(null));
      expect(rectangle.$datasetIndex, 2);
      expect(rectangle.$index, 1);
    });

    test('Should correctly identify as in range', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Safely handles if these are called before the viewmodel is instantiated
      expect(rectangle.inRange(5, double.nan), false); // PORT NOTE: JS inRange(5) (mouseY undefined)
      expect(rectangle.inLabelRange(5), false);

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': 15};

      expect(rectangle.inRange(10, 15), true);
      expect(rectangle.inRange(10, 10), true);
      expect(rectangle.inRange(10, 16), false);
      expect(rectangle.inRange(5, 5), false);

      expect(rectangle.inLabelRange(5), false);
      expect(rectangle.inLabelRange(7), false);
      expect(rectangle.inLabelRange(10), true);
      expect(rectangle.inLabelRange(12), true);
      expect(rectangle.inLabelRange(15), false);
      expect(rectangle.inLabelRange(20), false);

      // Test when the y is below the base (negative bar)
      var negativeRectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      negativeRectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': -15};

      expect(negativeRectangle.inRange(10, -16), false);
      expect(negativeRectangle.inRange(10, 1), false);
      expect(negativeRectangle.inRange(10, -5), true);
    });

    test('should get the correct height', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': 15};

      expect(rectangle.height(), -15);

      // Test when the y is below the base (negative bar)
      var negativeRectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      negativeRectangle.$view = <String, dynamic>{'base': -10, 'width': 4, 'x': 10, 'y': -15};
      expect(negativeRectangle.height(), 5);
    });

    test('should get the correct tooltip position', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': 15};

      expect(
          rectangle.tooltipPosition(),
          equals(<String, dynamic>{
            'x': 10,
            'y': 15,
          }));

      // Test when the y is below the base (negative bar)
      var negativeRectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      negativeRectangle.$view = <String, dynamic>{'base': -10, 'width': 4, 'x': 10, 'y': -15};

      expect(
          negativeRectangle.tooltipPosition(),
          equals(<String, dynamic>{
            'x': 10,
            'y': -15,
          }));
    });

    test('should get the correct area', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': 15};

      expect(rectangle.getArea(), equals(60));
    });

    test('should get the center', () {
      var rectangle = Rectangle(<String, dynamic>{'_datasetIndex': 2, '_index': 1});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{'base': 0, 'width': 4, 'x': 10, 'y': 15};

      expect(rectangle.getCenterPoint(), equals(<String, dynamic>{'x': 10, 'y': 7.5}));
    });

    test('should draw correctly', () {
      var mockContext = createMockContext();
      var rectangle = Rectangle(
          <String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{
        'backgroundColor': 'rgb(255, 0, 0)',
        'base': 0,
        'borderColor': 'rgb(0, 0, 255)',
        'borderWidth': 1,
        'ctx': mockContext,
        'width': 4,
        'x': 10,
        'y': 15,
      };

      rectangle.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'beginPath',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgb(255, 0, 0)']
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgb(0, 0, 255)'],
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[1]
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[8.5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[8.5, 14.5] // This is a minus bar. Not 15.5
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[11.5, 14.5]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[11.5, 0]
            },
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]}
          ]));
    });

    test('should draw correctly with no stroke', () {
      var mockContext = createMockContext();
      var rectangle = Rectangle(
          <String, dynamic>{'_datasetIndex': 2, '_index': 1, '_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{
        'backgroundColor': 'rgb(255, 0, 0)',
        'base': 0,
        'borderColor': 'rgb(0, 0, 255)',
        'ctx': mockContext,
        'width': 4,
        'x': 10,
        'y': 15,
      };

      rectangle.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'beginPath',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setFillStyle',
              'args': <dynamic>['rgb(255, 0, 0)']
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgb(0, 0, 255)'],
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[null]
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[8, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[8, 15]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 15]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[12, 0]
            },
            <String, dynamic>{
              'name': 'fill',
              'args': <dynamic>[],
            }
          ]));
    });

    void testBorderSkipped(String borderSkipped, List<dynamic> expectedDrawCalls) {
      var mockContext = createMockContext();
      var rectangle = Rectangle(<String, dynamic>{'_chart': mockChart(mockContext)});

      // Attach a view object as if we were the controller
      rectangle.$view = <String, dynamic>{
        'borderSkipped': borderSkipped, // set tested 'borderSkipped' parameter
        'ctx': mockContext,
        'base': 0,
        'width': 4,
        'x': 10,
        'y': 15,
      };

      rectangle.draw();

      var drawCalls = (rectangle.$view!['ctx'] as MockContext).getCalls().sublist(4, 8);
      expect(drawCalls, equals(expectedDrawCalls));
    }

    test('should draw correctly respecting "borderSkipped" == "bottom"', () {
      testBorderSkipped('bottom', <dynamic>[
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[8, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 0]
        },
      ]);
    });

    test('should draw correctly respecting "borderSkipped" == "left"', () {
      testBorderSkipped('left', <dynamic>[
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[8, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 0]
        },
      ]);
    });

    test('should draw correctly respecting "borderSkipped" == "top"', () {
      testBorderSkipped('top', <dynamic>[
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[12, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 15]
        },
      ]);
    });

    test('should draw correctly respecting "borderSkipped" == "right"', () {
      testBorderSkipped('right', <dynamic>[
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[12, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[8, 15]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[12, 15]
        },
      ]);
    });
  });
}
