// Gallery of the chartjs_dart port, adapted from the Chart.js 2.6.0 samples
// (`referencias/chart.js/samples`). Run with `webdev serve` (or
// `dart run build_runner serve web`) and open http://localhost:8080.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:web/web.dart' as web;

const chartColors = <String, String>{
  'red': 'rgb(255, 99, 132)',
  'orange': 'rgb(255, 159, 64)',
  'yellow': 'rgb(255, 205, 86)',
  'green': 'rgb(75, 192, 192)',
  'blue': 'rgb(54, 162, 235)',
  'purple': 'rgb(153, 102, 255)',
  'grey': 'rgb(201, 203, 207)',
};

const months = <String>['January', 'February', 'March', 'April', 'May', 'June', 'July'];

final _rnd = math.Random();

int randomScalingFactor() => (_rnd.nextBool() ? 1 : -1) * (_rnd.nextDouble() * 100).round();

List<dynamic> randomData(int n) => <dynamic>[for (var i = 0; i < n; i++) randomScalingFactor()];

String transparentize(String color, double opacity) =>
    Color(color).alpha(1 - opacity).rgbString() as String;

final charts = <Chart>[];

web.HTMLCanvasElement addCanvas(String title) {
  final grid = web.document.getElementById('grid')!;
  final card = web.document.createElement('div') as web.HTMLDivElement;
  card.className = 'card';
  final h = web.document.createElement('h3');
  h.textContent = title;
  final container = web.document.createElement('div') as web.HTMLDivElement;
  container.className = 'chart-container';
  final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
  container.appendChild(canvas);
  card.appendChild(h);
  card.appendChild(container);
  grid.appendChild(card);
  return canvas;
}

Chart add(String title, Map<String, dynamic> config) {
  final canvas = addCanvas(title);
  final chart = Chart(canvas, config);
  charts.add(chart);

  // SVG export (chartjs/Chart.js#11237): the link is filled when clicked.
  final heading = canvas.parentElement!.parentElement!.querySelector('h3')!;
  final link = web.document.createElement('a') as web.HTMLAnchorElement;
  link.className = 'svg-link';
  link.textContent = 'SVG';
  link.title = 'Download as SVG';
  link.download = '${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.svg';
  link.addEventListener(
      'click',
      ((web.Event _) {
        link.href = chart.toSvgDataUrl(backgroundColor: 'white');
      }).toJS);
  heading.appendChild(link);
  return chart;
}

void main() {
  // The chart containers have a fixed height (see index.html).
  (Chart.defaults['global'] as Map)['maintainAspectRatio'] = false;

  // Line
  add('Line', {
    'type': 'line',
    'data': {
      'labels': months,
      'datasets': [
        {
          'label': 'My First dataset',
          'backgroundColor': chartColors['red'],
          'borderColor': chartColors['red'],
          'data': randomData(7),
          'fill': false,
        },
        {
          'label': 'My Second dataset',
          'fill': false,
          'backgroundColor': chartColors['blue'],
          'borderColor': chartColors['blue'],
          'data': randomData(7),
        },
      ],
    },
    'options': {
      'responsive': true,
      'title': {'display': true, 'text': 'Chart.js Line Chart'},
      'tooltips': {'mode': 'index', 'intersect': false},
      'hover': {'mode': 'nearest', 'intersect': true},
      'scales': {
        'xAxes': [
          {
            'display': true,
            'scaleLabel': {'display': true, 'labelString': 'Month'},
          }
        ],
        'yAxes': [
          {
            'display': true,
            'scaleLabel': {'display': true, 'labelString': 'Value'},
          }
        ],
      },
    },
  });

  // Bar (rava usage: no legend, colors per bar)
  add('Bar', {
    'type': 'bar',
    'data': {
      'labels': ['2019', '2020', '2021', '2022', '2023'],
      'datasets': [
        {
          'label': 'processos por ano',
          'backgroundColor': chartColors.values.take(5).toList(),
          'data': [12, 19, 3, 5, 2],
        },
      ],
    },
    'options': {
      'responsive': true,
      'maintainAspectRatio': false,
      'legend': {'display': false},
    },
  });

  // Horizontal bar
  add('Horizontal bar', {
    'type': 'horizontalBar',
    'data': {
      'labels': months,
      'datasets': [
        {
          'label': 'Dataset 1',
          'backgroundColor': transparentize(chartColors['red']!, 0.5),
          'borderColor': chartColors['red'],
          'borderWidth': 1,
          'data': randomData(7),
        },
        {
          'label': 'Dataset 2',
          'backgroundColor': transparentize(chartColors['blue']!, 0.5),
          'borderColor': chartColors['blue'],
          'data': randomData(7),
        },
      ],
    },
    'options': {
      'elements': {
        'rectangle': {'borderWidth': 2},
      },
      'responsive': true,
      'legend': {'position': 'right'},
      'title': {'display': true, 'text': 'Chart.js Horizontal Bar Chart'},
    },
  });

  // Stacked bar
  add('Stacked bar', {
    'type': 'bar',
    'data': {
      'labels': months,
      'datasets': [
        {'label': 'Dataset 1', 'backgroundColor': chartColors['red'], 'data': randomData(7)},
        {'label': 'Dataset 2', 'backgroundColor': chartColors['blue'], 'data': randomData(7)},
        {'label': 'Dataset 3', 'backgroundColor': chartColors['green'], 'data': randomData(7)},
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Chart.js Bar Chart - Stacked'},
      'tooltips': {'mode': 'index', 'intersect': false},
      'responsive': true,
      'scales': {
        'xAxes': [
          {'stacked': true}
        ],
        'yAxes': [
          {'stacked': true}
        ],
      },
    },
  });

  // Area (filler plugin)
  add('Area (fill)', {
    'type': 'line',
    'data': {
      'labels': months,
      'datasets': [
        {
          'backgroundColor': transparentize(chartColors['red']!, 0.5),
          'borderColor': chartColors['red'],
          'data': randomData(7),
          'label': 'D0',
          'fill': 'origin',
        },
        {
          'backgroundColor': transparentize(chartColors['orange']!, 0.5),
          'borderColor': chartColors['orange'],
          'data': randomData(7),
          'label': 'D1',
          'fill': '-1',
        },
      ],
    },
    'options': {
      'elements': {
        'line': {'tension': 0.000001},
      },
      'plugins': {
        'filler': {'propagate': false},
      },
      'title': {'display': true, 'text': 'fill: origin / -1'},
    },
  });

  // Stepped / point styles
  add('Line (stepped + point styles)', {
    'type': 'line',
    'data': {
      'labels': months,
      'datasets': [
        {
          'label': 'steppedLine: true',
          'steppedLine': true,
          'data': randomData(7),
          'borderColor': chartColors['purple'],
          'fill': false,
          'pointStyle': 'rectRot',
          'pointRadius': 6,
        },
        {
          'label': 'cubicInterpolationMode: monotone',
          'cubicInterpolationMode': 'monotone',
          'data': randomData(7),
          'borderColor': chartColors['green'],
          'borderDash': [5, 5],
          'fill': false,
          'pointStyle': 'triangle',
          'pointRadius': 6,
        },
      ],
    },
    'options': {
      'legend': {
        'labels': {'usePointStyle': true},
      },
    },
  });

  // Scatter
  add('Scatter', {
    'type': 'scatter',
    'data': {
      'datasets': [
        {
          'label': 'My First dataset',
          'borderColor': chartColors['red'],
          'backgroundColor': transparentize(chartColors['red']!, 0.8),
          'data': [
            for (var i = 0; i < 7; i++) {'x': randomScalingFactor(), 'y': randomScalingFactor()}
          ],
        },
        {
          'label': 'My Second dataset',
          'borderColor': chartColors['blue'],
          'backgroundColor': transparentize(chartColors['blue']!, 0.8),
          'data': [
            for (var i = 0; i < 7; i++) {'x': randomScalingFactor(), 'y': randomScalingFactor()}
          ],
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Chart.js Scatter Chart'},
    },
  });

  // Bubble
  add('Bubble', {
    'type': 'bubble',
    'data': {
      'datasets': [
        {
          'label': 'Dataset 1',
          'backgroundColor': transparentize(chartColors['red']!, 0.5),
          'borderColor': chartColors['red'],
          'borderWidth': 1,
          'data': [
            for (var i = 0; i < 7; i++)
              {'x': randomScalingFactor(), 'y': randomScalingFactor(), 'r': (_rnd.nextDouble() * 15).abs() + 2}
          ],
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Chart.js Bubble Chart'},
      'tooltips': {'mode': 'point'},
    },
  });

  // Doughnut
  add('Doughnut', {
    'type': 'doughnut',
    'data': {
      'datasets': [
        {
          'data': [for (var i = 0; i < 5; i++) (_rnd.nextDouble() * 100).round()],
          'backgroundColor': chartColors.values.take(5).toList(),
          'label': 'Dataset 1',
        },
      ],
      'labels': ['Red', 'Orange', 'Yellow', 'Green', 'Blue'],
    },
    'options': {
      'responsive': true,
      'legend': {'position': 'top'},
      'title': {'display': true, 'text': 'Chart.js Doughnut Chart'},
      'animation': {'animateScale': true, 'animateRotate': true},
    },
  });

  // Pie
  add('Pie', {
    'type': 'pie',
    'data': {
      'datasets': [
        {
          'data': [for (var i = 0; i < 5; i++) (_rnd.nextDouble() * 100).round()],
          'backgroundColor': chartColors.values.take(5).toList(),
          'label': 'Dataset 1',
        },
      ],
      'labels': ['Red', 'Orange', 'Yellow', 'Green', 'Blue'],
    },
    'options': {'responsive': true},
  });

  // Polar area
  add('Polar area', {
    'type': 'polarArea',
    'data': {
      'datasets': [
        {
          'data': [for (var i = 0; i < 5; i++) (_rnd.nextDouble() * 100).round()],
          'backgroundColor': [for (final c in chartColors.values.take(5)) transparentize(c, 0.5)],
          'label': 'My dataset',
        },
      ],
      'labels': ['Red', 'Orange', 'Yellow', 'Green', 'Blue'],
    },
    'options': {
      'responsive': true,
      'legend': {'position': 'right'},
      'title': {'display': true, 'text': 'Chart.js Polar Area Chart'},
      'scale': {
        'ticks': {'beginAtZero': true},
        'reverse': false,
      },
      'animation': {'animateRotate': false, 'animateScale': true},
    },
  });

  // Radar
  add('Radar', {
    'type': 'radar',
    'data': {
      'labels': [
        ['Eating', 'Dinner'],
        ['Drinking', 'Water'],
        'Sleeping',
        ['Designing', 'Graphics'],
        'Coding',
        'Cycling',
        'Running'
      ],
      'datasets': [
        {
          'label': 'My First dataset',
          'backgroundColor': transparentize(chartColors['red']!, 0.8),
          'borderColor': chartColors['red'],
          'pointBackgroundColor': chartColors['red'],
          'data': [for (var i = 0; i < 7; i++) (_rnd.nextDouble() * 100).round()],
        },
        {
          'label': 'My Second dataset',
          'backgroundColor': transparentize(chartColors['blue']!, 0.8),
          'borderColor': chartColors['blue'],
          'pointBackgroundColor': chartColors['blue'],
          'data': [for (var i = 0; i < 7; i++) (_rnd.nextDouble() * 100).round()],
        },
      ],
    },
    'options': {
      'legend': {'position': 'top'},
      'title': {'display': true, 'text': 'Chart.js Radar Chart'},
      'scale': {
        'ticks': {'beginAtZero': true},
      },
    },
  });

  // Time scale
  final now = DateTime.now();
  add('Time scale', {
    'type': 'line',
    'data': {
      'datasets': [
        {
          'label': 'Dataset with point data',
          'backgroundColor': transparentize(chartColors['green']!, 0.5),
          'borderColor': chartColors['green'],
          'fill': false,
          'data': [
            for (var i = 0; i < 8; i++)
              {
                'x': now.add(Duration(days: i * 3)).millisecondsSinceEpoch,
                'y': randomScalingFactor(),
              }
          ],
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Chart.js Time Scale'},
      'scales': {
        'xAxes': [
          {
            'type': 'time',
            'display': true,
            'scaleLabel': {'display': true, 'labelString': 'Date'},
          }
        ],
        'yAxes': [
          {
            'display': true,
            'scaleLabel': {'display': true, 'labelString': 'value'},
          }
        ],
      },
    },
  });

  // Logarithmic
  add('Logarithmic', {
    'type': 'line',
    'data': {
      'labels': months,
      'datasets': [
        {
          'label': 'log',
          'backgroundColor': chartColors['red'],
          'borderColor': chartColors['red'],
          'fill': false,
          'data': [for (var i = 0; i < 7; i++) math.pow(10, _rnd.nextInt(6)) * (1 + _rnd.nextInt(9))],
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Chart.js Line Chart - Logarithmic'},
      'scales': {
        'yAxes': [
          {'type': 'logarithmic', 'display': true}
        ],
      },
    },
  });

  // Moving average trendline, like Excel (chartjs/Chart.js#11314)
  final weeks = <dynamic>[for (var i = 1; i <= 40; i++) 'W$i'];
  add('Moving average (Excel trendline)', {
    'type': 'bar',
    'data': {
      'labels': weeks,
      'datasets': [
        {
          'label': 'Positive cases',
          'backgroundColor': chartColors['blue'],
          'data': [
            for (var i = 0; i < weeks.length; i++)
              (60 * math.exp(-math.pow((i - 14) / 6, 2)) + 10 + _rnd.nextDouble() * 25).round()
          ],
          'movingAverage': {
            'period': 4,
            'label': '4 weeks moving average',
            'borderColor': chartColors['red'],
            'borderDash': [6, 3],
          },
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'Weekly cases with a 4 weeks moving average'},
      'legend': {'position': 'bottom'},
      'tooltips': {'mode': 'index', 'intersect': false},
      'scales': {
        'yAxes': [
          {
            'ticks': {'beginAtZero': true},
          },
        ],
      },
    },
  });

  // Combo bar/line with real-time data (ChartDataList animates push/shift)
  final realtime = ChartDataList<dynamic>(randomData(7));
  final labels = ChartDataList<dynamic>(List<dynamic>.of(months));
  final combo = add('Combo bar/line (ChartDataList)', {
    'type': 'bar',
    'data': {
      'labels': labels,
      'datasets': [
        {
          'type': 'line',
          'label': 'Dataset 1',
          'borderColor': chartColors['blue'],
          'borderWidth': 2,
          'fill': false,
          'data': realtime,
        },
        {
          'type': 'bar',
          'label': 'Dataset 2',
          'backgroundColor': chartColors['red'],
          'data': randomData(7),
          'borderColor': 'white',
          'borderWidth': 2,
        },
      ],
    },
    'options': {
      'responsive': true,
      'title': {'display': true, 'text': 'Chart.js Combo Bar Line Chart'},
      'tooltips': {'mode': 'index', 'intersect': true},
    },
  });

  web.document.getElementById('randomize')!.addEventListener(
      'click',
      ((web.Event _) {
        for (final chart in charts) {
          for (final dataset in chart.data['datasets'] as List) {
            final ds = dataset as Map;
            if (isMovingAverageDataset(ds)) {
              continue; // recomputed by the plugin on update
            }
            final data = ds['data'] as List;
            for (var i = 0; i < data.length; i++) {
              final v = data[i];
              if (v is Map) {
                v['y'] = randomScalingFactor();
              } else {
                data[i] = (chart.config['type'] == 'doughnut' ||
                        chart.config['type'] == 'pie' ||
                        chart.config['type'] == 'polarArea' ||
                        chart.config['type'] == 'radar')
                    ? (_rnd.nextDouble() * 100).round()
                    : randomScalingFactor();
              }
            }
          }
          chart.update();
        }
      }).toJS);

  var next = 0;
  web.document.getElementById('push')!.addEventListener(
      'click',
      ((web.Event _) {
        labels.push('Extra ${next++}');
        realtime.push(randomScalingFactor());
        ((combo.data['datasets'] as List)[1]['data'] as List).add(randomScalingFactor());
        combo.update();
      }).toJS);

  web.document.getElementById('legend')!.innerHTML =
      (charts[0].generateLegend() ?? '').toString().toJS;
}
