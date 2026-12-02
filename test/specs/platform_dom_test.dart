// Port of Chart.js 2.6.0 `test/specs/platform.dom.tests.js`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

/// PORT NOTE: replaces the jasmine `waitForResize(chart, callback)` helper
/// (which listens to the resizer iframe `resize`/`load` event then waits 50ms):
/// the resize notification goes through the iframe `resize` event and a
/// `requestAnimationFrame`, so an asynchronous wait is enough.
Future<void> waitForResize(Chart chart) =>
    Future<void>.delayed(const Duration(milliseconds: 300));

void main() {
  setUpChartTests();

  group('Platform.dom', () {
    group('context acquisition', () {
      const canvasId = 'chartjs-canvas';

      setUp(() {
        final canvas = web.document.createElement('canvas');
        canvas.setAttribute('id', canvasId);
        web.document.body!.appendChild(canvas);
      });

      tearDown(() {
        web.document.getElementById(canvasId)!.remove();
      });

      // see https://github.com/chartjs/Chart.js/issues/2807
      test('should gracefully handle invalid item', () {
        final chart = Chart('foobar');

        expect(chart, isNot(isValidChart()));

        chart.destroy();
      });

      test('should accept a DOM element id', () {
        final canvas = web.document.getElementById(canvasId) as web.HTMLCanvasElement;
        final chart = Chart(canvasId);

        expect(chart, isValidChart());
        expect(chart.canvas, same(canvas));
        expect(chart.ctx, same(canvas.getContext('2d')));

        chart.destroy();
      });

      test('should accept a canvas element', () {
        final canvas = web.document.getElementById(canvasId) as web.HTMLCanvasElement;
        final chart = Chart(canvas);

        expect(chart, isValidChart());
        expect(chart.canvas, same(canvas));
        expect(chart.ctx, same(canvas.getContext('2d')));

        chart.destroy();
      });

      test('should accept a canvas context2D', () {
        final canvas = web.document.getElementById(canvasId) as web.HTMLCanvasElement;
        final context = canvas.getContext('2d');
        final chart = Chart(context);

        expect(chart, isValidChart());
        expect(chart.canvas, same(canvas));
        expect(chart.ctx, same(context));

        chart.destroy();
      });

      test('should accept an array containing canvas', () {
        final canvas = web.document.getElementById(canvasId) as web.HTMLCanvasElement;
        final chart = Chart(<Object?>[canvas]);

        expect(chart, isValidChart());
        expect(chart.canvas, same(canvas));
        expect(chart.ctx, same(canvas.getContext('2d')));

        chart.destroy();
      });

      test('should accept a canvas from an iframe', () async {
        // PORT NOTE: the assertions run after awaiting the iframe `load` event
        // (instead of inside the JS `onload` callback, which runs outside of
        // the test zone and would swallow failures).
        final loaded = Completer<void>();
        final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement;
        iframe.onload = ((web.Event e) {
          loaded.complete();
        }).toJS;

        web.document.body!.appendChild(iframe);
        await loaded.future;

        final doc = iframe.contentDocument!;
        doc.body!.insertAdjacentHTML('beforeend', '<canvas id="chart"></canvas>'.toJS);
        final canvas = doc.getElementById('chart') as web.HTMLCanvasElement;
        final chart = Chart(canvas);

        expect(chart, isValidChart());
        expect(chart.canvas, same(canvas));
        expect(chart.ctx, same(canvas.getContext('2d')));

        chart.destroy();
        canvas.remove();
        iframe.remove();
      });
    });

    group('config.options.aspectRatio', () {
      test('should use default "global" aspect ratio for render and display sizes', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 620px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 620, 'dh': 310, 'rw': 620, 'rh': 310}));
      });

      test('should use default "chart" aspect ratio for render and display sizes', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'doughnut',
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 425px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 425, 'dh': 425, 'rw': 425, 'rh': 425}));
      });

      test('should use "user" aspect ratio for render and display sizes', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false, 'aspectRatio': 3},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 405px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 405, 'dh': 135, 'rw': 405, 'rh': 135}));
      });

      test('should not apply aspect ratio when height specified', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false, 'aspectRatio': 3},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 400px; height: 410px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 400, 'dh': 410, 'rw': 400, 'rh': 410}));
      });
    });

    group('config.options.responsive: false', () {
      test('should use default canvas size for render and display sizes', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': ''},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 300, 'dh': 150, 'rw': 300, 'rh': 150}));
      });

      test('should use canvas attributes for render and display sizes', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': '', 'width': 305, 'height': 245},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 305, 'dh': 245, 'rw': 305, 'rh': 245}));
      });

      test('should use canvas style for render and display sizes (if no attributes)', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 345px; height: 125px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 345, 'dh': 125, 'rw': 345, 'rh': 125}));
      });

      test('should use attributes for the render size and style for the display size', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 345px; height: 125px;', 'width': 165, 'height': 85},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 345, 'dh': 125, 'rw': 165, 'rh': 85}));
      });

      // https://github.com/chartjs/Chart.js/issues/3860
      test('should support decimal display width and/or height', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 345.42px; height: 125.42px;'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 345, 'dh': 125, 'rw': 345, 'rh': 125}));
      });
    });

    group('config.options.responsive: true (maintainAspectRatio: true)', () {
      test('should fill parent width and use aspect ratio to calculate height', () {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': true},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'style': 'width: 150px; height: 245px'},
          'wrapper': <String, dynamic>{'style': 'width: 300px; height: 350px'},
        });

        expect(chart, chartOfSize(<String, num>{'dw': 300, 'dh': 490, 'rw': 300, 'rh': 490}));
      });
    });

    group('controller.destroy', () {
      test('should reset context to default values', () {
        final chart = acquireChart(<String, dynamic>{});
        final context = chart.ctx! as JSObject;

        chart.destroy();

        // https://www.w3.org/TR/2dcontext/#conformance-requirements
        // PORT NOTE: `context[key]` is read with `dart:js_interop_unsafe`.
        <String, Object>{
          'fillStyle': '#000000',
          'font': '10px sans-serif',
          'lineJoin': 'miter',
          'lineCap': 'butt',
          'lineWidth': 1,
          'miterLimit': 10,
          'shadowBlur': 0,
          'shadowColor': 'rgba(0, 0, 0, 0)',
          'shadowOffsetX': 0,
          'shadowOffsetY': 0,
          'strokeStyle': '#000000',
          'textAlign': 'start',
          'textBaseline': 'alphabetic',
        }.forEach((key, value) {
          expect(context.getProperty<JSAny?>(key.toJS).dartify(), value, reason: key);
        });
      });

      test('should restore canvas initial values', () async {
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{'responsive': true, 'maintainAspectRatio': false},
        }, <String, dynamic>{
          'canvas': <String, dynamic>{'width': 180, 'style': 'width: 512px; height: 480px'},
          'wrapper': <String, dynamic>{'style': 'width: 450px; height: 450px; position: relative'},
        });

        final canvas = chart.canvas!;
        final wrapper = canvas.parentNode! as web.HTMLElement;
        wrapper.style.width = '475px';
        await waitForResize(chart);

        expect(chart, chartOfSize(<String, num>{'dw': 475, 'dh': 450, 'rw': 475, 'rh': 450}));

        chart.destroy();

        expect(canvas.getAttribute('width'), '180');
        expect(canvas.getAttribute('height'), null);
        expect(canvas.style.width, '512px');
        expect(canvas.style.height, '480px');
        expect(canvas.style.display, '');
      });
    });

    group('event handling', () {
      test('should notify plugins about events', () {
        ChartEvent? notifiedEvent;
        final plugin = <String, dynamic>{
          'afterEvent': (Object? chart, Object? e) {
            notifiedEvent = e as ChartEvent?;
          },
        };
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
          'plugins': <dynamic>[plugin],
        });

        final node = chart.canvas!;
        final rect = node.getBoundingClientRect();
        final clientX = (rect.left + rect.right) / 2;
        final clientY = (rect.top + rect.bottom) / 2;

        final evt = createMouseEvent('click', <String, dynamic>{
          'view': web.window,
          'bubbles': true,
          'cancelable': true,
          'clientX': clientX,
          'clientY': clientY,
        });

        // Manually trigger rather than having an async test
        node.dispatchEvent(evt);

        // Check that notifiedEvent is correct
        expect(notifiedEvent, isNot(null));
        expect(notifiedEvent!.native, same(evt));

        // Is type correctly translated
        expect(notifiedEvent!.type, evt.type);

        // Relative Position
        expect(notifiedEvent!.x, chart.width! / 2);
        expect(notifiedEvent!.y, chart.height! / 2);
      });
    });
  });
}
