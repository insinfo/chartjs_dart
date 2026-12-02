@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

void main() {
  setUpChartTests();

  group('movingAverage()', () {
    test('matches the Excel "Moving Average" trendline', () {
      // The example of chartjs/Chart.js#11314 (period 3).
      final data = <dynamic>[10, 29, 44, 60, 63, 88, 76, 120, 115, 122, 119, 172, 190, 156, 212, 211, 220, 260, 282, 265];
      final expected = <double?>[
        null, null, 27.67, 44.33, 55.67, 70.33, 75.67, 94.67, 103.67, 119.00, //
        118.67, 137.67, 160.33, 172.67, 186.00, 193.00, 214.33, 230.33, 254.00, 269.00,
      ];
      final result = movingAverage(data, 3);
      expect(result.length, expected.length);
      for (var i = 0; i < expected.length; ++i) {
        if (expected[i] == null) {
          expect(result[i], isNull);
        } else {
          expect(result[i], closeTo(expected[i]!, 0.005), reason: 'index $i');
        }
      }
    });

    test('keeps x of point data and skips missing values', () {
      final result = movingAverage(<dynamic>[
        <String, dynamic>{'x': 1, 'y': 2},
        <String, dynamic>{'x': 2, 'y': null},
        <String, dynamic>{'x': 3, 'y': 6},
        <String, dynamic>{'x': 4, 'y': null},
        <String, dynamic>{'x': 5, 'y': null},
      ], 2);
      expect(result, <dynamic>[
        <String, dynamic>{'x': 1, 'y': null},
        <String, dynamic>{'x': 2, 'y': 2.0},
        <String, dynamic>{'x': 3, 'y': 6.0},
        <String, dynamic>{'x': 4, 'y': 6.0},
        <String, dynamic>{'x': 5, 'y': null},
      ]);
    });

    test('rejects periods smaller than 1', () {
      expect(() => movingAverage(<dynamic>[1, 2], 0), throwsArgumentError);
    });
  });

  group('movingAverage plugin', () {
    Map<String, dynamic> config(Object? option, {String type = 'bar'}) => <String, dynamic>{
          'type': type,
          'data': <String, dynamic>{
            'labels': <dynamic>['a', 'b', 'c', 'd', 'e'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'label': 'Cases',
                'data': <dynamic>[10, 20, 30, 40, 50],
                'backgroundColor': <dynamic>['#ff0000', '#00ff00'],
                'movingAverage': option,
              },
              <String, dynamic>{
                'label': 'Other',
                'data': <dynamic>[1, 2, 3, 4, 5],
              },
            ],
          },
        };

    test('adds a line dataset after its source', () {
      final chart = acquireChart(config(2));
      final datasets = chart.data['datasets'] as List;
      expect(datasets.length, 3);
      expect(datasets[0]['label'], 'Cases');
      expect(datasets[2]['label'], 'Other');
      final derived = datasets[1] as Map;
      expect(isMovingAverageDataset(derived), isTrue);
      expect(isMovingAverageDataset(datasets[0]), isFalse);
      expect(derived['type'], 'line');
      expect(derived['label'], '2 per. Mov. Avg. (Cases)');
      expect(derived['borderColor'], '#ff0000');
      expect(derived['data'], <dynamic>[null, 15.0, 25.0, 35.0, 45.0]);

      final meta = chart.getDatasetMeta(1);
      expect(meta.type, 'line');
      expect(meta.data.length, 5);
      expect(meta.dataset, isA<Line>());
    });

    test('accepts dataset options and several trendlines', () {
      final chart = acquireChart(config(<dynamic>[
        <String, dynamic>{'period': 2, 'label': 'MA2', 'borderColor': 'blue', 'borderDash': <dynamic>[4, 2]},
        3,
      ]));
      final datasets = chart.data['datasets'] as List;
      expect(datasets.map((d) => d['label']), ['Cases', 'MA2', '3 per. Mov. Avg. (Cases)', 'Other']);
      expect(datasets[1]['borderColor'], 'blue');
      expect(datasets[1]['borderDash'], <dynamic>[4, 2]);
      expect(datasets[1]['backgroundColor'], 'blue');
      expect(datasets[2]['data'], <dynamic>[null, null, 20.0, 30.0, 40.0]);
    });

    test('is recomputed on update and removed with the option', () {
      final chart = acquireChart(config(2));
      final datasets = chart.data['datasets'] as List;
      final derived = datasets[1];

      (datasets[0]['data'] as List).add(60);
      (chart.data['labels'] as List).add('f');
      chart.update();
      expect(identical(datasets[1], derived), isTrue);
      expect(datasets[1]['data'], <dynamic>[null, 15.0, 25.0, 35.0, 45.0, 55.0]);
      expect(chart.getDatasetMeta(1).data.length, 6);

      datasets[0]['movingAverage'] = null;
      chart.update();
      expect(datasets.length, 2);
      expect(datasets.map((d) => d['label']), ['Cases', 'Other']);
    });

    test('appears in the legend and follows the visibility of its source', () {
      final chart = acquireChart(config(2, type: 'line'));
      final labels = chart.legend!.legendItems.map((item) => item['text']).toList();
      expect(labels, ['Cases', '2 per. Mov. Avg. (Cases)', 'Other']);

      chart.getDatasetMeta(0).hidden = true;
      chart.update();
      expect(chart.isDatasetVisible(1), isFalse);

      chart.getDatasetMeta(0).hidden = null;
      chart.update();
      expect(chart.isDatasetVisible(1), isTrue);

      // The trendline can still be hidden on its own.
      chart.getDatasetMeta(1).hidden = true;
      chart.update();
      expect(chart.isDatasetVisible(0), isTrue);
      expect(chart.isDatasetVisible(1), isFalse);
    });

    test('works with narrowly typed (inferred) dataset lists', () {
      final datasets = [
        {
          'label': 'Cases',
          'data': [1, 2, 3, 4],
          'movingAverage': {'period': 2, 'borderDash': [6, 3]},
        },
      ];
      final chart = acquireChart({
        'type': 'bar',
        'data': {
          'labels': ['a', 'b', 'c', 'd'],
          'datasets': datasets,
        },
      });
      final list = chart.data['datasets'] as List;
      expect(list.length, 2);
      expect(list[1]['data'], <dynamic>[null, 1.5, 2.5, 3.5]);
    });

    test('is drawn in the SVG export', () {
      final chart = acquireChart(config(2));
      final svg = chart.toSvg();
      expect(RegExp('stroke="#ff0000"').hasMatch(svg), isTrue);
    });
  });
}
