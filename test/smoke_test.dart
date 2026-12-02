@TestOn('browser')
library;

import 'package:chartjs_dart/helpers.dart' show isWritableMap;
import 'package:test/test.dart';

import 'support/chart_test_utils.dart';

Map<String, dynamic> _cfg(String type, {Map<String, dynamic>? options, List<dynamic>? data}) {
  return <String, dynamic>{
    'type': type,
    'data': <String, dynamic>{
      'labels': <dynamic>['a', 'b', 'c', 'd'],
      'datasets': <dynamic>[
        <String, dynamic>{
          'label': 'd0',
          'data': data ?? <dynamic>[10, 3, -2, 7],
          'backgroundColor': 'rgba(255,0,0,0.5)',
          'borderColor': 'red',
        },
        <String, dynamic>{
          'label': 'd1',
          'data': data ?? <dynamic>[1, 8, 4, 2],
        },
      ],
    },
    'options': options ?? <String, dynamic>{},
  };
}

void main() {
  setUpChartTests();

  for (final type in ['bar', 'horizontalBar', 'line', 'radar', 'doughnut', 'pie', 'polarArea']) {
    test('creates a $type chart', () {
      final chart = acquireChart(_cfg(type));
      expect(chart, isValidChart());
      chart.update();
      chart.draw();
    });
  }

  test('creates a bubble chart', () {
    final chart = acquireChart(_cfg('bubble', data: <dynamic>[
      <String, dynamic>{'x': 1, 'y': 2, 'r': 5},
      <String, dynamic>{'x': 3, 'y': 1, 'r': 10},
    ]));
    expect(chart, isValidChart());
  });

  test('creates a scatter chart', () {
    final chart = acquireChart(_cfg('scatter', data: <dynamic>[
      <String, dynamic>{'x': 1, 'y': 2},
      <String, dynamic>{'x': 3, 'y': 1},
    ]));
    expect(chart, isValidChart());
  });

  test('creates a time scale chart', () {
    final chart = acquireChart(_cfg('line',
        data: <dynamic>[
          <String, dynamic>{'x': DateTime(2017, 1, 1).millisecondsSinceEpoch, 'y': 2},
          <String, dynamic>{'x': DateTime(2017, 3, 1).millisecondsSinceEpoch, 'y': 1},
        ],
        options: <String, dynamic>{
          'scales': <String, dynamic>{
            'xAxes': <dynamic>[
              <String, dynamic>{'type': 'time'}
            ],
          },
        }));
    expect(chart, isValidChart());
  });

  test('creates a logarithmic chart', () {
    final chart = acquireChart(_cfg('line',
        data: <dynamic>[1, 10, 100, 1000],
        options: <String, dynamic>{
          'scales': <String, dynamic>{
            'yAxes': <dynamic>[
              <String, dynamic>{'type': 'logarithmic'}
            ],
          },
        }));
    expect(chart, isValidChart());
  });

  test('accepts narrowly typed (inferred) config literals', () {
    final datasets = [
      {
        'label': 'scatter',
        'data': [
          {'x': 1, 'y': 2},
          {'x': 3, 'y': 1},
        ],
        'radius': 4,
      },
    ];
    final chart = acquireChart({
      'type': 'line',
      'data': {'datasets': datasets},
      'options': {
        'scales': {
          'xAxes': [
            {'type': 'linear', 'position': 'bottom'}
          ],
        },
      },
    });
    expect(chart, isValidChart());
    expect(isWritableMap(datasets[0]), isFalse);
    expect(isWritableMap(chart.data['datasets'][0]), isTrue);
    // The (non-nullable) inferred list is copied, the data arrays are kept.
    expect(chart.data['datasets'][0]['data'], same(datasets[0]['data']));
  });

  test('animated + responsive chart with title', () {
    final chart = acquireChart(_cfg('bar',
        options: <String, dynamic>{
          'animation': <String, dynamic>{'duration': 100},
          'responsive': true,
          'title': <String, dynamic>{'display': true, 'text': 'hello'},
        }));
    expect(chart, isValidChart());
  });
}
