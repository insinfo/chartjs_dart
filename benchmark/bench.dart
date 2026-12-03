// Benchmark of chartjs_dart. Mirrors bench_js.js (upstream Chart.js 2.6.0)
// scenario by scenario; see benchmark/README.md.

import 'dart:convert';
import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:web/web.dart' as web;

/// Deterministic pseudo-random numbers in [0, 1), identical to bench_js.js
/// (same `Math.sin` in both).
var _k = 0;
double _rand() {
  final v = math.sin(++_k * 12.9898) * 43758.5453;
  return v - v.floorToDouble();
}
const _colors = ['#ff6384', '#36a2eb', '#ffcd56', '#4bc0c0', '#9966ff'];

List<dynamic> values(int n) =>
    <dynamic>[for (var i = 0; i < n; i++) ((_rand() * 200 - 100) * 100 + 0.5).floor() / 100]; // JS Math.round

List<dynamic> labels(int n) => <dynamic>[for (var i = 0; i < n; i++) 'L$i'];

Map<String, dynamic> baseOptions() => <String, dynamic>{
      'animation': false,
      'responsive': false,
      'hover': <String, dynamic>{'animationDuration': 0, 'mode': 'index', 'intersect': false},
      'tooltips': <String, dynamic>{'mode': 'index', 'intersect': false},
    };

Map<String, dynamic> lineConfig(int points, int datasets) => <String, dynamic>{
      'type': 'line',
      'data': <String, dynamic>{
        'labels': labels(points),
        'datasets': <dynamic>[
          for (var d = 0; d < datasets; d++)
            <String, dynamic>{
              'label': 'D$d',
              'data': values(points),
              'borderColor': _colors[d],
              'backgroundColor': _colors[d],
              'fill': false,
            },
        ],
      },
      'options': baseOptions(),
    };

Map<String, dynamic> barConfig(int points, int datasets) => <String, dynamic>{
      'type': 'bar',
      'data': <String, dynamic>{
        'labels': labels(points),
        'datasets': <dynamic>[
          for (var d = 0; d < datasets; d++)
            <String, dynamic>{'label': 'D$d', 'data': values(points), 'backgroundColor': _colors[d]},
        ],
      },
      'options': baseOptions(),
    };

Map<String, dynamic> pieConfig(int points) {
  final data = values(points).map((v) => (v as num).abs()).toList();
  return <String, dynamic>{
    'type': 'pie',
    'data': <String, dynamic>{
      'labels': labels(points),
      'datasets': <dynamic>[
        <String, dynamic>{
          'data': <dynamic>[...data],
          'backgroundColor': <dynamic>[for (var i = 0; i < data.length; i++) _colors[i % _colors.length]],
        },
      ],
    },
    'options': baseOptions()..['legend'] = <String, dynamic>{'display': false},
  };
}

Map<String, dynamic> timeConfig(int points) {
  final start = DateTime.utc(2017, 1, 1).millisecondsSinceEpoch;
  final data = values(points);
  return <String, dynamic>{
    'type': 'line',
    'data': <String, dynamic>{
      'datasets': <dynamic>[
        <String, dynamic>{
          'label': 'T',
          'data': <dynamic>[
            for (var i = 0; i < data.length; i++) <String, dynamic>{'x': start + i * 3600 * 1000, 'y': data[i]},
          ],
          'borderColor': _colors[0],
          'fill': false,
        },
      ],
    },
    'options': baseOptions()
      ..['scales'] = <String, dynamic>{
        'xAxes': <dynamic>[
          <String, dynamic>{'type': 'time'}
        ],
      },
  };
}

Map<String, dynamic> radarConfig(int points, int datasets) => <String, dynamic>{
      'type': 'radar',
      'data': <String, dynamic>{
        'labels': labels(points),
        'datasets': <dynamic>[
          for (var d = 0; d < datasets; d++)
            <String, dynamic>{
              'label': 'D$d',
              'data': <dynamic>[...values(points).map((v) => (v as num).abs())],
              'borderColor': _colors[d],
              'backgroundColor': _colors[d],
            },
        ],
      },
      'options': baseOptions(),
    };

late web.HTMLCanvasElement canvas;
late web.CanvasRenderingContext2D ctx;

Map<String, Object> measure<S>(
  String name,
  int warmup,
  int iterations,
  S Function() setup,
  void Function(S state, int i) run, [
  void Function(S state)? teardown,
]) {
  // For profiling: `dart.html?only=draw&repeat=20` runs only the scenarios
  // whose name contains `only`, with `repeat` times the iterations.
  // (Not Uri.base: the URI parser would weigh on the code size measured.)
  String? param(String key) {
    for (final pair in web.window.location.search.replaceFirst('?', '').split('&')) {
      if (pair.startsWith('$key=')) {
        return pair.substring(key.length + 1);
      }
    }
    return null;
  }

  final only = param('only');
  if (only != null && !name.contains(only)) {
    return {'name': name, 'skipped': true};
  }
  iterations *= int.tryParse(param('repeat') ?? '') ?? 1;
  final state = setup();
  for (var i = 0; i < warmup; i++) {
    run(state, i);
  }
  final times = <double>[];
  for (var i = 0; i < iterations; i++) {
    final t0 = web.window.performance.now();
    run(state, i);
    times.add(web.window.performance.now() - t0);
  }
  teardown?.call(state);
  times.sort();
  final sum = times.reduce((a, b) => a + b);
  return {'name': name, 'median': times[times.length ~/ 2], 'mean': sum / times.length, 'min': times.first};
}

Map<String, Object> createScenario(String name, int iterations, Map<String, dynamic> Function() makeConfig) =>
    measure<Object?>(name, 3, iterations, () => null, (_, __) {
      final chart = Chart(ctx, makeConfig());
      chart.destroy();
    });

web.MouseEvent hoverEvent(num x, num y) {
  final rect = canvas.getBoundingClientRect();
  return web.MouseEvent(
      'mousemove', web.MouseEventInit(clientX: (rect.left + x).round(), clientY: (rect.top + y).round(), bubbles: true));
}

void main() {
  canvas = web.document.createElement('canvas') as web.HTMLCanvasElement
    ..width = 800
    ..height = 400;
  canvas.style
    ..width = '800px'
    ..height = '400px';
  web.document.body!.appendChild(canvas);
  ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;

  final results = <Map<String, Object>>[
    createScenario('create line 3x1000', 20, () => lineConfig(1000, 3)),
    createScenario('create bar 3x200', 20, () => barConfig(200, 3)),
    createScenario('create pie 100', 30, () => pieConfig(100)),
    createScenario('create radar 3x50', 30, () => radarConfig(50, 3)),
    createScenario('create time 500', 20, () => timeConfig(500)),
    measure<Chart>('update line 3x1000', 3, 30, () => Chart(ctx, lineConfig(1000, 3)), (chart, _) {
      for (final ds in chart.data['datasets'] as List) {
        ds['data'] = values((ds['data'] as List).length);
      }
      chart.update();
    }, (chart) => chart.destroy()),
    measure<Chart>('draw line 3x1000', 3, 50, () => Chart(ctx, lineConfig(1000, 3)), (chart, _) {
      chart.draw();
    }, (chart) => chart.destroy()),
    measure<Chart>('hover bar 3x200 (tooltip)', 3, 100, () => Chart(ctx, barConfig(200, 3)), (chart, i) {
      canvas.dispatchEvent(hoverEvent(60 + (i * 37) % 700, 100 + (i * 13) % 200));
    }, (chart) => chart.destroy()),
  ];

  final pre = web.document.createElement('pre')..id = 'results';
  pre.textContent = jsonEncode(results);
  web.document.body!.appendChild(pre);
}
