# Chart.js for Dart

[![CI](https://github.com/insinfo/chartjs_dart/actions/workflows/ci.yml/badge.svg)](https://github.com/insinfo/chartjs_dart/actions/workflows/ci.yml)

`chartjs_dart` is a pure-Dart port of [Chart.js](https://github.com/chartjs/Chart.js)
2.6.0 for Dart web applications. It supports bar, horizontal bar, line, radar,
doughnut/pie, polar area, bubble and scatter charts, plus linear, logarithmic,
category, time and radial scales. Charts are drawn on an HTML canvas, with
animations, tooltips, legend, title, area filling and the plugin API.

The only runtime dependency is [`package:web`](https://pub.dev/packages/web)
(`dart:js_interop`). It does not use `dart:html`, and you don't load any JS library.
The bundle dependencies of Chart.js are ported too:

- [chartjs-color](https://github.com/chartjs/chartjs-color) (with color-string,
  color-convert and color-name), as `Color`;
- the subset of [Moment.js](https://momentjs.com) 2.18 that the time scale uses
  (English locale), as `moment()`.

```dart
import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:web/web.dart' as web;

void main() {
  final canvas = web.document.getElementById('myChart') as web.HTMLCanvasElement;
  Chart(canvas, {
    'type': 'bar',
    'data': {
      'labels': ['Red', 'Blue', 'Yellow', 'Green', 'Purple', 'Orange'],
      'datasets': [
        {
          'label': '# of Votes',
          'data': [12, 19, 3, 5, 2, 3],
          'backgroundColor': 'rgba(54, 162, 235, 0.5)',
        },
      ],
    },
    'options': {
      'scales': {
        'yAxes': [
          {
            'ticks': {'beginAtZero': true},
          },
        ],
      },
    },
  });
}
```

The configuration is the same object as in Chart.js 2.6.0, written as Dart
`Map`s and `List`s, so you can follow the
[Chart.js 2.6 documentation](https://www.chartjs.org/docs/2.6.0/). Callbacks are
Dart closures. Where the JS callback uses `this`, the Dart callback receives it
as an extra last argument.

## Differences from the JS API

- `Chart.Bar(ctx, config)`, `Chart.Line(...)` and the other shortcuts are
  static methods of `Chart`.
- `Chart.defaults`, `Chart.controllers` and `Chart.plugins` are static
  members of `Chart`. `Chart.helpers` is the library
  `package:chartjs_dart/helpers.dart`, imported with a prefix (`helpers.`). In
  the same way, `canvas_helpers.dart`, `layout_service.dart` and
  `scale_service.dart` hold the other JS namespaces.
- Chart.js watches dataset arrays by patching their `push`, `splice` and other
  methods. Dart lists can't be patched, so to get the same behaviour use a
  `ChartDataList` as `data`, and its insertions and removals update the
  chart's elements. With a plain `List`, call `chart.update()` after changing it.
- Dart map literals with a narrow inferred type, such as
  `Map<String, List<int>>`, can't receive the values Chart.js writes into its
  config. When needed, the config, `data` and dataset objects are shallow-copied
  to `Map<String, dynamic>`, while the labels, datasets and data lists keep
  their identity. Read the live objects back through `chart.data`.
- Dart's `null` stands for both JS `undefined` and `null`.
- Plugins can be `Map`s of hook closures, like in JS, or `ChartPlugin`s.

The conventions used by the port are documented in
[doc/PORTING_GUIDE.md](doc/PORTING_GUIDE.md).

## Extras (not in Chart.js 2.6.0)

### SVG export

`chart.toSvg()` returns the chart as an SVG document, and `chart.toSvgDataUrl()`
returns the same document as a `data:` URL. This addresses
[chartjs/Chart.js#11237](https://github.com/chartjs/Chart.js/issues/11237).

The chart is drawn once more, into an `SvgContext`. This class implements the
part of `CanvasRenderingContext2D` that Chart.js uses and records the drawing as
SVG elements. The canvas itself is not touched, so the canvas and the SVG
don't interfere the way they do with canvas2svg/svgcanvas. The export matches
the canvas pixel for pixel, including full circles. The tests check this for
every chart type.

```dart
final svg = chart.toSvg(backgroundColor: 'white');

// For example, as a download link:
link.href = chart.toSvgDataUrl(backgroundColor: 'white');
link.download = 'chart.svg';
```

Plugins that draw on `chart.ctx` are exported too. An active tooltip is left
out unless you pass `includeTooltip: true`.

Gradients and patterns are exported too. A `CanvasGradient` or `CanvasPattern`
can't be read back, so when the library is initialized it starts recording how
they are created. The first `Chart`, `Chart.defaults` or
`installCanvasStyleRecorder()` does this. The recorded ones become
`<linearGradient>`, `<radialGradient>` and `<pattern>` elements. In the other
cases the area is painted with the same style on a canvas and embedded as an
image, so the result is still exact but not vector. These cases are:
- gradients created before initialization or in another frame;
- conic gradients;
- patterns that don't repeat or that have a transform;
- radial gradients whose start circle isn't inside the end circle.

### Moving average trendline

A dataset with a `movingAverage` option gets an arithmetic moving average
line, like Excel's "Moving Average" trendline. This addresses
[chartjs/Chart.js#11314](https://github.com/chartjs/Chart.js/issues/11314).

```dart
'datasets': [
  {
    'label': 'Positive cases',
    'data': weeklyCases,
    'movingAverage': {
      'period': 4,
      'label': '4 weeks moving average', // default: '4 per. Mov. Avg. (Positive cases)'
      'borderColor': 'red',
      'borderDash': [6, 3],
    },
  },
],
```

The option can be a number (the period), a map (the `period` plus any line
dataset option), or a list of those for several trendlines. The trendline is a
line dataset, inserted after its source and recomputed on each
`chart.update()`, so it appears in the legend and the tooltips. Hiding the
source also hides its trendlines. `isMovingAverageDataset(dataset)` tells the
generated datasets apart. The calculation is also available as
`movingAverage(data, period)`. Like Excel, it leaves the first `period - 1`
points empty.

## Gallery and tests

`web/` holds a gallery with every chart type, adapted from the Chart.js samples.
To view it, run `dart run build_runner serve web` and open
http://localhost:8080.

The Chart.js jasmine specs are ported to `test/specs`. Their utilities and
matchers are in `test/support`. Run the tests with:

```
dart test -p chrome
```

## Performance

`benchmark/` compares the port with the official Chart.js 2.6.0 build. With
dart2js `-O2` the port is 2–4.5× slower than the JS original (2–3× with
`-O4`): a 3000-point line chart updates in about 15–25 ms, and a tooltip
hover takes about 3 ms. The element models of points, bars and arcs are
`ElementModel`s: classes with slots that are still `Map<String, dynamic>`, so
code that reads `element.$model['x']` keeps working. See
[benchmark/README.md](benchmark/README.md).

## License

MIT, like Chart.js (see [LICENSE](LICENSE)).
