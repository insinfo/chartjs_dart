// Port of Chart.js 2.6.0 `test/specs/global.deprecations.tests.js`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/layout_service.dart' as layoutService;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';

/// PORT NOTE: `Chart.PluginBase.extend` (prototype inheritance) is Dart
/// subclassing.
class _ExtendedPlugin extends PluginBase {
  _ExtendedPlugin() : super(id: 'extended');
}

/// PORT NOTE: a layout box placed in the chart area; the layout service calls
/// its `update` exactly once per `layoutService.update()` call (step 9).
/// Used to observe `layoutService.update()` (see 'IPlugin.afterScaleUpdate').
class _LayoutUpdateProbe implements LayoutItem {
  _LayoutUpdateProbe(this.onUpdate);

  final void Function() onUpdate;

  @override
  String? position = 'chartArea';
  @override
  num? weight;
  @override
  bool? fullWidth;
  @override
  double left = 0;
  @override
  double top = 0;
  @override
  double right = 0;
  @override
  double bottom = 0;
  @override
  double width = 0;
  @override
  double height = 0;

  @override
  bool isHorizontal() => false;

  @override
  Map<String, dynamic>? update(num maxWidth, num maxHeight, [Map<String, dynamic>? margins]) {
    onUpdate();
    return <String, dynamic>{'width': 0, 'height': 0};
  }

  @override
  Map<String, dynamic>? getPadding() => null;

  @override
  void draw([Map<String, dynamic>? chartArea]) {}
}

void main() {
  setUpChartTests();

  group('Deprecations', () {
    group('Version 2.6.0', () {
      // https://github.com/chartjs/Chart.js/issues/2481
      group('Chart.Controller', () {
        test('should be defined and an alias of Chart', () {
          expect(Controller, isNotNull);
          expect(Controller, equals(Chart));
        });
        test('should be prototype of chart instances', () {
          final chart = acquireChart(<String, dynamic>{});
          expect(chart.runtimeType, equals(Controller));
          // ignore: unnecessary_type_check
          expect(chart is Controller, isTrue);
          // PORT: `Chart.Controller.prototype.isPrototypeOf(chart)` -> `is` check.
          expect(chart, isA<Controller>());
        });
      });

      group('chart.chart', () {
        test('should be defined and an alias of chart', () {
          final chart = acquireChart(<String, dynamic>{});
          final proxy = chart.chart;
          expect(proxy, isNotNull);
          expect(identical(proxy, chart), isTrue);
        });
        test('should defined previously existing properties', () {
          final chart = acquireChart(<String, dynamic>{}, <String, dynamic>{
            'canvas': <String, dynamic>{
              'style': 'width: 140px; height: 320px',
            },
          });

          final proxy = chart.chart;
          expect(proxy.config, isA<Map>());
          expect(proxy.controller, isA<Controller>());
          expect((proxy.canvas! as JSObject).instanceOfString('HTMLCanvasElement'), isTrue);
          expect((proxy.ctx! as JSObject).instanceOfString('CanvasRenderingContext2D'), isTrue);
          final dpr = web.window.devicePixelRatio;
          expect(proxy.currentDevicePixelRatio, dpr != 0 ? dpr : 1);
          expect(proxy.aspectRatio, 140 / 320);
          expect(proxy.height, 320);
          expect(proxy.width, 140);
        });
      });

      group('Chart.Animation.animationObject', () {
        test('should be defined and an alias of Chart.Animation', () async {
          Animation? animation;

          acquireChart(<String, dynamic>{
            'options': <String, dynamic>{
              'animation': <String, dynamic>{
                'duration': 50,
                'onComplete': (dynamic arg) {
                  animation = arg as Animation;
                },
              },
            },
          });

          await Future<void>.delayed(const Duration(milliseconds: 200));
          expect(animation, isNotNull);
          expect(animation!.animationObject, isNotNull);
          expect(identical(animation!.animationObject, animation), isTrue);
        });
      });

      group('Chart.Animation.chartInstance', () {
        test('should be defined and an alias of Chart.Animation.chart', () async {
          Animation? animation;
          final chart = acquireChart(<String, dynamic>{
            'options': <String, dynamic>{
              'animation': <String, dynamic>{
                'duration': 50,
                'onComplete': (dynamic arg) {
                  animation = arg as Animation;
                },
              },
            },
          });

          await Future<void>.delayed(const Duration(milliseconds: 200));
          expect(animation, isNotNull);
          expect(animation!.chartInstance, isNotNull);
          expect(identical(animation!.chartInstance, chart), isTrue);
        });
      });

      group('Chart.elements.Line: fill option', () {
        test('should decode "zero", "top" and "bottom" as "origin", "start" and "end"', () {
          final chart = acquireChart(<String, dynamic>{
            'type': 'line',
            'data': <String, dynamic>{
              'datasets': <dynamic>[
                <String, dynamic>{'fill': 'zero'},
                <String, dynamic>{'fill': 'bottom'},
                <String, dynamic>{'fill': 'top'},
              ],
            },
          });

          final expecteds = ['origin', 'start', 'end'];
          for (var index = 0; index < expecteds.length; index++) {
            final meta = chart.getDatasetMeta(index);
            expect(meta.$filler, isNotNull);
            expect(meta.$filler!['fill'], expecteds[index]);
          }
        });
      });
    });

    group('Version 2.5.0', () {
      group('Chart.PluginBase', () {
        test('should exist and extendable', () {
          expect(PluginBase, isNotNull);
          // PORT: `Chart.PluginBase.extend` -> Dart subclass.
          expect(_ExtendedPlugin(), isA<PluginBase>());
          expect(_ExtendedPlugin(), isA<ChartPlugin>());
        });
      });

      group('IPlugin.afterScaleUpdate', () {
        test('should be called after the chart as been layed out', () {
          final sequence = <String>[];
          final plugin = <String, dynamic>{};
          final hooks = <String>[
            'beforeLayout',
            'afterScaleUpdate',
            'afterLayout',
          ];

          // PORT: JS overrides `Chart.layoutService.update` to record
          // 'layoutUpdate'; Dart top-level functions cannot be replaced, so a
          // chart-area probe box (added in `beforeInit`) records each
          // `layoutService.update()` call instead.
          plugin['beforeInit'] = (Chart chart) {
            layoutService.addBox(chart, _LayoutUpdateProbe(() => sequence.add('layoutUpdate')));
          };

          for (final name in hooks) {
            plugin[name] = () {
              sequence.add(name);
            };
          }

          acquireChart(<String, dynamic>{
            'plugins': <dynamic>[plugin],
          });
          expect(
              sequence,
              equals(<String>[
                'beforeLayout',
                'layoutUpdate',
                'afterScaleUpdate',
                'afterLayout',
              ]));
        });
      });
    });

    group('Version 2.1.5', () {
      // https://github.com/chartjs/Chart.js/pull/2752
      group('Chart.pluginService', () {
        test('should be defined and an alias of Chart.plugins', () {
          expect(Chart.pluginService, isNotNull);
          expect(identical(Chart.pluginService, Chart.plugins), isTrue);
        });
      });
    });
  });
}
