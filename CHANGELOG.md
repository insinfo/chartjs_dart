## 0.1.0

- Initial port of Chart.js 2.6.0 (with chartjs-color and the Moment.js subset
  used by the time scale).
- Port of the Chart.js 2.6.0 jasmine specs (`test/specs`).
- SVG export: `chart.toSvg()` / `chart.toSvgDataUrl()` and `SvgContext`
  (chartjs/Chart.js#11237), including gradients and patterns.
- Moving average trendline: dataset option `movingAverage` and
  `movingAverage(data, period)` (chartjs/Chart.js#11314).
