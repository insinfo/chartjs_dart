// Port of Chart.js 2.6.0 `test/specs/core.datasetController.tests.js`.
//
// PORT NOTE: JS hooks the methods of the plain data array; in Dart only a
// [ChartDataList] used as `dataset['data']` notifies the controller, so the
// data arrays of these specs are `ChartDataList`s. `array._chartjs` defined
// <=> `ChartDataList.$listeners` is not empty.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `spyOn(controller, method)`: the spied methods are replaced (not
/// called through) and their calls are counted.
class _SpyLineController extends LineController {
  _SpyLineController(super.chart, super.datasetIndex);

  final Map<String, int> calls = <String, int>{};

  void _count(String method) => calls[method] = (calls[method] ?? 0) + 1;

  @override
  void onDataPush(List items) => _count('onDataPush');

  @override
  void onDataPop() => _count('onDataPop');

  @override
  void onDataShift() => _count('onDataShift');

  @override
  void onDataSplice(int start, int count, List items) => _count('onDataSplice');

  @override
  void onDataUnshift(List items) => _count('onDataUnshift');
}

void main() {
  setUpChartTests();

  group('Chart.DatasetController', () {
    test('should listen for dataset data insertions or removals', () {
      ensureChartInitialized();
      final original = Chart.controllers['line']!;
      Chart.controllers['line'] = _SpyLineController.new;
      addTearDown(() => Chart.controllers['line'] = original);

      final data = ChartDataList<dynamic>(<dynamic>[0, 1, 2, 3, 4, 5]);
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': data},
          ],
        },
      });

      final controller = chart.getDatasetMeta(0).controller as _SpyLineController;
      final methods = <String>[
        'onDataPush',
        'onDataPop',
        'onDataShift',
        'onDataSplice',
        'onDataUnshift',
      ];

      data.push(6, <dynamic>[7, 8]);
      data.push(9);
      data.pop();
      data.shift();
      data.shift();
      data.shift();
      data.splice(1, 4, <dynamic>[10, 11]);
      data.unshift(<dynamic>[12, 13, 14, 15]);
      data.unshift(<dynamic>[16, 17]);

      final expected = <int>[2, 1, 3, 1, 2];
      for (var index = 0; index < expected.length; index++) {
        expect(controller.calls[methods[index]] ?? 0, expected[index], reason: methods[index]);
      }
    });

    test('should synchronize metadata when data are inserted or removed', () {
      final data = ChartDataList<dynamic>(<dynamic>[0, 1, 2, 3, 4, 5]);
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': data},
          ],
        },
      });

      final meta = chart.getDatasetMeta(0);
      Element first, second, last;

      first = meta.data[0];
      last = meta.data[5];
      data.push(6, <dynamic>[7, 8]);
      data.push(9);
      expect(meta.data.length, 10);
      expect(meta.data[0], same(first));
      expect(meta.data[5], same(last));

      last = meta.data[9];
      data.pop();
      expect(meta.data.length, 9);
      expect(meta.data[0], same(first));
      expect(meta.data.indexOf(last), -1);

      last = meta.data[8];
      data.shift();
      data.shift();
      data.shift();
      expect(meta.data.length, 6);
      expect(meta.data.indexOf(first), -1);
      expect(meta.data[5], same(last));

      first = meta.data[0];
      second = meta.data[1];
      last = meta.data[5];
      data.splice(1, 4, <dynamic>[10, 11]);
      expect(meta.data.length, 4);
      expect(meta.data[0], same(first));
      expect(meta.data[3], same(last));
      expect(meta.data.indexOf(second), -1);

      data.unshift(<dynamic>[12, 13, 14, 15]);
      data.unshift(<dynamic>[16, 17]);
      expect(meta.data.length, 10);
      expect(meta.data[6], same(first));
      expect(meta.data[9], same(last));
    });

    test('should re-synchronize metadata when the data object reference changes', () {
      final data0 = ChartDataList<dynamic>(<dynamic>[0, 1, 2, 3, 4, 5]);
      final data1 = ChartDataList<dynamic>(<dynamic>[6, 7, 8]);
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': data0},
          ],
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.data.length, 6);

      ((chart.data['datasets'] as List)[0] as Map)['data'] = data1;
      chart.update();

      expect(meta.data.length, 3);

      data1.push(9, <dynamic>[10, 11]);
      expect(meta.data.length, 6);
    });

    test('should re-synchronize metadata when data are unusually altered', () {
      final data = ChartDataList<dynamic>(<dynamic>[0, 1, 2, 3, 4, 5]);
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': data},
          ],
        },
      });

      final meta = chart.getDatasetMeta(0);

      expect(meta.data.length, 6);

      data.length = 2;
      chart.update();

      expect(meta.data.length, 2);

      data.length = 42;
      chart.update();

      expect(meta.data.length, 42);
    });

    test('should cleanup attached properties when the reference changes or when the chart is destroyed', () {
      final data0 = ChartDataList<dynamic>(<dynamic>[0, 1, 2, 3, 4, 5]);
      final data1 = ChartDataList<dynamic>(<dynamic>[6, 7, 8]);
      final chart = acquireChart(<String, dynamic>{
        'type': 'line',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': data0},
          ],
        },
      });

      // PORT NOTE: `array._chartjs` / hooked `Array.prototype` methods ->
      // `ChartDataList.$listeners`.
      expect(data0.$listeners, isNotEmpty);
      expect(data1.$listeners, isEmpty);

      ((chart.data['datasets'] as List)[0] as Map)['data'] = data1;
      chart.update();

      expect(data0.$listeners, isEmpty);
      expect(data1.$listeners, isNotEmpty);

      chart.destroy();

      expect(data1.$listeners, isEmpty);
    });
  });
}
