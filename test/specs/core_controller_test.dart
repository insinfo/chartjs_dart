// Port of Chart.js 2.6.0 `test/specs/core.controller.tests.js`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

/// PORT NOTE: replaces the jasmine `waitForResize(chart, callback)` helper
/// (which listens to the resizer iframe `resize`/`load` event then waits 50ms):
/// the resize notification goes through the iframe `resize`/`load` event and a
/// `requestAnimationFrame`, so an asynchronous wait is enough.
Future<void> waitForResize(Chart chart) =>
    Future<void>.delayed(const Duration(milliseconds: 300));

web.HTMLElement _parentNode(Chart chart) => chart.canvas!.parentNode! as web.HTMLElement;

Map<String, num> _size(num dw, num dh, num rw, num rh) =>
    <String, num>{'dw': dw, 'dh': dh, 'rw': rw, 'rh': rh};

Map _map(Object? value) => value! as Map;

void main() {
  setUpChartTests();

  group('Chart', () {
    // https://github.com/chartjs/Chart.js/issues/2481
    // See global.deprecations.tests.js for backward compatibility
    test('should be defined and prototype of chart instances', () {
      final chart = acquireChart(<String, dynamic>{});
      // PORT NOTE: `Chart instanceof Object`, `chart.constructor` and
      // `Chart.prototype.isPrototypeOf(chart)` -> Dart runtime type checks.
      expect(chart.runtimeType, Chart);
      expect(chart, isA<Chart>());
    });

    group('config initialization', () {
      test('should create missing config.data properties', () {
        final chart = acquireChart(<String, dynamic>{});
        final data = chart.data;

        expect(data, isA<Map>());
        expect(data['labels'], isA<List>());
        expect((data['labels'] as List).length, 0);
        expect(data['datasets'], isA<List>());
        expect((data['datasets'] as List).length, 0);
      });

      test('should not alter config.data references', () {
        final ds0 = <String, dynamic>{
          'data': <dynamic>[10, 11, 12, 13]
        };
        final ds1 = <String, dynamic>{
          'data': <dynamic>[20, 21, 22, 23]
        };
        final datasets = <dynamic>[ds0, ds1];
        final labels = <dynamic>[0, 1, 2, 3];
        final data = <String, dynamic>{'labels': labels, 'datasets': datasets};

        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': data,
        });

        expect(chart.data, same(data));
        expect(chart.data['labels'], same(labels));
        expect(chart.data['datasets'], same(datasets));
        expect((chart.data['datasets'] as List)[0], same(ds0));
        expect((chart.data['datasets'] as List)[1], same(ds1));
        expect(_map((chart.data['datasets'] as List)[0])['data'], same(ds0['data']));
        expect(_map((chart.data['datasets'] as List)[1])['data'], same(ds1['data']));
      });

      test('should define chart.data as an alias for config.data', () {
        final config = <String, dynamic>{
          'data': <String, dynamic>{'labels': <dynamic>[], 'datasets': <dynamic>[]}
        };
        final chart = acquireChart(config);

        expect(chart.data, same(config['data']));

        chart.data = <String, dynamic>{
          'labels': <dynamic>[1, 2, 3],
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[4, 5, 6]
            }
          ],
        };

        expect(config['data'], same(chart.data));
        expect(_map(config['data'])['labels'], <dynamic>[1, 2, 3]);
        expect(_map((_map(config['data'])['datasets'] as List)[0])['data'], <dynamic>[4, 5, 6]);

        config['data'] = <String, dynamic>{
          'labels': <dynamic>[7, 8, 9],
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 11, 12]
            }
          ],
        };

        expect(chart.data, same(config['data']));
        expect(chart.data['labels'], <dynamic>[7, 8, 9]);
        expect(_map((chart.data['datasets'] as List)[0])['data'], <dynamic>[10, 11, 12]);
      });

      test('should initialize config with default options', () {
        void callback() {}

        final defaults = Chart.defaults;
        _map(defaults['global'])['responsiveAnimationDuration'] = 42;
        _map(_map(defaults['global'])['hover'])['onHover'] = callback;
        _map(_map(defaults['line'])['hover'])['mode'] = 'x-axis';
        _map(defaults['line'])['spanGaps'] = true;

        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
        });

        final options = chart.options;
        expect(options['defaultFontSize'], _map(defaults['global'])['defaultFontSize']);
        expect(options['showLines'], _map(defaults['line'])['showLines']);
        expect(options['spanGaps'], true);
        expect(options['responsiveAnimationDuration'], 42);
        expect(_map(options['hover'])['onHover'], same(callback));
        expect(_map(options['hover'])['mode'], 'x-axis');
      });

      test('should override default options', () {
        final defaults = Chart.defaults;
        _map(defaults['global'])['responsiveAnimationDuration'] = 42;
        _map(_map(defaults['line'])['hover'])['mode'] = 'x-axis';
        _map(defaults['line'])['spanGaps'] = true;

        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'options': <String, dynamic>{
            'responsiveAnimationDuration': 4242,
            'spanGaps': false,
            'hover': <String, dynamic>{
              'mode': 'dataset',
            },
            'title': <String, dynamic>{
              'position': 'bottom',
            },
          },
        });

        final options = chart.options;
        expect(options['responsiveAnimationDuration'], 4242);
        expect(options['spanGaps'], false);
        expect(_map(options['hover'])['mode'], 'dataset');
        expect(_map(options['title'])['position'], 'bottom');
      });

      test('should override axis positions that are incorrect', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'options': <String, dynamic>{
            'scales': <String, dynamic>{
              'xAxes': <dynamic>[
                <String, dynamic>{'position': 'left'}
              ],
              'yAxes': <dynamic>[
                <String, dynamic>{'position': 'bottom'}
              ],
            },
          },
        });

        final scaleOptions = _map(chart.options['scales']);
        expect(_map((scaleOptions['xAxes'] as List)[0])['position'], 'bottom');
        expect(_map((scaleOptions['yAxes'] as List)[0])['position'], 'left');
      });

      test('should throw an error if the chart type is incorrect', () {
        void createChart() {
          acquireChart(<String, dynamic>{
            'type': 'area',
            'data': <String, dynamic>{
              'datasets': <dynamic>[
                <String, dynamic>{
                  'label': 'first',
                  'data': <dynamic>[10, 20]
                }
              ],
              'labels': <dynamic>['0', '1'],
            },
            'options': <String, dynamic>{
              'scales': <String, dynamic>{
                'xAxes': <dynamic>[
                  <String, dynamic>{'position': 'left'}
                ],
                'yAxes': <dynamic>[
                  <String, dynamic>{'position': 'bottom'}
                ],
              },
            },
          });
        }

        // PORT NOTE: JS `new Error(msg)` -> Dart `ArgumentError` with the same message.
        expect(
            createChart,
            throwsA(isA<ArgumentError>()
                .having((e) => e.message, 'message', '"area" is not a chart type.')));
      });
    });

    group('config.options.responsive: false', () {
      test('should not inject the resizer element', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        });

        final wrapper = chart.canvas!.parentNode!;
        expect(wrapper.childNodes.length, 1);
        expect((wrapper.firstChild! as web.Element).tagName, 'CANVAS');
      });
    });

    group('config.options.responsive: true (maintainAspectRatio: false)', () {
      test('should fill parent width and height', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 150px; height: 245px'},
          'wrapper': <String, dynamic>{'style': 'width: 300px; height: 350px'},
        });

        expect(chart, chartOfSize(_size(300, 350, 300, 350)));
      });

      test('should resize the canvas when parent width changes', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'width: 300px; height: 350px; position: relative'},
        });

        expect(chart, chartOfSize(_size(300, 350, 300, 350)));

        final wrapper = _parentNode(chart);
        wrapper.style.width = '455px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(455, 350, 455, 350)));

        wrapper.style.width = '150px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(150, 350, 150, 350)));
      });

      test('should resize the canvas when parent height changes', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'width: 300px; height: 350px; position: relative'},
        });

        expect(chart, chartOfSize(_size(300, 350, 300, 350)));

        final wrapper = _parentNode(chart);
        wrapper.style.height = '455px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(300, 455, 300, 455)));

        wrapper.style.height = '150px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(300, 150, 300, 150)));
      });

      test('should not include parent padding when resizing the canvas', () async {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'padding: 50px; width: 320px; height: 350px; position: relative'},
        });

        expect(chart, chartOfSize(_size(320, 350, 320, 350)));

        final wrapper = _parentNode(chart);
        wrapper.style.height = '355px';
        wrapper.style.width = '455px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(455, 355, 455, 355)));
      });

      test('should resize the canvas when the canvas display style changes from "none" to "block"', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'display: none;'},
          'wrapper': <String, dynamic>{'style': 'width: 320px; height: 350px'},
        });

        final canvas = chart.canvas!;
        canvas.style.display = 'block';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(320, 350, 320, 350)));
      });

      test('should resize the canvas when the wrapper display style changes from "none" to "block"', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'display: none; width: 460px; height: 380px'},
        });

        final wrapper = _parentNode(chart);
        wrapper.style.display = 'block';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(460, 380, 460, 380)));
      });

      // https://github.com/chartjs/Chart.js/issues/3521
      test('should resize the canvas after the wrapper has been re-attached to the DOM', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'width: 320px; height: 350px'},
        });

        expect(chart, chartOfSize(_size(320, 350, 320, 350)));

        final wrapper = _parentNode(chart);
        final parent = wrapper.parentNode!;
        parent.removeChild(wrapper);
        parent.appendChild(wrapper);
        wrapper.style.height = '355px';

        await waitForResize(chart);
        expect(chart, chartOfSize(_size(320, 355, 320, 355)));

        parent.removeChild(wrapper);
        wrapper.style.width = '455px';
        parent.appendChild(wrapper);

        await waitForResize(chart);
        expect(chart, chartOfSize(_size(455, 355, 455, 355)));
      });
    });

    group('config.options.responsive: true (maintainAspectRatio: true)', () {
      test('should resize the canvas with correct aspect ratio when parent width changes', () async {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line', // AR == 2
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': true},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'width: 300px; height: 350px; position: relative'},
        });

        expect(chart, chartOfSize(_size(300, 150, 300, 150)));

        final wrapper = _parentNode(chart);
        wrapper.style.width = '450px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(450, 225, 450, 225)));

        wrapper.style.width = '150px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(150, 75, 150, 75)));
      });

      test('should not resize the canvas when parent height changes', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': true},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
          'wrapper': <String, dynamic>{'style': 'width: 320px; height: 350px; position: relative'},
        });

        expect(chart, chartOfSize(_size(320, 160, 320, 160)));

        final wrapper = _parentNode(chart);
        wrapper.style.height = '455px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(320, 160, 320, 160)));

        wrapper.style.height = '150px';
        await waitForResize(chart);
        expect(chart, chartOfSize(_size(320, 160, 320, 160)));
      });
    });

    group('Retina scale (a.k.a. device pixel ratio)', () {
      late JSAny? devicePixelRatio;
      final window = web.window as JSObject;

      setUp(() {
        devicePixelRatio = window['devicePixelRatio'];
        window['devicePixelRatio'] = 3.toJS;
      });

      tearDown(() {
        window['devicePixelRatio'] = devicePixelRatio;
      });

      // see https://github.com/chartjs/Chart.js/issues/3575
      test('should scale the render size but not the "implicit" display size', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'width': 320, 'height': 240},
        });

        expect(chart, chartOfSize(_size(320, 240, 960, 720)));
      });

      test('should scale the render size but not the "explicit" display size', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 320px; height: 240px'},
        });

        expect(chart, chartOfSize(_size(320, 240, 960, 720)));
      });
    });

    group('controller.destroy', () {
      test('should remove the resizer element when responsive: true', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true},
        });

        final wrapper = chart.canvas!.parentNode!;
        final resizer = wrapper.firstChild! as web.Element;

        expect(wrapper.childNodes.length, 2);
        expect(resizer.tagName, 'IFRAME');

        chart.destroy();

        expect(wrapper.childNodes.length, 1);
        expect((wrapper.firstChild! as web.Element).tagName, 'CANVAS');
      });
    });

    group('controller.reset', () {
      test('should reset the chart elements', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 0]
              }
            ],
          },
          'options': <String, dynamic>{'responsive': true},
        });

        final meta = chart.getDatasetMeta(0);

        // Verify that points are at their initial correct location,
        // then we will reset and see that they moved
        expect(meta.data[0].$model!['y'], 333);
        expect(meta.data[1].$model!['y'], 183);
        expect(meta.data[2].$model!['y'], 32);
        expect(meta.data[3].$model!['y'], 484);

        chart.reset();

        // For a line chart, the animation state is the bottom
        expect(meta.data[0].$model!['y'], 484);
        expect(meta.data[1].$model!['y'], 484);
        expect(meta.data[2].$model!['y'], 484);
        expect(meta.data[3].$model!['y'], 484);
      });
    });

    group('config update', () {
      test('should update scales options', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100]
              }
            ],
          },
          'options': <String, dynamic>{'responsive': true},
        });

        final yAxis0 = _map((_map(chart.options['scales'])['yAxes'] as List)[0]);
        _map(yAxis0['ticks'])['min'] = 0;
        _map(yAxis0['ticks'])['max'] = 10;
        chart.update();

        final yScale = chart.scales['y-axis-0']!;
        expect(_map(yScale.options['ticks'])['min'], 0);
        expect(_map(yScale.options['ticks'])['max'], 10);
      });

      test('should update tooltip options', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100]
              }
            ],
          },
          'options': <String, dynamic>{'responsive': true},
        });

        final newTooltipConfig = <String, dynamic>{
          'mode': 'dataset',
          'intersect': false,
        };
        chart.options['tooltips'] = newTooltipConfig;

        chart.update();
        // PORT NOTE: `jasmine.objectContaining(newTooltipConfig)`.
        final tooltipOptions = chart.tooltip!.$options!;
        newTooltipConfig.forEach((key, value) {
          expect(tooltipOptions[key], value, reason: key);
        });
      });
    });

    group('plugin.extensions', () {
      test('should notify plugin in correct order', () async {
        final plugin = <String, dynamic>{};
        final sequence = <String>[];
        final hooks = <String, List<String>>{
          'init': <String>['beforeInit', 'afterInit'],
          'update': <String>[
            'beforeUpdate',
            'beforeLayout',
            'afterLayout',
            'beforeDatasetsUpdate',
            'beforeDatasetUpdate',
            'afterDatasetUpdate',
            'afterDatasetsUpdate',
            'afterUpdate',
          ],
          'render': <String>[
            'beforeRender',
            'beforeDraw',
            'beforeDatasetsDraw',
            'beforeDatasetDraw',
            'afterDatasetDraw',
            'afterDatasetsDraw',
            'afterDraw',
            'afterRender',
          ],
          'resize': <String>['resize'],
          'destroy': <String>['destroy'],
        };

        hooks.forEach((group, names) {
          for (final name in names) {
            plugin[name] = () {
              sequence.add(name);
            };
          }
        });

        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[<String, dynamic>{}]
          },
          'plugins': <dynamic>[plugin],
          'options': <String, dynamic>{'responsive': true},
        }, <String, dynamic>{
          'wrapper': <String, dynamic>{'style': 'width: 300px'},
        });

        _parentNode(chart).style.width = '400px';
        await waitForResize(chart);
        chart.destroy();

        expect(
            sequence,
            <String>[
              ...hooks['init']!,
              ...hooks['update']!,
              ...hooks['render']!,
              ...hooks['resize']!,
              ...hooks['update']!,
              ...hooks['render']!,
              ...hooks['destroy']!,
            ]);
      });

      test('should not notify before/afterDatasetDraw if dataset is hidden', () {
        final sequence = <String>[];
        final plugin = <String, dynamic>{
          'beforeDatasetDraw': (Object? chart, Object? args) {
            sequence.add('before-${_map(args)['index']}');
          },
          'afterDatasetDraw': (Object? chart, Object? args) {
            sequence.add('after-${_map(args)['index']}');
          },
        };

        acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{},
              <String, dynamic>{'hidden': true},
              <String, dynamic>{},
            ]
          },
          'plugins': <dynamic>[plugin],
        });

        expect(sequence, <String>['before-2', 'after-2', 'before-0', 'after-0']);
      });
    });
  });
}
