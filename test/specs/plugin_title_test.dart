// Port of Chart.js 2.6.0 `test/specs/plugin.title.tests.js`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// JS `jasmine.objectContaining(expected)`.
Matcher _objectContaining(Map expected) => allOf(<Matcher>[
      for (final entry in expected.entries) containsPair(entry.key, equals(entry.value)),
    ]);

Map<String, dynamic> get _titleDefaults => (Chart.defaults['global'] as Map)['title'] as Map<String, dynamic>;

// Test the rectangle element

void main() {
  setUpChartTests();

  group('Title block tests', () {
    test('Should be constructed', () {
      final title = Title(<String, dynamic>{});
      expect(title, isNotNull);
    });

    test('Should have the correct default config', () {
      expect(
          _titleDefaults,
          equals(<String, dynamic>{
            'display': false,
            'position': 'top',
            'fullWidth': true,
            'weight': 2000,
            'fontStyle': 'bold',
            'padding': 10,
            'text': '',
          }));
    });

    // PORT: the JS specs pass `chart: {}` (a plain object, unused by the
    // title); `Title.chart` is typed `Chart?`, so the key is omitted.

    test('should update correctly', () {
      final options = helpers.clone(_titleDefaults);
      options['text'] = 'My title';

      final title = Title(<String, dynamic>{
        'options': options,
      });

      var minSize = title.update(400, 200);

      expect(
          minSize,
          equals(<String, dynamic>{
            'width': 400,
            'height': 0,
          }));

      // Now we have a height since we display
      title.options['display'] = true;

      minSize = title.update(400, 200);

      expect(
          minSize,
          equals(<String, dynamic>{
            'width': 400,
            'height': 32,
          }));
    });

    test('should update correctly when vertical', () {
      final options = helpers.clone(_titleDefaults);
      options['text'] = 'My title';
      options['position'] = 'left';

      final title = Title(<String, dynamic>{
        'options': options,
      });

      var minSize = title.update(200, 400);

      expect(
          minSize,
          equals(<String, dynamic>{
            'width': 0,
            'height': 400,
          }));

      // Now we have a height since we display
      title.options['display'] = true;

      minSize = title.update(200, 400);

      expect(
          minSize,
          equals(<String, dynamic>{
            'width': 32,
            'height': 400,
          }));
    });

    test('should draw correctly horizontally', () {
      final context = createMockContext();

      final options = helpers.clone(_titleDefaults);
      options['text'] = 'My title';

      final title = Title(<String, dynamic>{
        'options': options,
        'ctx': context.ctx,
      });

      title.update(400, 200);
      title.draw();

      expect(context.getCalls(), equals(<dynamic>[]));

      // Now we have a height since we display
      title.options['display'] = true;

      final minSize = title.update(400, 200);
      title.top = 50;
      title.left = 100;
      title.bottom = title.top + (minSize['height'] as num);
      title.right = title.left + (minSize['width'] as num);
      title.draw();

      expect(
          context.getCalls(),
          equals(<dynamic>[
            {
              'name': 'setFillStyle',
              'args': ['#666'],
            },
            {
              'name': 'save',
              'args': [],
            },
            {
              'name': 'translate',
              'args': [300, 66],
            },
            {
              'name': 'rotate',
              'args': [0],
            },
            {
              'name': 'fillText',
              'args': ['My title', 0, 0, 400],
            },
            {
              'name': 'restore',
              'args': [],
            },
          ]));
    });

    test('should draw correctly vertically', () {
      final context = createMockContext();

      final options = helpers.clone(_titleDefaults);
      options['text'] = 'My title';
      options['position'] = 'left';

      final title = Title(<String, dynamic>{
        'options': options,
        'ctx': context.ctx,
      });

      title.update(200, 400);
      title.draw();

      expect(context.getCalls(), equals(<dynamic>[]));

      // Now we have a height since we display
      title.options['display'] = true;

      var minSize = title.update(200, 400);
      title.top = 50;
      title.left = 100;
      title.bottom = title.top + (minSize['height'] as num);
      title.right = title.left + (minSize['width'] as num);
      title.draw();

      expect(
          context.getCalls(),
          equals(<dynamic>[
            {
              'name': 'setFillStyle',
              'args': ['#666'],
            },
            {
              'name': 'save',
              'args': [],
            },
            {
              'name': 'translate',
              'args': [106, 250],
            },
            {
              'name': 'rotate',
              'args': [-0.5 * math.pi],
            },
            {
              'name': 'fillText',
              'args': ['My title', 0, 0, 400],
            },
            {
              'name': 'restore',
              'args': [],
            },
          ]));

      // Rotation is other way on right side
      title.options['position'] = 'right';

      // Reset call tracker
      context.resetCalls();

      minSize = title.update(200, 400);
      title.top = 50;
      title.left = 100;
      title.bottom = title.top + (minSize['height'] as num);
      title.right = title.left + (minSize['width'] as num);
      title.draw();

      expect(
          context.getCalls(),
          equals(<dynamic>[
            {
              'name': 'setFillStyle',
              'args': ['#666'],
            },
            {
              'name': 'save',
              'args': [],
            },
            {
              'name': 'translate',
              'args': [126, 250],
            },
            {
              'name': 'rotate',
              'args': [0.5 * math.pi],
            },
            {
              'name': 'fillText',
              'args': ['My title', 0, 0, 400],
            },
            {
              'name': 'restore',
              'args': [],
            },
          ]));
    });

    group('config update', () {
      test('should update the options', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
          'options': <String, dynamic>{
            'title': <String, dynamic>{
              'display': true,
            },
          },
        });
        expect(chart.titleBlock!.options['display'], isTrue);

        (chart.options['title'] as Map)['display'] = false;
        chart.update();
        expect(chart.titleBlock!.options['display'], isFalse);
      });

      test('should update the associated layout item', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{},
          'options': <String, dynamic>{
            'title': <String, dynamic>{
              'fullWidth': true,
              'position': 'top',
              'weight': 150,
            },
          },
        });

        expect(chart.titleBlock!.fullWidth, isTrue);
        expect(chart.titleBlock!.position, 'top');
        expect(chart.titleBlock!.weight, 150);

        final titleOptions = chart.options['title'] as Map;
        titleOptions['fullWidth'] = false;
        titleOptions['position'] = 'left';
        titleOptions['weight'] = 42;
        chart.update();

        expect(chart.titleBlock!.fullWidth, isFalse);
        expect(chart.titleBlock!.position, 'left');
        expect(chart.titleBlock!.weight, 42);
      });

      test('should remove the title if the new options are false', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
        });
        expect(chart.titleBlock, isNotNull);

        chart.options['title'] = false;
        chart.update();
        expect(chart.titleBlock, isNull);
      });

      test('should create the title if the title options are changed to exist', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'labels': <dynamic>['A', 'B', 'C', 'D'],
            'datasets': <dynamic>[
              <String, dynamic>{
                'data': <dynamic>[10, 20, 30, 100],
              },
            ],
          },
          'options': <String, dynamic>{
            'title': false,
          },
        });
        expect(chart.titleBlock, isNull);

        chart.options['title'] = <String, dynamic>{};
        chart.update();
        expect(chart.titleBlock, isNotNull);
        expect(chart.titleBlock!.options, _objectContaining(_titleDefaults));
      });
    });
  });
}
