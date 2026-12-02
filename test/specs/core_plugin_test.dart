// Port of Chart.js 2.6.0 `test/specs/core.plugin.tests.js`.
//
// PORT NOTE: JS plugins are plain objects; here they are `Map`s (supported
// by `PluginService` exactly like JS objects). `spyOn(plugin, 'hook')`
// replaces `plugin['hook']` with a recording closure ([_Spy]).
// `Chart.plugins.notify(chart, hook, 42)` (JS `[chart].concat(args)`) is
// `notify(chart, hook, [42])`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// A jasmine-like spy for a plugin hook.
class _Spy {
  _Spy([this.through]);

  /// `and.callThrough()` target.
  final Function? through;

  final List<List<Object?>> calls = <List<Object?>>[];

  /// The hook function (accepts any number of arguments, like a JS function).
  Function get fn => ([Object? a, Object? b, Object? c, Object? d, Object? e, Object? f]) {
        final args = <Object?>[a, b, c, d, e, f];
        // Arguments actually passed: jsCall passes all of them (+ `this`).
        calls.add(args);
        return through == null ? null : Function.apply(through!, const <Object?>[]);
      };

  int get count => calls.length;
  bool get called => calls.isNotEmpty;
  List<Object?> argsFor(int i) => calls[i];
}

_Spy _spyOn(Map plugin, String hook, {bool callThrough = false}) {
  final spy = _Spy(callThrough ? plugin[hook] as Function : null);
  plugin[hook] = spy.fn;
  return spy;
}

Map<String, dynamic> _plugin([Map<String, dynamic>? props]) =>
    <String, dynamic>{...?props};

void main() {
  setUpChartTests();

  group('Chart.plugins', () {
    late List<Object> savedPlugins;

    setUp(() {
      ensureChartInitialized();
      savedPlugins = Chart.plugins.getAll();
      Chart.plugins.clear();
    });

    tearDown(() {
      Chart.plugins.clear();
      Chart.plugins.register(savedPlugins);
    });

    group('Chart.plugins.register', () {
      test('should register a plugin', () {
        Chart.plugins.register(_plugin());
        expect(Chart.plugins.count(), 1);
        Chart.plugins.register(_plugin());
        expect(Chart.plugins.count(), 2);
      });

      test('should register an array of plugins', () {
        Chart.plugins.register(<Object>[_plugin(), _plugin(), _plugin()]);
        expect(Chart.plugins.count(), 3);
      });

      test('should succeed to register an already registered plugin', () {
        final plugin = _plugin();
        Chart.plugins.register(plugin);
        expect(Chart.plugins.count(), 1);
        Chart.plugins.register(plugin);
        expect(Chart.plugins.count(), 1);
        Chart.plugins.register(<Object>[_plugin(), plugin, plugin]);
        expect(Chart.plugins.count(), 2);
      });
    });

    group('Chart.plugins.unregister', () {
      test('should unregister a plugin', () {
        final plugin = _plugin();
        Chart.plugins.register(plugin);
        expect(Chart.plugins.count(), 1);
        Chart.plugins.unregister(plugin);
        expect(Chart.plugins.count(), 0);
      });

      test('should unregister an array of plugins', () {
        final plugins = <Object>[_plugin(), _plugin(), _plugin()];
        Chart.plugins.register(plugins);
        expect(Chart.plugins.count(), 3);
        Chart.plugins.unregister(plugins.sublist(0, 2));
        expect(Chart.plugins.count(), 1);
      });

      test('should succeed to unregister a plugin not registered', () {
        final plugin = _plugin();
        Chart.plugins.register(plugin);
        expect(Chart.plugins.count(), 1);
        Chart.plugins.unregister(_plugin());
        expect(Chart.plugins.count(), 1);
        Chart.plugins.unregister(<Object>[_plugin(), plugin]);
        expect(Chart.plugins.count(), 0);
      });
    });

    group('Chart.plugins.notify', () {
      test('should call inline plugins with arguments', () {
        final plugin = _plugin(<String, dynamic>{'hook': () {}});
        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[plugin],
        });

        final spy = _spyOn(plugin, 'hook');

        Chart.plugins.notify(chart, 'hook', <Object?>[42]);
        expect(spy.count, 1);
        expect(spy.calls.first[0], same(chart));
        expect(spy.calls.first[1], 42);
        expect(spy.calls.first[2], equals(<String, dynamic>{}));
      });

      test('should call global plugins with arguments', () {
        final plugin = _plugin(<String, dynamic>{'hook': () {}});
        final chart = acquireChart(<String, dynamic>{});

        final spy = _spyOn(plugin, 'hook');

        Chart.plugins.register(plugin);
        Chart.plugins.notify(chart, 'hook', <Object?>[42]);
        expect(spy.count, 1);
        expect(spy.calls.first[0], same(chart));
        expect(spy.calls.first[1], 42);
        expect(spy.calls.first[2], equals(<String, dynamic>{}));
      });

      test('should call plugin only once even if registered multiple times', () {
        final plugin = _plugin(<String, dynamic>{'hook': () {}});
        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[plugin, plugin],
        });

        final spy = _spyOn(plugin, 'hook');

        Chart.plugins.register(<Object>[plugin, plugin]);
        Chart.plugins.notify(chart, 'hook');
        expect(spy.count, 1);
      });

      test('should call plugins in the correct order (global first)', () {
        final results = <int>[];
        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[
            _plugin(<String, dynamic>{'hook': () => results.add(1)}),
            _plugin(<String, dynamic>{'hook': () => results.add(2)}),
            _plugin(<String, dynamic>{'hook': () => results.add(3)}),
          ],
        });

        Chart.plugins.register(<Object>[
          _plugin(<String, dynamic>{'hook': () => results.add(4)}),
          _plugin(<String, dynamic>{'hook': () => results.add(5)}),
          _plugin(<String, dynamic>{'hook': () => results.add(6)}),
        ]);

        final ret = Chart.plugins.notify(chart, 'hook');
        expect(ret, isTrue);
        expect(results, <int>[4, 5, 6, 1, 2, 3]);
      });

      test('should return TRUE if no plugin explicitly returns FALSE', () {
        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[
            _plugin(<String, dynamic>{'hook': () {}}),
            _plugin(<String, dynamic>{'hook': () => null}),
            _plugin(<String, dynamic>{'hook': () => 0}),
            _plugin(<String, dynamic>{'hook': () => true}),
            _plugin(<String, dynamic>{'hook': () => 1}),
          ],
        });

        final plugins = chart.config['plugins'] as List;
        final spies = <_Spy>[
          for (final plugin in plugins) _spyOn(plugin as Map, 'hook', callThrough: true),
        ];

        final ret = Chart.plugins.notify(chart, 'hook');
        expect(ret, isTrue);
        for (final spy in spies) {
          expect(spy.called, isTrue);
        }
      });

      test('should return FALSE if any plugin explicitly returns FALSE', () {
        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[
            _plugin(<String, dynamic>{'hook': () {}}),
            _plugin(<String, dynamic>{'hook': () => null}),
            _plugin(<String, dynamic>{'hook': () => false}),
            _plugin(<String, dynamic>{'hook': () => 42}),
            _plugin(<String, dynamic>{'hook': () => 'bar'}),
          ],
        });

        final plugins = chart.config['plugins'] as List;
        final spies = <_Spy>[
          for (final plugin in plugins) _spyOn(plugin as Map, 'hook', callThrough: true),
        ];

        final ret = Chart.plugins.notify(chart, 'hook');
        expect(ret, isFalse);
        expect(spies[0].called, isTrue);
        expect(spies[1].called, isTrue);
        expect(spies[2].called, isTrue);
        expect(spies[3].called, isFalse);
        expect(spies[4].called, isFalse);
      });
    });

    group('config.options.plugins', () {
      test('should call plugins with options at last argument', () {
        final plugin = _plugin(<String, dynamic>{'id': 'foo', 'hook': () {}});
        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'foo': <String, dynamic>{'a': '123'},
            },
          },
        });

        final spy = _spyOn(plugin, 'hook');

        Chart.plugins.register(plugin);
        Chart.plugins.notify(chart, 'hook');
        Chart.plugins.notify(chart, 'hook', <Object?>['bla']);
        Chart.plugins.notify(chart, 'hook', <Object?>['bla', 42]);

        expect(spy.count, 3);
        expect(spy.argsFor(0)[1], equals(<String, dynamic>{'a': '123'}));
        expect(spy.argsFor(1)[2], equals(<String, dynamic>{'a': '123'}));
        expect(spy.argsFor(2)[3], equals(<String, dynamic>{'a': '123'}));
      });

      test('should call plugins with options associated to their identifier', () {
        final plugins = <String, Map<String, dynamic>>{
          'a': _plugin(<String, dynamic>{'id': 'a', 'hook': () {}}),
          'b': _plugin(<String, dynamic>{'id': 'b', 'hook': () {}}),
          'c': _plugin(<String, dynamic>{'id': 'c', 'hook': () {}}),
        };

        Chart.plugins.register(plugins['a']!);

        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[plugins['b'], plugins['c']],
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'a': <String, dynamic>{'a': '123'},
              'b': <String, dynamic>{'b': '456'},
              'c': <String, dynamic>{'c': '789'},
            },
          },
        });

        final a = _spyOn(plugins['a']!, 'hook');
        final b = _spyOn(plugins['b']!, 'hook');
        final c = _spyOn(plugins['c']!, 'hook');

        Chart.plugins.notify(chart, 'hook');

        expect(a.called, isTrue);
        expect(b.called, isTrue);
        expect(c.called, isTrue);
        expect(a.calls.first[1], equals(<String, dynamic>{'a': '123'}));
        expect(b.calls.first[1], equals(<String, dynamic>{'b': '456'}));
        expect(c.calls.first[1], equals(<String, dynamic>{'c': '789'}));
      });

      test('should not called plugins when config.options.plugins.{id} is FALSE', () {
        final plugins = <String, Map<String, dynamic>>{
          'a': _plugin(<String, dynamic>{'id': 'a', 'hook': () {}}),
          'b': _plugin(<String, dynamic>{'id': 'b', 'hook': () {}}),
          'c': _plugin(<String, dynamic>{'id': 'c', 'hook': () {}}),
        };

        Chart.plugins.register(plugins['a']!);

        final chart = acquireChart(<String, dynamic>{
          'plugins': <dynamic>[plugins['b'], plugins['c']],
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'a': false,
              'b': false,
            },
          },
        });

        final a = _spyOn(plugins['a']!, 'hook');
        final b = _spyOn(plugins['b']!, 'hook');
        final c = _spyOn(plugins['c']!, 'hook');

        Chart.plugins.notify(chart, 'hook');

        expect(a.called, isFalse);
        expect(b.called, isFalse);
        expect(c.called, isTrue);
      });

      test('should call plugins with default options when plugin options is TRUE', () {
        final plugin = _plugin(<String, dynamic>{'id': 'a', 'hook': () {}});

        ((Chart.defaults['global'] as Map)['plugins'] as Map)['a'] = <String, dynamic>{'a': 42};
        Chart.plugins.register(plugin);

        final chart = acquireChart(<String, dynamic>{
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'a': true,
            },
          },
        });

        final spy = _spyOn(plugin, 'hook');

        Chart.plugins.notify(chart, 'hook');

        expect(spy.called, isTrue);
        expect(spy.calls.first[1], equals(<String, dynamic>{'a': 42}));
      });

      test('should call plugins with default options if plugin config options is undefined', () {
        final plugin = _plugin(<String, dynamic>{'id': 'a', 'hook': () {}});

        ((Chart.defaults['global'] as Map)['plugins'] as Map)['a'] = <String, dynamic>{'a': 'foobar'};
        Chart.plugins.register(plugin);
        final spy = _spyOn(plugin, 'hook');

        final chart = acquireChart();

        Chart.plugins.notify(chart, 'hook');

        expect(spy.called, isTrue);
        expect(spy.calls.first[1], equals(<String, dynamic>{'a': 'foobar'}));
      });
    });
  });
}
