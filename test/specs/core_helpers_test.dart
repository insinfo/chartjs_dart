// Port of Chart.js 2.6.0 `test/specs/core.helpers.tests.js`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

Map _map(Object? value) => value! as Map;

void main() {
  setUpChartTests();

  group('Core helper tests', () {
    setUpAll(ensureChartInitialized);

    test('should iterate over an array and pass the extra data to that function', () {
      final testData = <dynamic>[0, 9, 'abc'];
      final scope = <String, dynamic>{}; // fake out the scope and ensure that 'this' is the correct thing

      // PORT NOTE: the JS `this` of the callback is passed as an extra
      // trailing argument (see `jsCall`).
      helpers.each(testData, (Object? item, Object? index, Object? self) {
        expect(item, isNot(null));
        expect(index, isNot(null));

        expect(testData[index! as int], same(item));
        expect(self, same(scope));
      }, scope);

      // Reverse iteration
      final iterated = <dynamic>[];
      helpers.each(testData, (Object? item, Object? index, Object? self) {
        expect(item, isNot(null));
        expect(index, isNot(null));

        expect(testData[index! as int], same(item));
        expect(self, same(scope));

        iterated.add(item);
      }, scope, true);

      expect(iterated.reversed.toList(), testData);
    });

    test('should iterate over properties in an object', () {
      final testData = <String, dynamic>{
        'myProp1': 'abc',
        'myProp2': 276,
        'myProp3': <dynamic>['a', 'b'],
      };

      helpers.each(testData, (Object? value, Object? key) {
        if (key == 'myProp1') {
          expect(value, 'abc');
        } else if (key == 'myProp2') {
          expect(value, 276);
        } else if (key == 'myProp3') {
          expect(value, <dynamic>['a', 'b']);
        } else {
          expect(false, true);
        }
      });
    });

    test('should not error when iterating over a null object', () {
      // PORT NOTE: the Dart `callback` parameter is required (JS passes none).
      expect(() {
        helpers.each(null, () {});
      }, returnsNormally);
    });

    test('should clone an object', () {
      final testData = <String, dynamic>{
        'myProp1': 'abc',
        'myProp2': <dynamic>['a', 'b'],
        'myProp3': <String, dynamic>{
          'myProp4': 5,
          'myProp5': <dynamic>[1, 2],
        },
      };

      final clone = helpers.clone(testData);
      expect(clone, testData);
      expect(clone, isNot(same(testData)));

      expect(clone['myProp2'], isNot(same(testData['myProp2'])));
      expect(clone['myProp3'], isNot(same(testData['myProp3'])));
      expect(_map(clone['myProp3'])['myProp5'], isNot(same(_map(testData['myProp3'])['myProp5'])));
    });

    test('should extend an object', () {
      final original = <String, dynamic>{
        'myProp1': 'abc',
        'myProp2': 56,
      };

      final extension = <String, dynamic>{
        'myProp3': <dynamic>[2, 5, 6],
        'myProp2': 0,
      };

      helpers.extend(original, extension);

      expect(original, <String, dynamic>{
        'myProp1': 'abc',
        'myProp2': 0,
        'myProp3': <dynamic>[2, 5, 6],
      });
    });

    test('should merge a normal config without scales', () {
      final baseConfig = <String, dynamic>{
        'valueProp': 5,
        'arrayProp': <dynamic>[1, 2, 3, 4, 5, 6],
        'objectProp': <String, dynamic>{
          'prop1': 'abc',
          'prop2': 56,
        },
      };

      final toMerge = <String, dynamic>{
        'valueProp2': null,
        'arrayProp': <dynamic>['a', 'c'],
        'objectProp': <String, dynamic>{
          'prop1': 'c',
          'prop3': 'prop3',
        },
      };

      final merged = helpers.configMerge(baseConfig, toMerge);
      expect(merged, <String, dynamic>{
        'valueProp': 5,
        'valueProp2': null,
        'arrayProp': <dynamic>['a', 'c'],
        'objectProp': <String, dynamic>{
          'prop1': 'c',
          'prop2': 56,
          'prop3': 'prop3',
        },
      });
    });

    test('should merge scale configs', () {
      final baseConfig = <String, dynamic>{
        'scales': <String, dynamic>{
          'prop1': <String, dynamic>{
            'abc': 123,
            'def': '456',
          },
          'prop2': 777,
          'yAxes': <dynamic>[
            <String, dynamic>{'type': 'linear'},
            <String, dynamic>{'type': 'log'},
          ],
        },
      };

      final toMerge = <String, dynamic>{
        'scales': <String, dynamic>{
          'prop1': <String, dynamic>{
            'def': 'bbb',
            'ghi': 78,
          },
          'prop2': null,
          'yAxes': <dynamic>[
            <String, dynamic>{'type': 'linear', 'axisProp': 456},
            <String, dynamic>{
              // pulls in linear default config since axis type changes
              'type': 'linear',
              'position': 'right',
            },
            <String, dynamic>{
              // Pulls in linear default config since axis not in base
              'type': 'linear',
            },
          ],
        },
      };

      final merged = helpers.configMerge(baseConfig, toMerge);
      final mergedYAxes = _map(merged['scales'])['yAxes'] as List;
      expect(merged, <String, dynamic>{
        'scales': <String, dynamic>{
          'prop1': <String, dynamic>{
            'abc': 123,
            'def': 'bbb',
            'ghi': 78,
          },
          'prop2': null,
          'yAxes': <dynamic>[
            <String, dynamic>{
              'type': 'linear',
              'axisProp': 456,
            },
            <String, dynamic>{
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
              'position': 'right',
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
                // make it nicer, then check explicitly below
                'callback': _map(_map(mergedYAxes[1])['ticks'])['callback'],
                'autoSkip': true,
                'autoSkipPadding': 0,
                'labelOffset': 0,
              },
              'type': 'linear',
            },
            <String, dynamic>{
              'display': true,
              'gridLines': <String, dynamic>{
                'color': 'rgba(0, 0, 0, 0.1)',
                'drawBorder': true,
                'drawOnChartArea': true,
                'drawTicks': true, // draw ticks extending towards the label,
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
                // make it nicer, then check explicitly below
                'callback': _map(_map(mergedYAxes[2])['ticks'])['callback'],
                'autoSkip': true,
                'autoSkipPadding': 0,
                'labelOffset': 0,
              },
              'type': 'linear',
            },
          ],
        },
      });

      // Are these actually functions
      expect(_map(_map(mergedYAxes[1])['ticks'])['callback'], isA<Function>());
      expect(_map(_map(mergedYAxes[2])['ticks'])['callback'], isA<Function>());
    });

    test('should get value or default', () {
      expect(helpers.getValueAtIndexOrDefault(98, 0, 56), 98);
      expect(helpers.getValueAtIndexOrDefault(0, 0, 56), 0);
      // PORT NOTE: the Dart `index` parameter is a non-nullable int (JS `undefined`).
      expect(helpers.getValueAtIndexOrDefault(null, 0, 56), 56);
      expect(helpers.getValueAtIndexOrDefault(<dynamic>[1, 2, 3], 1, 100), 2);
      expect(helpers.getValueAtIndexOrDefault(<dynamic>[1, 2, 3], 3, 100), 100);
    });

    test('should filter an array', () {
      final data = <dynamic>[-10, 0, 6, 0, 7];
      bool callback(dynamic item) {
        return (item as num) > 2;
      }

      expect(helpers.where(data, callback), <dynamic>[6, 7]);
      expect(helpers.findNextWhere(data, callback), 6);
      expect(helpers.findNextWhere(data, callback, 2), 7);
      expect(helpers.findNextWhere(data, callback, 4), null);
      expect(helpers.findPreviousWhere(data, callback), 7);
      expect(helpers.findPreviousWhere(data, callback, 3), 6);
      expect(helpers.findPreviousWhere(data, callback, 0), null);
    });

    test('should get the correct sign', () {
      expect(helpers.sign(0), 0);
      expect(helpers.sign(10), 1);
      expect(helpers.sign(-5), -1);
    });

    test('should do a log10 operation', () {
      expect(helpers.log10(0), double.negativeInfinity);
      expect(helpers.log10(1), 0);
      // PORT NOTE: jasmine `toBeCloseTo(3, 1e-9)` (precision = 1e-9 digits,
      // i.e. |actual - expected| < 10^-1e-9 / 2 ~= 0.5).
      expect(helpers.log10(1000), closeTo(3, math.pow(10, -1e-9) / 2));
    });

    test('should correctly determine if two numbers are essentially equal', () {
      const epsilon = 2.220446049250313e-16; // Number.EPSILON
      expect(helpers.almostEquals(0, epsilon, 2 * epsilon), true);
      expect(helpers.almostEquals(1, 1.1, 0.0001), false);
      expect(helpers.almostEquals(1e30, 1e30 + epsilon, 0), false);
      expect(helpers.almostEquals(1e30, 1e30 + epsilon, 2 * epsilon), true);
    });

    test('should correctly determine if a numbers are essentially whole', () {
      expect(helpers.almostWhole(0.99999, 0.0001), true);
      expect(helpers.almostWhole(0.9, 0.0001), false);
    });

    test('should generate integer ids', () {
      final uid = helpers.uid();
      expect(uid, isA<num>());
      expect(helpers.uid(), uid + 1);
      expect(helpers.uid(), uid + 2);
      expect(helpers.uid(), uid + 3);
    });

    test('should detect a number', () {
      expect(helpers.isNumber(123), true);
      expect(helpers.isNumber('123'), true);
      expect(helpers.isNumber(null), false);
      expect(helpers.isNumber(double.nan), false);
      expect(helpers.isNumber(null), false); // JS `undefined`
      expect(helpers.isNumber('cbc'), false);
    });

    test('should convert between radians and degrees', () {
      expect(helpers.toRadians(180), math.pi);
      expect(helpers.toRadians(90), 0.5 * math.pi);
      expect(helpers.toDegrees(math.pi), 180);
      expect(helpers.toDegrees(math.pi * 3 / 2), 270);
    });

    test('should get an angle from a point', () {
      final center = <String, dynamic>{
        'x': 0,
        'y': 0,
      };

      expect(
          helpers.getAngleFromPoint(center, <String, dynamic>{
            'x': 0,
            'y': 10,
          }),
          <String, dynamic>{
            'angle': math.pi / 2,
            'distance': 10,
          });

      expect(
          helpers.getAngleFromPoint(center, <String, dynamic>{
            'x': math.sqrt(2),
            'y': math.sqrt(2),
          }),
          <String, dynamic>{
            'angle': math.pi / 4,
            'distance': 2,
          });

      expect(
          helpers.getAngleFromPoint(center, <String, dynamic>{
            'x': -1.0 * math.sqrt(2),
            'y': -1.0 * math.sqrt(2),
          }),
          <String, dynamic>{
            'angle': math.pi * 1.25,
            'distance': 2,
          });
    });

    test('should spline curves', () {
      expect(
          helpers.splineCurve(
              <String, dynamic>{'x': 0, 'y': 0},
              <String, dynamic>{'x': 1, 'y': 1},
              <String, dynamic>{'x': 2, 'y': 0},
              0),
          <String, dynamic>{
            'previous': <String, dynamic>{'x': 1, 'y': 1},
            'next': <String, dynamic>{'x': 1, 'y': 1},
          });

      expect(
          helpers.splineCurve(
              <String, dynamic>{'x': 0, 'y': 0},
              <String, dynamic>{'x': 1, 'y': 1},
              <String, dynamic>{'x': 2, 'y': 0},
              1),
          <String, dynamic>{
            'previous': <String, dynamic>{'x': 0, 'y': 1},
            'next': <String, dynamic>{'x': 2, 'y': 1},
          });
    });

    test('should spline curves with monotone cubic interpolation', () {
      // PORT NOTE: the JS `{_model: {...}}` objects are `Element`s (the Dart
      // helper reads `point.$model`); the comparison is done on `{_model}`.
      Element point(num? x, num? y, bool skip) => Element(<String, dynamic>{
            '_model': <String, dynamic>{'x': x, 'y': y, 'skip': skip},
          });
      final dataPoints = <Element>[
        point(0, 0, false),
        point(3, 6, false),
        point(9, 6, false),
        point(12, 60, false),
        point(15, 60, false),
        point(18, 120, false),
        point(null, null, true),
        point(21, 180, false),
        point(24, 120, false),
        point(27, 125, false),
        point(30, 105, false),
        point(33, 110, false),
        point(33, 110, false),
        point(36, 170, false),
      ];
      helpers.splineCurveMonotone(dataPoints);
      expect(dataPoints.map((p) => <String, dynamic>{'_model': p.$model}).toList(), <dynamic>[
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 0,
            'y': 0,
            'skip': false,
            'controlPointNextX': 1,
            'controlPointNextY': 2,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 3,
            'y': 6,
            'skip': false,
            'controlPointPreviousX': 2,
            'controlPointPreviousY': 6,
            'controlPointNextX': 5,
            'controlPointNextY': 6,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 9,
            'y': 6,
            'skip': false,
            'controlPointPreviousX': 7,
            'controlPointPreviousY': 6,
            'controlPointNextX': 10,
            'controlPointNextY': 6,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 12,
            'y': 60,
            'skip': false,
            'controlPointPreviousX': 11,
            'controlPointPreviousY': 60,
            'controlPointNextX': 13,
            'controlPointNextY': 60,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 15,
            'y': 60,
            'skip': false,
            'controlPointPreviousX': 14,
            'controlPointPreviousY': 60,
            'controlPointNextX': 16,
            'controlPointNextY': 60,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 18,
            'y': 120,
            'skip': false,
            'controlPointPreviousX': 17,
            'controlPointPreviousY': 100,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': null,
            'y': null,
            'skip': true,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 21,
            'y': 180,
            'skip': false,
            'controlPointNextX': 22,
            'controlPointNextY': 160,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 24,
            'y': 120,
            'skip': false,
            'controlPointPreviousX': 23,
            'controlPointPreviousY': 120,
            'controlPointNextX': 25,
            'controlPointNextY': 120,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 27,
            'y': 125,
            'skip': false,
            'controlPointPreviousX': 26,
            'controlPointPreviousY': 125,
            'controlPointNextX': 28,
            'controlPointNextY': 125,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 30,
            'y': 105,
            'skip': false,
            'controlPointPreviousX': 29,
            'controlPointPreviousY': 105,
            'controlPointNextX': 31,
            'controlPointNextY': 105,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 33,
            'y': 110,
            'skip': false,
            'controlPointPreviousX': 32,
            'controlPointPreviousY': 110,
            'controlPointNextX': 33,
            'controlPointNextY': 110,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 33,
            'y': 110,
            'skip': false,
            'controlPointPreviousX': 33,
            'controlPointPreviousY': 110,
            'controlPointNextX': 34,
            'controlPointNextY': 110,
          }
        },
        <String, dynamic>{
          '_model': <String, dynamic>{
            'x': 36,
            'y': 170,
            'skip': false,
            'controlPointPreviousX': 35,
            'controlPointPreviousY': 150,
          }
        },
      ]);
    });

    test('should get the next or previous item in an array', () {
      final testData = <dynamic>[0, 1, 2];

      expect(helpers.nextItem(testData, 0, false), 1);
      expect(helpers.nextItem(testData, 2, false), 2);
      expect(helpers.nextItem(testData, 2, true), 0);
      expect(helpers.nextItem(testData, 1, true), 2);
      expect(helpers.nextItem(testData, -1, false), 0);

      expect(helpers.previousItem(testData, 0, false), 0);
      expect(helpers.previousItem(testData, 0, true), 2);
      expect(helpers.previousItem(testData, 2, false), 1);
      expect(helpers.previousItem(testData, 1, true), 0);
    });

    test('should clear a canvas', () {
      final context = createMockContext();
      // PORT NOTE: `helpers.clear` takes a `Chart`: the JS `{width, height, ctx}`
      // literal is a bare chart (see `mockChart`).
      final chart = mockChart(context)
        ..width = 100
        ..height = 150;
      helpers.clear(chart);

      expect(context.getCalls(), <dynamic>[
        <String, dynamic>{
          'name': 'clearRect',
          'args': <dynamic>[0, 0, 100, 150]
        }
      ]);
    });

    test('should return the width of the longest text in an Array and 2D Array', () {
      final context = createMockContext();
      const font = "normal 12px 'Helvetica Neue', 'Helvetica', 'Arial', sans-serif";
      final arrayOfThings1D = <dynamic>['FooBar', 'Bar'];
      final arrayOfThings2D = <dynamic>[
        <dynamic>['FooBar_1', 'Bar_2'],
        'Foo_1'
      ];

      // Regardless 'FooBar' is the longest label it should return (characters * 10)
      expect(helpers.longestText(context.ctx, font, arrayOfThings1D, <String, dynamic>{}), 60);
      expect(helpers.longestText(context.ctx, font, arrayOfThings2D, <String, dynamic>{}), 80);
      // We check to make sure we made the right calls to the canvas.
      expect(context.getCalls(), <dynamic>[
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['FooBar']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['Bar']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['FooBar_1']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['Bar_2']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['Foo_1']
        },
      ]);
    });

    test('compare text with current longest and update', () {
      final context = createMockContext();
      final data = <String, dynamic>{};
      final gc = <dynamic>[];
      const longest = 70.0;

      expect(helpers.measureText(context.ctx, data, gc, longest, 'foobar'), 70);
      expect(helpers.measureText(context.ctx, data, gc, longest, 'foobar_'), 70);
      expect(helpers.measureText(context.ctx, data, gc, longest, 'foobar_1'), 80);
      // We check to make sure we made the right calls to the canvas.
      expect(context.getCalls(), <dynamic>[
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['foobar']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['foobar_']
        },
        <String, dynamic>{
          'name': 'measureText',
          'args': <dynamic>['foobar_1']
        },
      ]);
    });

    test('count look at all the labels and return maximum number of lines', () {
      createMockContext();
      final arrayOfThings1 = <dynamic>['Foo', 'Bar'];
      final arrayOfThings2 = <dynamic>[
        <dynamic>['Foo', 'Bar'],
        'Foo'
      ];
      final arrayOfThings3 = <dynamic>[
        <dynamic>['Foo', 'Bar', 'Boo'],
        <dynamic>['Foo', 'Bar'],
        'Foo'
      ];

      expect(helpers.numberOfLabelLines(arrayOfThings1), 1);
      expect(helpers.numberOfLabelLines(arrayOfThings2), 2);
      expect(helpers.numberOfLabelLines(arrayOfThings3), 3);
    });

    test('should draw a rounded rectangle', () {
      final context = createMockContext();
      helpers.drawRoundedRectangle(context.ctx, 10, 20, 30, 40, 5);

      expect(context.getCalls(), <dynamic>[
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[15, 20]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[35, 20]
        },
        <String, dynamic>{
          'name': 'quadraticCurveTo',
          'args': <dynamic>[40, 20, 40, 25]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[40, 55]
        },
        <String, dynamic>{
          'name': 'quadraticCurveTo',
          'args': <dynamic>[40, 60, 35, 60]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, 60]
        },
        <String, dynamic>{
          'name': 'quadraticCurveTo',
          'args': <dynamic>[10, 60, 10, 55]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[10, 25]
        },
        <String, dynamic>{
          'name': 'quadraticCurveTo',
          'args': <dynamic>[10, 20, 15, 20]
        },
        <String, dynamic>{'name': 'closePath', 'args': <dynamic>[]},
      ]);
    });

    web.HTMLDivElement createDiv() => web.document.createElement('div') as web.HTMLDivElement;

    test('should get the maximum width and height for a node', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create the div we want to get the max size for
      final innerDiv = createDiv();
      div.appendChild(innerDiv);

      expect(helpers.getMaximumWidth(innerDiv), 200);
      expect(helpers.getMaximumHeight(innerDiv), 300);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum width of a node that has a max-width style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create the div we want to get the max size for and set a max-width style
      final innerDiv = createDiv();
      innerDiv.style.maxWidth = '150px';
      div.appendChild(innerDiv);

      expect(helpers.getMaximumWidth(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum height of a node that has a max-height style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create the div we want to get the max size for and set a max-height style
      final innerDiv = createDiv();
      innerDiv.style.maxHeight = '150px';
      div.appendChild(innerDiv);

      expect(helpers.getMaximumHeight(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum width of a node when the parent has a max-width style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create an inner wrapper around our div we want to size and give that a max-width style
      final parentDiv = createDiv();
      parentDiv.style.maxWidth = '150px';
      div.appendChild(parentDiv);

      // Create the div we want to get the max size for
      final innerDiv = createDiv();
      parentDiv.appendChild(innerDiv);

      expect(helpers.getMaximumWidth(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum height of a node when the parent has a max-height style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create an inner wrapper around our div we want to size and give that a max-height style
      final parentDiv = createDiv();
      parentDiv.style.maxHeight = '150px';
      div.appendChild(parentDiv);

      // Create the div we want to get the max size for
      final innerDiv = createDiv();
      innerDiv.style.height = '300px'; // make it large
      parentDiv.appendChild(innerDiv);

      expect(helpers.getMaximumHeight(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum width of a node that has a percentage max-width style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create the div we want to get the max size for and set a max-width style
      final innerDiv = createDiv();
      innerDiv.style.maxWidth = '50%';
      div.appendChild(innerDiv);

      expect(helpers.getMaximumWidth(innerDiv), 100);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum height of a node that has a percentage max-height style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create the div we want to get the max size for and set a max-height style
      final innerDiv = createDiv();
      innerDiv.style.maxHeight = '50%';
      div.appendChild(innerDiv);

      expect(helpers.getMaximumHeight(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum width of a node when the parent has a percentage max-width style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create an inner wrapper around our div we want to size and give that a max-width style
      final parentDiv = createDiv();
      parentDiv.style.maxWidth = '50%';
      div.appendChild(parentDiv);

      // Create the div we want to get the max size for
      final innerDiv = createDiv();
      parentDiv.appendChild(innerDiv);

      expect(helpers.getMaximumWidth(innerDiv), 100);

      web.document.body!.removeChild(div);
    });

    test('should get the maximum height of a node when the parent has a percentage max-height style', () {
      // Create div with fixed size as a test bed
      final div = createDiv();
      div.style.width = '200px';
      div.style.height = '300px';

      web.document.body!.appendChild(div);

      // Create an inner wrapper around our div we want to size and give that a max-height style
      final parentDiv = createDiv();
      parentDiv.style.maxHeight = '50%';
      div.appendChild(parentDiv);

      final innerDiv = createDiv();
      innerDiv.style.height = '300px'; // make it large
      parentDiv.appendChild(innerDiv);

      expect(helpers.getMaximumHeight(innerDiv), 150);

      web.document.body!.removeChild(div);
    });

    group('Color helper', () {
      // PORT NOTE: `typeof obj === 'object' && obj.hasOwnProperty('values') &&
      // obj.values.hasOwnProperty('rgb')` -> a `Color` whose `values` has 'rgb'.
      bool isColorInstance(Object? obj) {
        return obj is Color && obj.values.containsKey('rgb');
      }

      test('should return a color when called with a color', () {
        expect(isColorInstance(helpers.color('rgb(1, 2, 3)')), true);
      });

      test('should return a color when called with a CanvasGradient instance', () {
        final context = (web.document.createElement('canvas') as web.HTMLCanvasElement).getContext('2d')
            as web.CanvasRenderingContext2D;
        final gradient = context.createLinearGradient(0, 1, 2, 3);

        expect(isColorInstance(helpers.color(gradient)), true);
      });
    });

    group('Background hover color helper', () {
      test('should return a CanvasPattern when called with a CanvasPattern', () async {
        final loaded = Completer<void>();
        final dots = web.HTMLImageElement();
        dots.src =
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAMAAAAolt3jAAAAD1BMVEUAAAD///////////////+PQt5oAAAABXRSTlMAHlFhZsfk/BEAAAAqSURBVHgBY2BgZGJmYmSAAUYWEIDzmcBcJhiXGcxlRpPFrhdmMiqgvX0AcGIBEUAo6UAAAAAASUVORK5CYII=';
        // PORT NOTE: the assertions run after awaiting the image `load` event
        // (the JS `onload` callback runs outside of the test zone).
        dots.onload = ((web.Event e) {
          loaded.complete();
        }).toJS;
        await loaded.future;

        final chartContext = (web.document.createElement('canvas') as web.HTMLCanvasElement).getContext('2d')
            as web.CanvasRenderingContext2D;
        final patternCanvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
        final patternContext = patternCanvas.getContext('2d') as web.CanvasRenderingContext2D;
        final pattern = patternContext.createPattern(dots, 'repeat');
        patternContext.fillStyle = pattern!;

        final backgroundColor = helpers.getHoverColor(chartContext.createPattern(patternCanvas, 'repeat'));

        expect((backgroundColor as JSAny?).isA<web.CanvasPattern>(), true);
      });

      test('should return a modified version of color when called with a color', () {
        const originalColorRGB = 'rgb(70, 191, 189)';

        expect(helpers.getHoverColor('#46BFBD'), isNot(originalColorRGB));
      });
    });
  });
}
