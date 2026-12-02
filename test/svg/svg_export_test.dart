@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';
import '../support/pixelmatch.dart';

/// Draws [svg] on a canvas of [width] x [height] (through an `<img>`, like a
/// browser displays the exported file) and returns its pixels.
Future<Uint8List> rasterizeSvg(String svg, int width, int height) async {
  final img = web.HTMLImageElement();
  final loaded = Completer<void>();
  img.onload = ((web.Event _) => loaded.complete()).toJS;
  img.onerror = ((web.Event _) => loaded.completeError(StateError('invalid SVG:\n$svg'))).toJS;
  img.src = 'data:image/svg+xml;charset=utf-8,${Uri.encodeComponent(svg)}';
  await loaded.future;
  final canvas = createCanvas(width, height);
  final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
  ctx.drawImage(img, 0, 0, width, height);
  return Uint8List.fromList(ctx.getImageData(0, 0, width, height).data.toDart);
}

Uint8List canvasPixels(Chart chart) {
  final w = chart.canvas!.width, h = chart.canvas!.height;
  return Uint8List.fromList(chart.ctx!.getImageData(0, 0, w, h).data.toDart);
}

/// Ratio of the pixels that differ between the chart canvas and its SVG export.
Future<double> svgDiffRatio(Chart chart) async {
  final w = chart.canvas!.width, h = chart.canvas!.height;
  final expected = canvasPixels(chart);
  final actual = await rasterizeSvg(chart.toSvg(), w, h);
  final count = pixelmatch(actual, expected, w, h, threshold: 0.1);
  return count / (w * h);
}

web.Document parseSvg(String svg) => web.DOMParser().parseFromString(svg.toJS, 'image/svg+xml');

const _colors = ['#ff6384', '#ff9f40', '#ffcd56', '#4bc0c0', '#36a2eb'];

Map<String, dynamic> _config(String type, List<dynamic> data, {Map<String, dynamic>? options}) => <String, dynamic>{
      'type': type,
      'data': <String, dynamic>{
        'labels': <dynamic>['January', 'February', 'March', 'April', 'May'].sublist(0, data.length),
        'datasets': <dynamic>[
          <String, dynamic>{
            'label': 'Dataset 1',
            'data': data,
            'backgroundColor': type == 'line' || type == 'radar' ? 'rgba(255, 99, 132, 0.4)' : _colors.sublist(0, data.length),
            'borderColor': type == 'line' || type == 'radar' ? 'rgb(255, 99, 132)' : '#ffffff',
            'borderWidth': 2,
          },
        ],
      },
      'options': <String, dynamic>{
        'title': <String, dynamic>{'display': true, 'text': 'Chart.js $type chart'},
        ...?options,
      },
    };

void main() {
  setUpChartTests();

  group('SvgContext', () {
    test('records fills with CSS colors converted to fill + fill-opacity', () {
      final svg = SvgContext(100, 50);
      final ctx = svg.context;
      ctx.fillStyle = 'rgba(255, 0, 0, 0.5)'.toJS;
      ctx.fillRect(10, 20, 30, 40);
      final doc = parseSvg(svg.toSvg());
      final path = doc.querySelector('path')!;
      expect(path.getAttribute('d'), 'M10 20L40 20L40 60L10 60Z');
      expect(path.getAttribute('fill'), '#ff0000');
      expect(path.getAttribute('fill-opacity'), '0.5');
      expect(doc.documentElement!.getAttribute('viewBox'), '0 0 100 50');
    });

    test('exposes canvas-like properties, ignoring invalid values', () {
      final ctx = SvgContext(10, 10).context;
      ctx.lineWidth = 3;
      expect(ctx.lineWidth, 3);
      (ctx as JSObject).setProperty('lineWidth'.toJS, null);
      expect(ctx.lineWidth, 3);
      ctx.fillStyle = 'not a color'.toJS;
      expect((ctx.fillStyle as JSString).toDart, '#000000');
      ctx.font = 'bold 12px Arial';
      expect(ctx.font, 'bold 12px Arial');
      ctx.setLineDash(<JSNumber>[1.toJS, 2.toJS, 3.toJS].toJS);
      expect(ctx.getLineDash().toDart.map((v) => v.toDartDouble), [1, 2, 3, 1, 2, 3]);
    });

    test('save/restore restores styles and transforms', () {
      final svg = SvgContext(100, 100);
      final ctx = svg.context;
      ctx.fillStyle = 'blue'.toJS;
      ctx.save();
      ctx.translate(10, 10);
      ctx.fillStyle = 'red'.toJS;
      ctx.fillRect(0, 0, 1, 1);
      ctx.restore();
      ctx.fillRect(0, 0, 1, 1);
      final paths = parseSvg(svg.toSvg()).querySelectorAll('path');
      expect((paths.item(0) as web.Element).getAttribute('d'), 'M10 10L11 10L11 11L10 11Z');
      expect((paths.item(0) as web.Element).getAttribute('fill'), '#ff0000');
      expect((paths.item(1) as web.Element).getAttribute('d'), 'M0 0L1 0L1 1L0 1Z');
      expect((paths.item(1) as web.Element).getAttribute('fill'), '#0000ff');
    });

    test('draws full circles and nearly full arcs (chartjs/Chart.js#11237)', () async {
      for (final end in [2 * 3.141592653589793, 2 * 3.141592653589793 - 1e-9]) {
        final svg = SvgContext(100, 100);
        final ctx = svg.context;
        ctx.fillStyle = 'black'.toJS;
        ctx.beginPath();
        ctx.arc(50, 50, 40, 0, end);
        ctx.fill();
        final pixels = await rasterizeSvg(svg.toSvg(), 100, 100);
        // The center and the four extremes (inside the circle) are painted.
        for (final p in [
          [50, 50],
          [50, 15],
          [50, 85],
          [15, 50],
          [85, 50],
        ]) {
          final alpha = pixels[(p[1] * 100 + p[0]) * 4 + 3];
          expect(alpha, 255, reason: 'pixel $p for end angle $end');
        }
      }
    });

    test('clips with clip-path groups closed by restore', () {
      final svg = SvgContext(100, 100);
      final ctx = svg.context;
      ctx.save();
      ctx.beginPath();
      ctx.rect(0, 0, 50, 50);
      ctx.clip();
      ctx.fillRect(0, 0, 100, 100);
      ctx.restore();
      ctx.fillRect(0, 0, 10, 10);
      final doc = parseSvg(svg.toSvg());
      final group = doc.querySelector('g[clip-path]')!;
      expect(group.getAttribute('clip-path'), 'url(#chartjs-clip-1)');
      expect(group.querySelectorAll('path').length, 1);
      expect(doc.querySelectorAll('svg > path').length, 1);
      expect(doc.querySelector('clipPath#chartjs-clip-1 path')!.getAttribute('d'), 'M0 0L50 0L50 50L0 50Z');
    });

    test('writes texts with font, anchor and transform', () {
      final svg = SvgContext(100, 100);
      final ctx = svg.context;
      ctx.font = "italic bold 14px 'Helvetica Neue', Arial";
      ctx.textAlign = 'center';
      ctx.fillStyle = '#666'.toJS;
      ctx.translate(20, 30);
      ctx.rotate(-3.141592653589793 / 2);
      ctx.fillText('a < b & c', 0, 0);
      final text = parseSvg(svg.toSvg()).querySelector('text')!;
      expect(text.textContent, 'a < b & c');
      expect(text.getAttribute('font-family'), "'Helvetica Neue', Arial");
      expect(text.getAttribute('font-size'), '14');
      expect(text.getAttribute('font-style'), 'italic');
      expect(text.getAttribute('font-weight'), 'bold');
      expect(text.getAttribute('text-anchor'), 'middle');
      expect(text.getAttribute('fill'), '#666666');
      expect(text.getAttribute('transform'), 'matrix(0 -1 1 0 20 30)');
    });
  });

  group('Chart.toSvg', () {
    final cases = <String, Map<String, dynamic>>{
      'bar': _config('bar', <dynamic>[12, 19, 3, 5, 2]),
      'horizontalBar': _config('horizontalBar', <dynamic>[12, -19, 3, 5, 2]),
      'line': _config('line', <dynamic>[12, 19, 3, 5, 2], options: <String, dynamic>{
        'elements': <String, dynamic>{
          'line': <String, dynamic>{
            'borderDash': <dynamic>[5, 5],
          },
        },
      }),
      'radar': _config('radar', <dynamic>[12, 19, 3, 5, 2]),
      'pie': _config('pie', <dynamic>[12, 19, 3, 5, 2]),
      'pie (single 100% segment)': _config('pie', <dynamic>[42]),
      'doughnut': _config('doughnut', <dynamic>[12, 19, 3, 5, 2]),
      'polarArea': _config('polarArea', <dynamic>[12, 19, 3, 5, 2]),
    };

    cases.forEach((name, config) {
      test('renders a $name chart like the canvas', () async {
        final chart = acquireChart(config);
        final svg = chart.toSvg();
        final doc = parseSvg(svg);
        expect(doc.querySelector('parsererror'), isNull);
        expect(doc.querySelectorAll('text').length, greaterThan(0));
        final ratio = await svgDiffRatio(chart);
        expect(ratio, lessThan(0.0005), reason: '$name: ${(ratio * 100).toStringAsFixed(3)}% of the pixels differ');
      });
    });

    test('does not change the canvas nor the chart context', () {
      final chart = acquireChart(_config('bar', <dynamic>[1, 2, 3]));
      final ctx = chart.ctx;
      final before = canvasPixels(chart);
      chart.toSvg();
      expect(chart.ctx, same(ctx));
      for (final box in chart.boxes!) {
        expect((box as dynamic).ctx, same(ctx));
      }
      expect(canvasPixels(chart), before);
    });

    test('adds a background and excludes the tooltip by default', () {
      final chart = acquireChart(_config('bar', <dynamic>[1, 2, 3]));
      chart.tooltip!.$model!['opacity'] = 1;
      final doc = parseSvg(chart.toSvg(backgroundColor: 'white'));
      final first = doc.querySelector('svg > :not(defs)')!;
      expect(first.tagName, 'rect');
      expect(first.getAttribute('fill'), '#ffffff');
      expect(chart.tooltip!.$model!['opacity'], 1);
    });

    test('toSvgDataUrl', () {
      final chart = acquireChart(_config('bar', <dynamic>[1, 2, 3]));
      expect(chart.toSvgDataUrl(), startsWith('data:image/svg+xml;charset=utf-8,%3Csvg'));
    });
  });
}
