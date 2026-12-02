// SVG export of a chart (not part of Chart.js 2.6.0), see `svg_context.dart`
// and upstream feature request chartjs/Chart.js#11237.

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import 'svg_context.dart';

/// SVG export of a [Chart].
extension ChartSvgExport on Chart {
  /// Renders the current state of the chart as an SVG document.
  ///
  /// The chart is drawn once more, at the end of its animations, into an
  /// [SvgContext] of the chart's size (CSS pixels): the canvas is not
  /// touched. Plugins draw into the SVG too, since they use `chart.ctx`.
  ///
  /// [backgroundColor] fills the whole surface first (the canvas, and so the
  /// SVG, is transparent by default). With [includeTooltip] `false` (the
  /// default), an active tooltip is not part of the export.
  String toSvg({String? backgroundColor, bool includeTooltip = false, String fallbackColor = '#000000'}) {
    final chart = this;
    final svg = SvgContext(chart.width ?? 0, chart.height ?? 0, canvas: chart.canvas, fallbackColor: fallbackColor);
    final svgCtx = svg.context;

    // Every object that keeps a reference to the context (the chart itself,
    // its scales, legend and title blocks) draws into the SVG context.
    final previousCtx = chart.ctx;
    final boxes = <helpers.PropertyBag>[
      for (final box in chart.boxes ?? const [])
        if (box is helpers.PropertyBag) box,
    ];
    final previousBoxCtx = [for (final box in boxes) box.getProperty('ctx')];

    final tooltip = chart.tooltip;
    final tooltipModel = tooltip?.$model;
    final previousOpacity = tooltipModel?['opacity'];

    chart.ctx = svgCtx;
    for (final box in boxes) {
      box.setProperty('ctx', svgCtx);
    }
    if (!includeTooltip && tooltipModel != null) {
      tooltipModel['opacity'] = 0;
    }
    try {
      chart.draw(1);
    } finally {
      chart.ctx = previousCtx;
      for (var i = 0; i < boxes.length; ++i) {
        boxes[i].setProperty('ctx', previousBoxCtx[i]);
      }
      if (!includeTooltip && tooltipModel != null) {
        tooltipModel['opacity'] = previousOpacity;
      }
    }
    return svg.toSvg(backgroundColor: backgroundColor);
  }

  /// [toSvg] as a `data:image/svg+xml` URL (for an `<img>`, a download link,
  /// or a PDF library that takes images).
  String toSvgDataUrl({String? backgroundColor, bool includeTooltip = false}) =>
      'data:image/svg+xml;charset=utf-8,'
      '${Uri.encodeComponent(toSvg(backgroundColor: backgroundColor, includeTooltip: includeTooltip))}';
}
