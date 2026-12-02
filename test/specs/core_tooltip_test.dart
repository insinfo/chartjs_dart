// Port of Chart.js 2.6.0 `test/specs/core.tooltip.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

  // PORT NOTE: in the JS (karma) run, `core.controller.tests.js` executes
  // before this spec in the same page and leaks these global defaults changes
  // ('should initialize config with default options'). Some expectations below
  // depend on them (e.g. `labelColors` with hover colors needs the line hover
  // mode 'x-axis'); each Dart test file runs isolated, so they are reproduced here.
  setUpAll(() {
    final defaults = Chart.defaults;
    defaults['global']['responsiveAnimationDuration'] = 42;
    defaults['global']['hover']['onHover'] = () {};
    defaults['line']['hover']['mode'] = 'x-axis';
    defaults['line']['spanGaps'] = true;
  });

// Test the rectangle element
  group('Core.Tooltip', () {
    group('config', () {
      test('should not include the dataset label in the body string if not defined', () {
        var data = <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 20, 30],
              'pointHoverBorderColor': 'rgb(255, 0, 0)',
              'pointHoverBackgroundColor': 'rgb(0, 255, 0)'
            }
          ],
          'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
        };
        var tooltipItem = <String, dynamic>{
          'index': 1,
          'datasetIndex': 0,
          'xLabel': 'Point 2',
          'yLabel': '20'
        };

        var label = Chart.defaults['global']['tooltips']['callbacks']['label'](tooltipItem, data);
        expect(label, '20');

        data['datasets'][0]['label'] = 'My dataset';
        label = Chart.defaults['global']['tooltips']['callbacks']['label'](tooltipItem, data);
        expect(label, 'My dataset: 20');
      });
    });

    group('index mode', () {
      test('Should only use x distance when intersect is false', () {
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
          },
          'options': <String, dynamic>{
            'tooltips': <String, dynamic>{'mode': 'index', 'intersect': false}
          }
        });

        // Trigger an event over top of the
        var meta = chart.getDatasetMeta(0);
        var point = meta.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = createMouseEvent('mousemove', <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$model!['x'],
          'clientY': 0
        });

        // Manually trigger rather than having an async test
        node.dispatchEvent(evt);

        // Check and see if tooltip was displayed
        var tooltip = chart.tooltip!;
        var globalDefaults = Chart.defaults['global'];

        expect(
            tooltip.$view,
            (objectContaining(<String, dynamic>{
              // Positioning
              'xPadding': 6,
              'yPadding': 6,
              'xAlign': 'left',
              'yAlign': 'center',

              // Body
              'bodyFontColor': '#fff',
              '_bodyFontFamily': globalDefaults['defaultFontFamily'],
              '_bodyFontStyle': globalDefaults['defaultFontStyle'],
              '_bodyAlign': 'left',
              'bodyFontSize': globalDefaults['defaultFontSize'],
              'bodySpacing': 2,

              // Title
              'titleFontColor': '#fff',
              '_titleFontFamily': globalDefaults['defaultFontFamily'],
              '_titleFontStyle': 'bold',
              'titleFontSize': globalDefaults['defaultFontSize'],
              '_titleAlign': 'left',
              'titleSpacing': 2,
              'titleMarginBottom': 6,

              // Footer
              'footerFontColor': '#fff',
              '_footerFontFamily': globalDefaults['defaultFontFamily'],
              '_footerFontStyle': 'bold',
              'footerFontSize': globalDefaults['defaultFontSize'],
              '_footerAlign': 'left',
              'footerSpacing': 2,
              'footerMarginTop': 6,

              // Appearance
              'caretSize': 5,
              'cornerRadius': 6,
              'backgroundColor': 'rgba(0,0,0,0.8)',
              'opacity': 1,
              'legendColorBackground': '#fff',
              'displayColors': true,

              // Text
              'title': <dynamic>['Point 2'],
              'beforeBody': <dynamic>[],
              'body': <dynamic>[
                <String, dynamic>{
                  'before': <dynamic>[],
                  'lines': <dynamic>['Dataset 1: 20'],
                  'after': <dynamic>[]
                },
                <String, dynamic>{
                  'before': <dynamic>[],
                  'lines': <dynamic>['Dataset 2: 40'],
                  'after': <dynamic>[]
                }
              ],
              'afterBody': <dynamic>[],
              'footer': <dynamic>[],
              'caretPadding': 2,
              'labelColors': <dynamic>[
                <String, dynamic>{
                  'borderColor': 'rgb(255, 0, 0)',
                  'backgroundColor': 'rgb(0, 255, 0)'
                },
                <String, dynamic>{
                  'borderColor': 'rgb(0, 0, 255)',
                  'backgroundColor': 'rgb(0, 255, 255)'
                }
              ]
            })));

        expect(tooltip.$view!['x'], closeToPixel(263));
        expect(tooltip.$view!['y'], closeToPixel(155));
      });

      test('Should only display if intersecting if intersect is set', () {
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
          },
          'options': <String, dynamic>{
            'tooltips': <String, dynamic>{'mode': 'index', 'intersect': true}
          }
        });

        // Trigger an event over top of the
        var meta = chart.getDatasetMeta(0);
        var point = meta.data[1];

        var node = chart.canvas!;
        var rect = node.getBoundingClientRect();

        var evt = createMouseEvent('mousemove', <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': rect.left + point.$model!['x'],
          'clientY': 0
        });

        // Manually trigger rather than having an async test
        node.dispatchEvent(evt);

        // Check and see if tooltip was displayed
        var tooltip = chart.tooltip!;
        var globalDefaults = Chart.defaults['global'];

        expect(
            tooltip.$view,
            (objectContaining(<String, dynamic>{
              // Positioning
              'xPadding': 6,
              'yPadding': 6,

              // Body
              'bodyFontColor': '#fff',
              '_bodyFontFamily': globalDefaults['defaultFontFamily'],
              '_bodyFontStyle': globalDefaults['defaultFontStyle'],
              '_bodyAlign': 'left',
              'bodyFontSize': globalDefaults['defaultFontSize'],
              'bodySpacing': 2,

              // Title
              'titleFontColor': '#fff',
              '_titleFontFamily': globalDefaults['defaultFontFamily'],
              '_titleFontStyle': 'bold',
              'titleFontSize': globalDefaults['defaultFontSize'],
              '_titleAlign': 'left',
              'titleSpacing': 2,
              'titleMarginBottom': 6,

              // Footer
              'footerFontColor': '#fff',
              '_footerFontFamily': globalDefaults['defaultFontFamily'],
              '_footerFontStyle': 'bold',
              'footerFontSize': globalDefaults['defaultFontSize'],
              '_footerAlign': 'left',
              'footerSpacing': 2,
              'footerMarginTop': 6,

              // Appearance
              'caretSize': 5,
              'cornerRadius': 6,
              'backgroundColor': 'rgba(0,0,0,0.8)',
              'opacity': 0,
              'legendColorBackground': '#fff',
              'displayColors': true,
            })));
      });
    });

    test('Should display in single mode', () {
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
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{'mode': 'single'}
        }
      });

      // Trigger an event over top of the
      var meta = chart.getDatasetMeta(0);
      var point = meta.data[1];

      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();

      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point.$model!['x'],
        'clientY': rect.top + point.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;
      var globalDefaults = Chart.defaults['global'];

      expect(
          tooltip.$view,
          (objectContaining(<String, dynamic>{
            // Positioning
            'xPadding': 6,
            'yPadding': 6,
            'xAlign': 'left',
            'yAlign': 'center',

            // Body
            'bodyFontColor': '#fff',
            '_bodyFontFamily': globalDefaults['defaultFontFamily'],
            '_bodyFontStyle': globalDefaults['defaultFontStyle'],
            '_bodyAlign': 'left',
            'bodyFontSize': globalDefaults['defaultFontSize'],
            'bodySpacing': 2,

            // Title
            'titleFontColor': '#fff',
            '_titleFontFamily': globalDefaults['defaultFontFamily'],
            '_titleFontStyle': 'bold',
            'titleFontSize': globalDefaults['defaultFontSize'],
            '_titleAlign': 'left',
            'titleSpacing': 2,
            'titleMarginBottom': 6,

            // Footer
            'footerFontColor': '#fff',
            '_footerFontFamily': globalDefaults['defaultFontFamily'],
            '_footerFontStyle': 'bold',
            'footerFontSize': globalDefaults['defaultFontSize'],
            '_footerAlign': 'left',
            'footerSpacing': 2,
            'footerMarginTop': 6,

            // Appearance
            'caretSize': 5,
            'cornerRadius': 6,
            'backgroundColor': 'rgba(0,0,0,0.8)',
            'opacity': 1,
            'legendColorBackground': '#fff',
            'displayColors': true,

            // Text
            'title': <dynamic>['Point 2'],
            'beforeBody': <dynamic>[],
            'body': <dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['Dataset 1: 20'],
                'after': <dynamic>[]
              }
            ],
            'afterBody': <dynamic>[],
            'footer': <dynamic>[],
            'caretPadding': 2,
            'labelColors': <dynamic>[
              <String, dynamic>{
                'borderColor': 'rgb(255, 0, 0)',
                'backgroundColor': 'rgb(0, 255, 0)'
              }
            ]
          })));

      expect(tooltip.$view!['x'], closeToPixel(263));
      expect(tooltip.$view!['y'], closeToPixel(312));
    });

    test('Should display information from user callbacks', () {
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
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{
            'mode': 'label',
            'callbacks': <String, dynamic>{
              'beforeTitle': () {
                return 'beforeTitle';
              },
              'title': () {
                return 'title';
              },
              'afterTitle': () {
                return 'afterTitle';
              },
              'beforeBody': () {
                return 'beforeBody';
              },
              'beforeLabel': () {
                return 'beforeLabel';
              },
              'label': () {
                return 'label';
              },
              'afterLabel': () {
                return 'afterLabel';
              },
              'afterBody': () {
                return 'afterBody';
              },
              'beforeFooter': () {
                return 'beforeFooter';
              },
              'footer': () {
                return 'footer';
              },
              'afterFooter': () {
                return 'afterFooter';
              }
            }
          }
        }
      });

      // Trigger an event over top of the
      var meta = chart.getDatasetMeta(0);
      var point = meta.data[1];

      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();

      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point.$model!['x'],
        'clientY': rect.top + point.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;
      var globalDefaults = Chart.defaults['global'];

      expect(
          tooltip.$view,
          (objectContaining(<String, dynamic>{
            // Positioning
            'xPadding': 6,
            'yPadding': 6,
            'xAlign': 'center',
            'yAlign': 'top',

            // Body
            'bodyFontColor': '#fff',
            '_bodyFontFamily': globalDefaults['defaultFontFamily'],
            '_bodyFontStyle': globalDefaults['defaultFontStyle'],
            '_bodyAlign': 'left',
            'bodyFontSize': globalDefaults['defaultFontSize'],
            'bodySpacing': 2,

            // Title
            'titleFontColor': '#fff',
            '_titleFontFamily': globalDefaults['defaultFontFamily'],
            '_titleFontStyle': 'bold',
            'titleFontSize': globalDefaults['defaultFontSize'],
            '_titleAlign': 'left',
            'titleSpacing': 2,
            'titleMarginBottom': 6,

            // Footer
            'footerFontColor': '#fff',
            '_footerFontFamily': globalDefaults['defaultFontFamily'],
            '_footerFontStyle': 'bold',
            'footerFontSize': globalDefaults['defaultFontSize'],
            '_footerAlign': 'left',
            'footerSpacing': 2,
            'footerMarginTop': 6,

            // Appearance
            'caretSize': 5,
            'cornerRadius': 6,
            'backgroundColor': 'rgba(0,0,0,0.8)',
            'opacity': 1,
            'legendColorBackground': '#fff',

            // Text
            'title': <dynamic>['beforeTitle', 'title', 'afterTitle'],
            'beforeBody': <dynamic>['beforeBody'],
            'body': <dynamic>[
              <String, dynamic>{
                'before': <dynamic>['beforeLabel'],
                'lines': <dynamic>['label'],
                'after': <dynamic>['afterLabel']
              },
              <String, dynamic>{
                'before': <dynamic>['beforeLabel'],
                'lines': <dynamic>['label'],
                'after': <dynamic>['afterLabel']
              }
            ],
            'afterBody': <dynamic>['afterBody'],
            'footer': <dynamic>['beforeFooter', 'footer', 'afterFooter'],
            'caretPadding': 2,
            'labelColors': <dynamic>[
              <String, dynamic>{
                'borderColor': 'rgb(255, 0, 0)',
                'backgroundColor': 'rgb(0, 255, 0)'
              },
              <String, dynamic>{
                'borderColor': 'rgb(0, 0, 255)',
                'backgroundColor': 'rgb(0, 255, 255)'
              }
            ]
          })));

      expect(tooltip.$view!['x'], closeToPixel(211));
      expect(tooltip.$view!['y'], closeToPixel(190));
    });

    test('Should allow sorting items', () {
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
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{
            'mode': 'label',
            'itemSort': (a, b) {
              return a['datasetIndex'] > b['datasetIndex'] ? -1 : 1;
            }
          }
        }
      });

      // Trigger an event over top of the
      var meta0 = chart.getDatasetMeta(0);
      var point0 = meta0.data[1];

      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();

      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point0.$model!['x'],
        'clientY': rect.top + point0.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;

      expect(
          tooltip.$view,
          (objectContaining(<String, dynamic>{
            // Positioning
            'xAlign': 'left',
            'yAlign': 'center',

            // Text
            'title': <dynamic>['Point 2'],
            'beforeBody': <dynamic>[],
            'body': <dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['Dataset 2: 40'],
                'after': <dynamic>[]
              },
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['Dataset 1: 20'],
                'after': <dynamic>[]
              }
            ],
            'afterBody': <dynamic>[],
            'footer': <dynamic>[],
            'labelColors': <dynamic>[
              <String, dynamic>{
                'borderColor': 'rgb(0, 0, 255)',
                'backgroundColor': 'rgb(0, 255, 255)'
              },
              <String, dynamic>{
                'borderColor': 'rgb(255, 0, 0)',
                'backgroundColor': 'rgb(0, 255, 0)'
              }
            ]
          })));

      expect(tooltip.$view!['x'], closeToPixel(263));
      expect(tooltip.$view!['y'], closeToPixel(155));
    });

    test('should filter items from the tooltip using the callback', () {
      var chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'label': 'Dataset 1',
              'data': <dynamic>[10, 20, 30],
              'pointHoverBorderColor': 'rgb(255, 0, 0)',
              'pointHoverBackgroundColor': 'rgb(0, 255, 0)',
              'tooltipHidden': true
            },
            <String, dynamic>{
              'label': 'Dataset 2',
              'data': <dynamic>[40, 40, 40],
              'pointHoverBorderColor': 'rgb(0, 0, 255)',
              'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
            }
          ],
          'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{
            'mode': 'label',
            'filter': (tooltipItem, data) {
              // For testing purposes remove the first dataset that has a tooltipHidden property
              return data['datasets'][tooltipItem['datasetIndex']]['tooltipHidden'] !=
                  true; // JS: !undefined
            }
          }
        }
      });

      // Trigger an event over top of the
      var meta0 = chart.getDatasetMeta(0);
      var point0 = meta0.data[1];

      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();

      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point0.$model!['x'],
        'clientY': rect.top + point0.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;

      expect(
          tooltip.$view,
          (objectContaining(<String, dynamic>{
            // Positioning
            'xAlign': 'left',
            'yAlign': 'center',

            // Text
            'title': <dynamic>['Point 2'],
            'beforeBody': <dynamic>[],
            'body': <dynamic>[
              <String, dynamic>{
                'before': <dynamic>[],
                'lines': <dynamic>['Dataset 2: 40'],
                'after': <dynamic>[]
              }
            ],
            'afterBody': <dynamic>[],
            'footer': <dynamic>[],
            'labelColors': <dynamic>[
              <String, dynamic>{
                'borderColor': 'rgb(0, 0, 255)',
                'backgroundColor': 'rgb(0, 255, 255)'
              }
            ]
          })));
    });

    test('should set the caretPadding based on a config setting', () {
      var chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'label': 'Dataset 1',
              'data': <dynamic>[10, 20, 30],
              'pointHoverBorderColor': 'rgb(255, 0, 0)',
              'pointHoverBackgroundColor': 'rgb(0, 255, 0)',
              'tooltipHidden': true
            },
            <String, dynamic>{
              'label': 'Dataset 2',
              'data': <dynamic>[40, 40, 40],
              'pointHoverBorderColor': 'rgb(0, 0, 255)',
              'pointHoverBackgroundColor': 'rgb(0, 255, 255)'
            }
          ],
          'labels': <dynamic>['Point 1', 'Point 2', 'Point 3']
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{'caretPadding': 10}
        }
      });

      // Trigger an event over top of the
      var meta0 = chart.getDatasetMeta(0);
      var point0 = meta0.data[1];

      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();

      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point0.$model!['x'],
        'clientY': rect.top + point0.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;

      expect(
          tooltip.$model,
          (objectContaining(<String, dynamic>{
            // Positioning
            'caretPadding': 10,
          })));
    });

    test('Should have dataPoints', () {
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
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{'mode': 'single'}
        }
      });

      // Trigger an event over top of the
      var pointIndex = 1;
      var datasetIndex = 0;
      var meta = chart.getDatasetMeta(datasetIndex);
      var point = meta.data[pointIndex];
      var node = chart.canvas!;
      var rect = node.getBoundingClientRect();
      var evt = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': true,
        'cancelable': true,
        'clientX': rect.left + point.$model!['x'],
        'clientY': rect.top + point.$model!['y']
      });

      // Manually trigger rather than having an async test
      node.dispatchEvent(evt);

      // Check and see if tooltip was displayed
      var tooltip = chart.tooltip!;

      expect(tooltip.$view is Map, true);
      expect(tooltip.$view!['dataPoints'] is List, true);
      expect(tooltip.$view!['dataPoints'].length, equals(1));
      expect(tooltip.$view!['dataPoints'][0]['index'], equals(pointIndex));
      expect(tooltip.$view!['dataPoints'][0]['datasetIndex'], equals(datasetIndex));
      expect(tooltip.$view!['dataPoints'][0]['xLabel'], equals(chart.data['labels'][pointIndex]));
      expect(tooltip.$view!['dataPoints'][0]['yLabel'],
          equals(chart.data['datasets'][datasetIndex]['data'][pointIndex]));
      expect(tooltip.$view!['dataPoints'][0]['x'], closeToPixel(point.$model!['x'] as num));
      expect(tooltip.$view!['dataPoints'][0]['y'], closeToPixel(point.$model!['y'] as num));
    });

    test('Should not update if active element has not changed', () {
      var chart = acquireChart(<String, dynamic>{
        'type': 'bar',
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
        },
        'options': <String, dynamic>{
          'tooltips': <String, dynamic>{
            'mode': 'single',
            'callbacks': <String, dynamic>{
              'title': () {
                return 'registering callback...';
              }
            }
          }
        }
      });

      // Trigger an event over top of the
      var meta = chart.getDatasetMeta(0);
      var firstPoint = meta.data[1];

      var node = chart.chart.canvas!;
      var rect = node.getBoundingClientRect();

      var firstEvent = createMouseEvent('mousemove', <String, dynamic>{
        'view': web.window,
        'bubbles': false,
        'cancelable': true,
        'clientX': rect.left + firstPoint.$model!['x'],
        'clientY': rect.top + firstPoint.$model!['y']
      });

      // PORT NOTE: `spyOn(tooltip, 'update')` replaces the method by a stub;
      // Dart cannot patch an instance method, so the chart tooltip is replaced
      // by an equivalent instance whose `update` only records its calls.
      var tooltip = _SpyTooltip(<String, dynamic>{
        '_chart': chart,
        '_chartInstance': chart,
        '_data': chart.data,
        '_options': chart.options['tooltips'],
      }, chart);
      tooltip.initialize();
      chart.tooltip = tooltip;

      /* Manually trigger rather than having an async test */

      // First dispatch change event, should update tooltip
      node.dispatchEvent(firstEvent);
      expect(
          tooltip.updateCalls,
          equals(<dynamic>[
            <dynamic>[true]
          ]));

      // Reset calls
      tooltip.updateCalls.clear();

      // Second dispatch change event (same event), should not update tooltip
      node.dispatchEvent(firstEvent);
      expect(tooltip.updateCalls, isEmpty);
    });
  });
}

/// PORT NOTE: Dart equivalent of the jasmine spy installed by
/// `spyOn(tooltip, 'update')` (a stub that records its calls).
class _SpyTooltip extends Tooltip {
  _SpyTooltip([super.configuration, super.chart]);

  final List<List<dynamic>> updateCalls = <List<dynamic>>[];

  @override
  Tooltip update([bool? changed]) {
    updateCalls.add(<dynamic>[changed]);
    return this;
  }
}

/// JS `jasmine.objectContaining(expected)`: the actual map has (at least)
/// every key of [expected] with an equal value.
Matcher objectContaining(Map<String, dynamic> expected) => _ObjectContaining(expected);

class _ObjectContaining extends Matcher {
  _ObjectContaining(this.expected);
  final Map<String, dynamic> expected;

  @override
  bool matches(Object? item, Map matchState) {
    if (item is! Map) return false;
    for (final key in expected.keys) {
      if (!item.containsKey(key)) {
        matchState['key'] = key;
        return false;
      }
      final m = equals(expected[key]);
      if (!m.matches(item[key], <dynamic, dynamic>{})) {
        matchState['key'] = key;
        return false;
      }
    }
    return true;
  }

  @override
  Description describe(Description description) =>
      description.add('an object containing ').addDescriptionOf(expected);

  @override
  Description describeMismatch(
          Object? item, Description mismatchDescription, Map matchState, bool verbose) =>
      mismatchDescription
          .add('key ${matchState['key']}: ')
          .addDescriptionOf(item is Map ? item[matchState['key']] : item);
}
