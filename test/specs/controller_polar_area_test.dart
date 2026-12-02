// Port of Chart.js 2.6.0 `test/specs/controller.polarArea.tests.js`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map<String, dynamic> expected) =>
    allOf(expected.entries.map((e) => containsPair(e.key, e.value)).toList());

/// JS `spyOn(arc, 'draw')` (the spy replaces `draw`, without calling through).
class _DrawSpyArc extends Arc {
  _DrawSpyArc(Arc original)
      : super(<String, dynamic>{
          '_chart': original.$chart,
          '_datasetIndex': original.$datasetIndex,
          '_index': original.$index,
        }) {
    $model = original.$model;
    $view = original.$view;
  }

  int drawCalls = 0;

  @override
  void draw([Map<String, dynamic>? chartArea]) {
    drawCalls++;
  }
}

/// The chart config shared by most specs (fresh literals for each chart).
Map<String, dynamic> _config([Map<String, dynamic>? extraOptions]) {
  return <String, dynamic>{
    'type': 'polarArea',
    'data': <String, dynamic>{
      'datasets': <dynamic>[
        <String, dynamic>{
          'data': <dynamic>[10, 15, 0, -4],
          'label': 'dataset2',
        },
      ],
      'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
    },
    'options': <String, dynamic>{
      'showLines': true,
      ...?extraOptions,
      'elements': <String, dynamic>{
        'arc': <String, dynamic>{
          'backgroundColor': 'rgb(255, 0, 0)',
          'borderColor': 'rgb(0, 255, 0)',
          'borderWidth': 1.2,
        },
      },
    },
  };
}

void main() {
  setUpChartTests();

  // Test the polar area controller
  group('Polar area controller tests', () {
    test('should be constructed', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'polarArea',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{'data': <dynamic>[]},
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(1);
      expect(meta.type, 'polarArea');
      expect(meta.data, isEmpty);
      expect(meta.hidden, isNull);
      expect(meta.controller, isNotNull);
      expect(meta.controller!.index, 1);

      meta.controller!.updateIndex(0);
      expect(meta.controller!.index, 0);
    });

    test('should create arc elements for each data item during initialization', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'polarArea',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{'data': <dynamic>[]},
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
            },
          ],
          'labels': <dynamic>[],
        },
      });

      final meta = chart.getDatasetMeta(1);
      expect(meta.data.length, 4); // 4 arcs created
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());
      expect(meta.data[2], isA<Arc>());
      expect(meta.data[3], isA<Arc>());
    });

    test('should draw all elements', () {
      final chart = acquireChart(<String, dynamic>{
        'type': 'polarArea',
        'data': <String, dynamic>{
          'datasets': <dynamic>[
            <String, dynamic>{
              'data': <dynamic>[10, 15, 0, -4],
              'label': 'dataset2',
            },
          ],
          'labels': <dynamic>['label1', 'label2', 'label3', 'label4'],
        },
      });

      final meta = chart.getDatasetMeta(0);

      // PORT NOTE: `spyOn(meta.data[i], 'draw')` -> elements replaced by spies.
      for (var i = 0; i < 4; i++) {
        meta.data[i] = _DrawSpyArc(meta.data[i] as Arc);
      }

      chart.update();

      expect((meta.data[0] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[1] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[2] as _DrawSpyArc).drawCalls, 1);
      expect((meta.data[3] as _DrawSpyArc).drawCalls, 1);
    });

    test('should update elements when modifying data', () {
      final chart = acquireChart(_config());

      final meta = chart.getDatasetMeta(0);
      final labels = chart.data['labels'] as List;
      expect(meta.data.length, 4);

      final expecteds = <Map<String, num>>[
        {'o': 168, 's': -0.5 * math.pi, 'e': 0},
        {'o': 228, 's': 0, 'e': 0.5 * math.pi},
        {'o': 48, 's': 0.5 * math.pi, 'e': math.pi},
        {'o': 0, 's': math.pi, 'e': 1.5 * math.pi},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        final model = meta.data[i].$model!;
        expect(model['x'], closeToPixel(256));
        expect(model['y'], closeToPixel(272));
        expect(model['innerRadius'], closeToPixel(0));
        expect(model['outerRadius'], closeToPixel(expected['o']!));
        expect(model['startAngle'], expected['s']);
        expect(model['endAngle'], expected['e']);
        expect(
            model,
            _objectContaining(<String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 255, 0)',
              'borderWidth': 1.2,
              'label': labels[i],
            }));
      }

      // arc styles
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['backgroundColor'] = 'rgb(128, 129, 130)';
      dataset['borderColor'] = 'rgb(56, 57, 58)';
      dataset['borderWidth'] = 1.123;

      chart.update();

      for (var i = 0; i < 4; ++i) {
        expect(meta.data[i].$model!['backgroundColor'], 'rgb(128, 129, 130)');
        expect(meta.data[i].$model!['borderColor'], 'rgb(56, 57, 58)');
        expect(meta.data[i].$model!['borderWidth'], 1.123);
      }

      // arc styles
      meta.data[0].custom = <String, dynamic>{
        'backgroundColor': 'rgb(0, 1, 3)',
        'borderColor': 'rgb(4, 6, 8)',
        'borderWidth': 0.787,
      };

      chart.update();

      expect(meta.data[0].$model!['x'], closeToPixel(256));
      expect(meta.data[0].$model!['y'], closeToPixel(272));
      expect(meta.data[0].$model!['innerRadius'], closeToPixel(0));
      expect(meta.data[0].$model!['outerRadius'], closeToPixel(168));
      expect(
          meta.data[0].$model,
          _objectContaining(<String, dynamic>{
            'startAngle': -0.5 * math.pi,
            'endAngle': 0,
            'backgroundColor': 'rgb(0, 1, 3)',
            'borderWidth': 0.787,
            'borderColor': 'rgb(4, 6, 8)',
            'label': 'label1',
          }));
    });

    test('should update elements with start angle from options', () {
      final chart = acquireChart(_config(<String, dynamic>{
        'startAngle': 0, // default is -0.5 * Math.PI
      }));

      final meta = chart.getDatasetMeta(0);
      final labels = chart.data['labels'] as List;
      expect(meta.data.length, 4);

      final expecteds = <Map<String, num>>[
        {'o': 168, 's': 0, 'e': 0.5 * math.pi},
        {'o': 228, 's': 0.5 * math.pi, 'e': math.pi},
        {'o': 48, 's': math.pi, 'e': 1.5 * math.pi},
        {'o': 0, 's': 1.5 * math.pi, 'e': 2.0 * math.pi},
      ];
      for (var i = 0; i < expecteds.length; i++) {
        final expected = expecteds[i];
        final model = meta.data[i].$model!;
        expect(model['x'], closeToPixel(256));
        expect(model['y'], closeToPixel(272));
        expect(model['innerRadius'], closeToPixel(0));
        expect(model['outerRadius'], closeToPixel(expected['o']!));
        expect(model['startAngle'], expected['s']);
        expect(model['endAngle'], expected['e']);
        expect(
            model,
            _objectContaining(<String, dynamic>{
              'backgroundColor': 'rgb(255, 0, 0)',
              'borderColor': 'rgb(0, 255, 0)',
              'borderWidth': 1.2,
              'label': labels[i],
            }));
      }
    });

    test('should handle number of data point changes in update', () {
      final chart = acquireChart(_config());

      final meta = chart.getDatasetMeta(0);
      expect(meta.data.length, 4);

      // remove 2 items
      chart.data['labels'] = <dynamic>['label1', 'label2'];
      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[1, 2];
      chart.update();

      expect(meta.data.length, 2);
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());

      // add 3 items
      chart.data['labels'] = <dynamic>['label1', 'label2', 'label3', 'label4', 'label5'];
      ((chart.data['datasets'] as List)[0] as Map)['data'] = <dynamic>[1, 2, 3, 4, 5];
      chart.update();

      expect(meta.data.length, 5);
      expect(meta.data[0], isA<Arc>());
      expect(meta.data[1], isA<Arc>());
      expect(meta.data[2], isA<Arc>());
      expect(meta.data[3], isA<Arc>());
      expect(meta.data[4], isA<Arc>());
    });

    test('should set arc hover styles', () {
      final chart = acquireChart(_config());

      final meta = chart.getDatasetMeta(0);
      final arc = meta.data[0];
      final dataset = (chart.data['datasets'] as List)[0] as Map;

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(230, 0, 0)');
      expect(arc.$model!['borderColor'], 'rgb(0, 230, 0)');
      expect(arc.$model!['borderWidth'], 1.2);

      // Can set hover style per dataset
      dataset['hoverBackgroundColor'] = 'rgb(77, 79, 81)';
      dataset['hoverBorderColor'] = 'rgb(123, 125, 127)';
      dataset['hoverBorderWidth'] = 2.1;

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(arc.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(arc.$model!['borderWidth'], 2.1);

      // Custom style
      arc.custom = <String, dynamic>{
        'hoverBorderWidth': 5.5,
        'hoverBackgroundColor': 'rgb(0, 0, 0)',
        'hoverBorderColor': 'rgb(10, 10, 10)',
      };

      meta.controller!.setHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(0, 0, 0)');
      expect(arc.$model!['borderColor'], 'rgb(10, 10, 10)');
      expect(arc.$model!['borderWidth'], 5.5);
    });

    test('should remove hover styles', () {
      final chart = acquireChart(_config());

      final meta = chart.getDatasetMeta(0);
      final arc = meta.data[0];

      final arcOptions = (chart.options['elements'] as Map)['arc'] as Map;
      arcOptions['backgroundColor'] = 'rgb(45, 46, 47)';
      arcOptions['borderColor'] = 'rgb(50, 51, 52)';
      arcOptions['borderWidth'] = 10.1;

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(45, 46, 47)');
      expect(arc.$model!['borderColor'], 'rgb(50, 51, 52)');
      expect(arc.$model!['borderWidth'], 10.1);

      // Can set hover style per dataset
      final dataset = (chart.data['datasets'] as List)[0] as Map;
      dataset['backgroundColor'] = 'rgb(77, 79, 81)';
      dataset['borderColor'] = 'rgb(123, 125, 127)';
      dataset['borderWidth'] = 2.1;

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(77, 79, 81)');
      expect(arc.$model!['borderColor'], 'rgb(123, 125, 127)');
      expect(arc.$model!['borderWidth'], 2.1);

      // Custom style
      arc.custom = <String, dynamic>{
        'borderWidth': 5.5,
        'backgroundColor': 'rgb(0, 0, 0)',
        'borderColor': 'rgb(10, 10, 10)',
      };

      meta.controller!.removeHoverStyle(arc);
      expect(arc.$model!['backgroundColor'], 'rgb(0, 0, 0)');
      expect(arc.$model!['borderColor'], 'rgb(10, 10, 10)');
      expect(arc.$model!['borderWidth'], 5.5);
    });
  });
}
