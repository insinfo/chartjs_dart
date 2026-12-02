// Port of Chart.js 2.6.0 `test/specs/plugin.filler.tests.js`.
@TestOn('browser')
library;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';

import '../support/chart_test_utils.dart';

/// Fixtures of `test/fixtures/plugin.filler` (JS `specsFromFixtures` lists
/// them from the karma files).
const List<String> _fixtures = <String>[
  'fill-line-boundary-end',
  'fill-line-boundary-end-span',
  'fill-line-boundary-origin',
  'fill-line-boundary-origin-span',
  'fill-line-boundary-origin-spline',
  'fill-line-boundary-origin-spline-span',
  'fill-line-boundary-origin-stepped',
  'fill-line-boundary-origin-stepped-span',
  'fill-line-boundary-start',
  'fill-line-boundary-start-span',
  'fill-line-dataset',
  'fill-line-dataset-span',
  'fill-line-dataset-spline',
  'fill-line-dataset-spline-span',
  'fill-radar-boundary-origin',
  'fill-radar-boundary-origin-spline',
];

void main() {
  setUpChartTests();

  group('Plugin.filler', () {
    List<Object?> decodedFillValues(Chart chart) {
      final datasets = chart.data['datasets'] as List;
      return <Object?>[
        for (var index = 0; index < datasets.length; index++)
          () {
            final meta = chart.getDatasetMeta(index);
            expect(meta.$filler, isNotNull);
            return meta.$filler!['fill'];
          }(),
      ];
    }

    group('auto', () {
      specsFromFixtures('plugin.filler/', _fixtures);
    });

    group('dataset.fill', () {
      test('should support boundaries', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 'origin'},
              <String, dynamic>{'fill': 'start'},
              <String, dynamic>{'fill': 'end'},
            ],
          },
        });

        expect(decodedFillValues(chart), equals(<Object?>['origin', 'start', 'end']));
      });

      test('should support absolute dataset index', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 1},
              <String, dynamic>{'fill': 3},
              <String, dynamic>{'fill': 0},
              <String, dynamic>{'fill': 2},
            ],
          },
        });

        expect(decodedFillValues(chart), equals(<Object?>[1, 3, 0, 2]));
      });

      test('should support relative dataset index', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': '+3'},
              <String, dynamic>{'fill': '-1'},
              <String, dynamic>{'fill': '+1'},
              <String, dynamic>{'fill': '-2'},
            ],
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              3, // 0 + 3
              0, // 1 - 1
              3, // 2 + 1
              1, // 3 - 2
            ]));
      });

      test('should handle default fill when true (origin)', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': true},
              <String, dynamic>{'fill': false},
            ],
          },
        });

        expect(decodedFillValues(chart), equals(<Object?>['origin', false]));
      });

      test('should ignore self dataset index', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 0},
              <String, dynamic>{'fill': '-0'},
              <String, dynamic>{'fill': '+0'},
              <String, dynamic>{'fill': 3},
            ],
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              false, // 0 === 0
              false, // 1 === 1 - 0
              false, // 2 === 2 + 0
              false, // 3 === 3
            ]));
      });

      test('should ignore out of bounds dataset index', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': -2},
              <String, dynamic>{'fill': 4},
              <String, dynamic>{'fill': '-3'},
              <String, dynamic>{'fill': '+1'},
            ],
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              false, // 0 - 2 < 0
              false, // 1 + 4 > 3
              false, // 2 - 3 < 0
              false, // 3 + 1 > 3
            ]));
      });

      test('should ignore invalid values', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 'foo'},
              <String, dynamic>{'fill': '+foo'},
              <String, dynamic>{'fill': '-foo'},
              <String, dynamic>{'fill': '+1.1'},
              <String, dynamic>{'fill': '-2.2'},
              <String, dynamic>{'fill': 3.3},
              <String, dynamic>{'fill': -4.4},
              <String, dynamic>{'fill': double.nan},
              <String, dynamic>{'fill': double.infinity},
              <String, dynamic>{'fill': ''},
              <String, dynamic>{'fill': null},
              <String, dynamic>{'fill': <dynamic>[]},
              <String, dynamic>{'fill': <String, dynamic>{}},
              <String, dynamic>{'fill': () {}},
            ],
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              false, // NaN (string)
              false, // NaN (string)
              false, // NaN (string)
              false, // float (string)
              false, // float (string)
              false, // float (number)
              false, // float (number)
              false, // NaN
              false, // !isFinite
              false, // empty string
              false, // null
              false, // array
              false, // object
              false, // function
            ]));
      });
    });

    group('options.plugins.filler.propagate', () {
      test('should compute propagated fill targets if true', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 'start', 'hidden': true},
              <String, dynamic>{'fill': '-1', 'hidden': true},
              <String, dynamic>{'fill': 1, 'hidden': true},
              <String, dynamic>{'fill': '-2', 'hidden': true},
              <String, dynamic>{'fill': '+1'},
              <String, dynamic>{'fill': '+2'},
              <String, dynamic>{'fill': '-1'},
              <String, dynamic>{'fill': 'end', 'hidden': true},
            ],
          },
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'filler': <String, dynamic>{
                'propagate': true,
              },
            },
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              'start', // 'start'
              'start', // 1 - 1 -> 0 (hidden) -> 'start'
              'start', // 1 (hidden) -> 0 (hidden) -> 'start'
              'start', // 3 - 2 -> 1 (hidden) -> 0 (hidden) -> 'start'
              5, // 4 + 1
              'end', // 5 + 2 -> 7 (hidden) -> 'end'
              5, // 6 - 1 -> 5
              'end', // 'end'
            ]));
      });

      test('should preserve initial fill targets if false', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': 'start', 'hidden': true},
              <String, dynamic>{'fill': '-1', 'hidden': true},
              <String, dynamic>{'fill': 1, 'hidden': true},
              <String, dynamic>{'fill': '-2', 'hidden': true},
              <String, dynamic>{'fill': '+1'},
              <String, dynamic>{'fill': '+2'},
              <String, dynamic>{'fill': '-1'},
              <String, dynamic>{'fill': 'end', 'hidden': true},
            ],
          },
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'filler': <String, dynamic>{
                'propagate': false,
              },
            },
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              'start', // 'origin'
              0, // 1 - 1
              1, // 1
              1, // 3 - 2
              5, // 4 + 1
              7, // 5 + 2
              5, // 6 - 1
              'end', // 'end'
            ]));
      });

      test('should prevent recursive propagation', () {
        final chart = acquireChart(<String, dynamic>{
          'type': 'line',
          'data': <String, dynamic>{
            'datasets': <dynamic>[
              <String, dynamic>{'fill': '+2', 'hidden': true},
              <String, dynamic>{'fill': '-1', 'hidden': true},
              <String, dynamic>{'fill': '-1', 'hidden': true},
              <String, dynamic>{'fill': '-2'},
            ],
          },
          'options': <String, dynamic>{
            'plugins': <String, dynamic>{
              'filler': <String, dynamic>{
                'propagate': true,
              },
            },
          },
        });

        expect(
            decodedFillValues(chart),
            equals(<Object?>[
              false, // 0 + 2 -> 2 (hidden) -> 1 (hidden) -> 0 (loop)
              false, // 1 - 1 -> 0 (hidden) -> 2 (hidden) -> 1 (loop)
              false, // 2 - 1 -> 1 (hidden) -> 0 (hidden) -> 2 (loop)
              false, // 3 - 2 -> 1 (hidden) -> 0 (hidden) -> 2 (hidden) -> 1 (loop)
            ]));
      });
    });
  });
}
