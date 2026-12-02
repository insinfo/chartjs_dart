// Minimal example. Serve a page with `<canvas id="myChart"></canvas>` and this
// script compiled to JS; see `web/` for a gallery with every chart type.

import 'dart:js_interop';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:web/web.dart' as web;

void main() {
  final canvas = web.document.getElementById('myChart') as web.HTMLCanvasElement;

  final data = ChartDataList<dynamic>([12, 19, 3, 5, 2, 3]);

  final chart = Chart(canvas, {
    'type': 'line',
    'data': {
      'labels': ['Red', 'Blue', 'Yellow', 'Green', 'Purple', 'Orange'],
      'datasets': [
        {
          'label': '# of Votes',
          'data': data,
          'borderColor': 'rgb(54, 162, 235)',
          'backgroundColor': 'rgba(54, 162, 235, 0.2)',
        },
      ],
    },
    'options': {
      'title': {'display': true, 'text': 'chartjs_dart'},
      'tooltips': {'mode': 'index', 'intersect': false},
    },
  });

  // `ChartDataList` notifies the chart of insertions and removals, like the
  // patched arrays of Chart.js.
  web.document.addEventListener(
      'click',
      ((web.Event _) {
        (chart.data['labels'] as List).add('New');
        data.push(7);
        chart.update();
      }).toJS);
}
