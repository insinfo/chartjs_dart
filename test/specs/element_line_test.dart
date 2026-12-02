// Port of Chart.js 2.6.0 `test/specs/element.line.tests.js`.
@TestOn('browser')
library;


import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

// Tests for the line element
  group('Chart.elements.Line', () {
    test('should be constructed', () {
      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_points': <dynamic>[1, 2, 3, 4]
      });

      expect(line, isNot(null));
      expect(line.getProperty('_datasetindex'), 2);
      expect(line.getProperty('_points'), equals(<dynamic>[1, 2, 3, 4]));
    });

    test('should draw with default settings', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': false, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test('should draw with straight lines for a tension of 0', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'tension': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
          'tension': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10,
          'tension': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'tension': 0
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': false, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test('should draw stepped lines, with "before" interpolation', () {
      // Both `true` and `'before'` should draw the same steppedLine
      var beforeInterpolations = <dynamic>[true, 'before'];

      beforeInterpolations.forEach((mode) {
        var mockContext = createMockContext();

        // Create our points
        var points = <Element>[];
        points.add(Point(<String, dynamic>{
          '_datasetindex': 2,
          '_index': 0,
          '_view': <String, dynamic>{
            'x': 0,
            'y': 10,
            'controlPointNextX': 0,
            'controlPointNextY': 10,
            'steppedLine': mode
          }
        }));
        points.add(Point(<String, dynamic>{
          '_datasetindex': 2,
          '_index': 1,
          '_view': <String, dynamic>{
            'x': 5,
            'y': 0,
            'controlPointPreviousX': 5,
            'controlPointPreviousY': 0,
            'controlPointNextX': 5,
            'controlPointNextY': 0,
            'steppedLine': mode
          }
        }));
        points.add(Point(<String, dynamic>{
          '_datasetindex': 2,
          '_index': 2,
          '_view': <String, dynamic>{
            'x': 15,
            'y': -10,
            'controlPointPreviousX': 15,
            'controlPointPreviousY': -10,
            'controlPointNextX': 15,
            'controlPointNextY': -10,
            'steppedLine': mode
          }
        }));
        points.add(Point(<String, dynamic>{
          '_datasetindex': 2,
          '_index': 3,
          '_view': <String, dynamic>{
            'x': 19,
            'y': -5,
            'controlPointPreviousX': 19,
            'controlPointPreviousY': -5,
            'controlPointNextX': 19,
            'controlPointNextY': -5,
            'steppedLine': mode
          }
        }));

        var line = Line(<String, dynamic>{
          '_datasetindex': 2,
          '_chart': mockChart(mockContext),
          '_children': points,
          // Need to provide some settings
          '_view': <String, dynamic>{
            'fill': false, // don't want to fill
            'tension': 0, // no bezier curve for now
          }
        });

        line.draw();

        expect(
            mockContext.getCalls(),
            equals(<dynamic>[
              <String, dynamic>{
                'name': 'save',
                'args': <dynamic>[],
              },
              <String, dynamic>{
                'name': 'setLineCap',
                'args': <dynamic>['butt']
              },
              <String, dynamic>{
                'name': 'setLineDash',
                'args': <dynamic>[<dynamic>[]]
              },
              <String, dynamic>{
                'name': 'setLineDashOffset',
                'args': <dynamic>[0.0]
              },
              <String, dynamic>{
                'name': 'setLineJoin',
                'args': <dynamic>['miter']
              },
              <String, dynamic>{
                'name': 'setLineWidth',
                'args': <dynamic>[3]
              },
              <String, dynamic>{
                'name': 'setStrokeStyle',
                'args': <dynamic>['rgba(0,0,0,0.1)']
              },
              <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
              <String, dynamic>{
                'name': 'moveTo',
                'args': <dynamic>[0, 10]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[5, 10]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[5, 0]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[15, 0]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[15, -10]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[19, -10]
              },
              <String, dynamic>{
                'name': 'lineTo',
                'args': <dynamic>[19, -5]
              },
              <String, dynamic>{
                'name': 'stroke',
                'args': <dynamic>[],
              },
              <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
            ]));
      });
    });

    test('should draw stepped lines, with "after" interpolation', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'steppedLine': 'after'
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
          'steppedLine': 'after'
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10,
          'steppedLine': 'after'
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'steppedLine': 'after'
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': false, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[0, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -5]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test('should draw with custom settings', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now

          'borderCapStyle': 'round',
          'borderColor': 'rgb(255, 255, 0)',
          'borderDash': <dynamic>[2, 2],
          'borderDashOffset': 1.5,
          'borderJoinStyle': 'bevel',
          'borderWidth': 4,
          'backgroundColor': 'rgb(0, 0, 0)'
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['round']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[
            <dynamic>[2, 2]
          ]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[1.5]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['bevel']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[4]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgb(255, 255, 0)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[0, 10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, -10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[19, -5]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip points correctly', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[0, 10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[19, -5]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip points correctly when spanGaps is true', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
          'spanGaps': true
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[0, 10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[19, -5]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip points correctly when all points are skipped', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'skip': true
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
          'spanGaps': true
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip the first point correctly', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, -10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[19, -5]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip the first point correctly when spanGaps is true', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
          'spanGaps': true
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, -10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[19, -5]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip the last point correctly', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'skip': true
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[0, 10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, -10]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should skip the last point correctly when spanGaps is true', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{'x': 0, 'y': 10, 'controlPointNextX': 0, 'controlPointNextY': 10}
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'skip': true
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true,
          'tension': 0, // no bezier curve for now
          'spanGaps': true
        }
      });

      line.draw();

      var expected = <dynamic>[
        <String, dynamic>{'name': 'save', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'setLineCap',
          'args': <dynamic>['butt']
        },
        <String, dynamic>{
          'name': 'setLineDash',
          'args': <dynamic>[<dynamic>[]]
        },
        <String, dynamic>{
          'name': 'setLineDashOffset',
          'args': <dynamic>[0]
        },
        <String, dynamic>{
          'name': 'setLineJoin',
          'args': <dynamic>['miter']
        },
        <String, dynamic>{
          'name': 'setLineWidth',
          'args': <dynamic>[3]
        },
        <String, dynamic>{
          'name': 'setStrokeStyle',
          'args': <dynamic>['rgba(0,0,0,0.1)']
        },
        <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
        <String, dynamic>{
          'name': 'moveTo',
          'args': <dynamic>[0, 10]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[5, 0]
        },
        <String, dynamic>{
          'name': 'lineTo',
          'args': <dynamic>[15, -10]
        },
        <String, dynamic>{'name': 'stroke', 'args': <dynamic>[]},
        <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
      ];
      expect(mockContext.getCalls(), equals(expected));
    });

    test('should be able to draw with a loop back to the beginning point', () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointPreviousX': 0,
          'controlPointPreviousY': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        '_loop': true, // want the line to loop back to the first point
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test(
        'should be able to draw with a loop back to the beginning point when there is a skip in the middle of the dataset',
        () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointPreviousX': 0,
          'controlPointPreviousY': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        '_loop': true, // want the line to loop back to the first point
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test(
        'should be able to draw with a loop back to the beginning point when span gaps is true and there is a skip in the middle of the dataset',
        () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointPreviousX': 0,
          'controlPointPreviousY': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        '_loop': true, // want the line to loop back to the first point
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true, // don't want to fill
          'tension': 0, // no bezier curve for now
          'spanGaps': true
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test(
        'should be able to draw with a loop back to the beginning point when the first point is skipped',
        () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointPreviousX': 0,
          'controlPointPreviousY': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10,
          'skip': true
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        '_loop': true, // want the line to loop back to the first point
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[19, -5]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });

    test(
        'should be able to draw with a loop back to the beginning point when the last point is skipped',
        () {
      var mockContext = createMockContext();

      // Create our points
      var points = <Element>[];
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 0,
        '_view': <String, dynamic>{
          'x': 0,
          'y': 10,
          'controlPointPreviousX': 0,
          'controlPointPreviousY': 10,
          'controlPointNextX': 0,
          'controlPointNextY': 10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 1,
        '_view': <String, dynamic>{
          'x': 5,
          'y': 0,
          'controlPointPreviousX': 5,
          'controlPointPreviousY': 0,
          'controlPointNextX': 5,
          'controlPointNextY': 0,
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 2,
        '_view': <String, dynamic>{
          'x': 15,
          'y': -10,
          'controlPointPreviousX': 15,
          'controlPointPreviousY': -10,
          'controlPointNextX': 15,
          'controlPointNextY': -10
        }
      }));
      points.add(Point(<String, dynamic>{
        '_datasetindex': 2,
        '_index': 3,
        '_view': <String, dynamic>{
          'x': 19,
          'y': -5,
          'controlPointPreviousX': 19,
          'controlPointPreviousY': -5,
          'controlPointNextX': 19,
          'controlPointNextY': -5,
          'skip': true
        }
      }));

      var line = Line(<String, dynamic>{
        '_datasetindex': 2,
        '_chart': mockChart(mockContext),
        '_children': points,
        '_loop': true, // want the line to loop back to the first point
        // Need to provide some settings
        '_view': <String, dynamic>{
          'fill': true, // don't want to fill
          'tension': 0, // no bezier curve for now
        }
      });

      line.draw();

      expect(
          mockContext.getCalls(),
          equals(<dynamic>[
            <String, dynamic>{
              'name': 'save',
              'args': <dynamic>[],
            },
            <String, dynamic>{
              'name': 'setLineCap',
              'args': <dynamic>['butt']
            },
            <String, dynamic>{
              'name': 'setLineDash',
              'args': <dynamic>[<dynamic>[]]
            },
            <String, dynamic>{
              'name': 'setLineDashOffset',
              'args': <dynamic>[0.0]
            },
            <String, dynamic>{
              'name': 'setLineJoin',
              'args': <dynamic>['miter']
            },
            <String, dynamic>{
              'name': 'setLineWidth',
              'args': <dynamic>[3]
            },
            <String, dynamic>{
              'name': 'setStrokeStyle',
              'args': <dynamic>['rgba(0,0,0,0.1)']
            },
            <String, dynamic>{'name': 'beginPath', 'args': <dynamic>[]},
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[5, 0]
            },
            <String, dynamic>{
              'name': 'lineTo',
              'args': <dynamic>[15, -10]
            },
            <String, dynamic>{
              'name': 'moveTo',
              'args': <dynamic>[0, 10]
            },
            <String, dynamic>{
              'name': 'stroke',
              'args': <dynamic>[],
            },
            <String, dynamic>{'name': 'restore', 'args': <dynamic>[]}
          ]));
    });
  });
}
