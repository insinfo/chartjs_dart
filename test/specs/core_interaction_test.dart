// Port of Chart.js 2.6.0 `test/specs/core.interaction.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

// Tests of the interaction handlers in Core.Interaction

// Test the rectangle element
  group('Core.Interaction', () {
    group('point mode', () {
      test('should return all items under the point', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 20, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);
        var point = meta0.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$model!['x'],
          'clientY': rect.top + point.$model!['y'],
          'currentTarget': node,
        };

        var elements = Interaction.modes['point']!(chart, fakeEvent(evt), null);
        expect(elements, equals(<dynamic>[point, meta1.data[1]]));
      });

      test('should return an empty array when no items are found', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 20, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event at (0, 0)
        var node = chart.canvas!;
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': 0,
          'clientY': 0,
          'currentTarget': node,
        };

        var elements = Interaction.modes['point']!(chart, fakeEvent(evt), null);
        expect(elements, equals(<dynamic>[]));
      });
    });

    group('index mode', () {
      test('should return all items at the same index', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);
        var point = meta0.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$model!['x'],
          'clientY': rect.top + point.$model!['y'],
          'currentTarget': node,
        };

        var elements = Interaction.modes['index']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[point, meta1.data[1]]));
      });

      test('should return all items at the same index when intersect is false', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left,
          'clientY': rect.top,
          'currentTarget': node,
        };

        var elements = Interaction.modes['index']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[meta0.data[0], meta1.data[0]]));
      });
    });

    group('dataset mode', () {
      test('should return all items in the dataset of the first item found', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta = chart.getDatasetMeta(0);
        var point = meta.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$model!['x'],
          'clientY': rect.top + point.$model!['y'],
          'currentTarget': node,
        };

        var elements = Interaction.modes['dataset']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(meta.data));
      });

      test('should return all items in the dataset of the first item found when intersect is false',
          () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left,
          'clientY': rect.top,
          'currentTarget': node,
        };

        var elements = Interaction.modes['dataset']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': false});

        var meta = chart.getDatasetMeta(1);
        expect(elements, equals(meta.data));
      });
    });

    group('nearest mode', () {
      test('should return the nearest item', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta = chart.getDatasetMeta(1);
        var node = chart.canvas!;
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': 0,
          'clientY': 0,
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[meta.data[0]]));
      });

      test('should return the smallest item if more than 1 are at the same distance', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 5, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{
          'x': meta0.data[1].$view!['x'],
          'y': (meta0.data[1].$view!['y'] + meta1.data[1].$view!['y']) / 2
        };

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[meta0.data[1]]));
      });

      test('should return the lowest dataset index if size and area are the same', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{
          'x': meta0.data[1].$view!['x'],
          'y': (meta0.data[1].$view!['y'] + meta1.data[1].$view!['y']) / 2
        };

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[meta0.data[1]]));
      });
    });

    group('nearest intersect mode', () {
      test('should return the nearest item', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 20, 30],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta = chart.getDatasetMeta(1);
        var point = meta.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$view!['x'] + 15,
          'clientY': rect.top + point.$view!['y'],
          'currentTarget': node,
        };

        // Nothing intersects so find nothing
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[]));

        evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$view!['x'],
          'clientY': rect.top + point.$view!['y'],
          'currentTarget': node,
        };
        elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[point]));
      });

      test('should return the nearest item even if 2 intersect', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 39, 30],
                'pointRadius': <dynamic>[5, 30, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[meta0.data[1]]));
      });

      test('should return the smallest item if more than 1 are at the same distance', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 5, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[meta0.data[1]]));
      });

      test('should return the item at the lowest dataset index if distance and area are the same',
          () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        // Nearest to 0,0 (top left) will be first point of dataset 2
        var elements = Interaction.modes['nearest']!(
            chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[meta0.data[1]]));
      });
    });

    group('x mode', () {
      test('should return items at the same x value when intersect is false', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top,
          'currentTarget': node,
        };

        var elements =
            Interaction.modes['x']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[meta0.data[1], meta1.data[1]]));

        evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'] + 20, // out of range
          'clientY': rect.top,
          'currentTarget': node,
        };

        elements =
            Interaction.modes['x']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[]));
      });

      test('should return items at the same x value when intersect is true', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top,
          'currentTarget': node,
        };

        var elements =
            Interaction.modes['x']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[])); // we don't intersect anything

        evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        elements =
            Interaction.modes['x']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[meta0.data[1], meta1.data[1]]));
      });
    });

    group('y mode', () {
      test('should return items at the same y value when intersect is false', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left,
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        var elements =
            Interaction.modes['y']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements,
            equals(<dynamic>[meta0.data[1], meta1.data[0], meta1.data[1], meta1.data[2]]));

        evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'] + 20, // out of range
          'currentTarget': node,
        };

        elements =
            Interaction.modes['y']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': false});
        expect(elements, equals(<dynamic>[]));
      });

      test('should return items at the same y value when intersect is true', () {
        var chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Dataset 1',
                'data': <dynamic>[10, 40, 30],
                'pointRadius': <dynamic>[5, 10, 5],
                'pointHoverBorderColor': 'rgb(255, 0, 0)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'label': 'Dataset 2',
                'data': <dynamic>[40, 40, 40],
                'pointRadius': <dynamic>[10, 10, 10],
                'pointHoverBorderColor': 'rgb(0, 0, 255)',
                'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
              }
            ],
            'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
          }
        });

        // Trigger an event over top of the
        var meta0 = chart.getDatasetMeta(0);
        var meta1 = chart.getDatasetMeta(1);

        // Halfway between 2 mid points
        var pt = <String, dynamic>{'x': meta0.data[1].$view!['x'], 'y': meta0.data[1].$view!['y']};

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();
        var evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left,
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        var elements =
            Interaction.modes['y']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements, equals(<dynamic>[])); // we don't intersect anything

        evt = <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + pt['x'],
          'clientY': rect.top + pt['y'],
          'currentTarget': node,
        };

        elements =
            Interaction.modes['y']!(chart, fakeEvent(evt), <String, dynamic>{'intersect': true});
        expect(elements,
            equals(<dynamic>[meta0.data[1], meta1.data[0], meta1.data[1], meta1.data[2]]));
      });
    });
  });
}
