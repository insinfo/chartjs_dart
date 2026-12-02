@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/chart_test_utils.dart';
import '../support/pixelmatch.dart';
import 'svg_export_test.dart' show parseSvg, rasterizeSvg, svgDiffRatio;

typedef Drawing = void Function(web.CanvasRenderingContext2D ctx);

/// Draws [draw] on a canvas and on an [SvgContext]; returns the SVG and the
/// ratio of pixels that differ once the SVG is rasterized.
Future<(String, double)> compareDrawing(Drawing draw, {int width = 200, int height = 150}) async {
  final canvas = createCanvas(width, height);
  final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
  draw(ctx);
  final expected = Uint8List.fromList(ctx.getImageData(0, 0, width, height).data.toDart);

  final svgContext = SvgContext(width, height);
  draw(svgContext.context);
  final svg = svgContext.toSvg();
  final actual = await rasterizeSvg(svg, width, height);
  final count = pixelmatch(actual, expected, width, height, threshold: 0.1);
  return (svg, count / (width * height));
}

web.CanvasGradient linear(web.CanvasRenderingContext2D ctx) {
  final gradient = ctx.createLinearGradient(20, 0, 180, 0);
  gradient.addColorStop(0, 'red');
  gradient.addColorStop(0.5, '#ffcd56');
  gradient.addColorStop(1, 'rgb(54, 162, 235)');
  return gradient;
}

web.HTMLCanvasElement tile() {
  final canvas = createCanvas(10, 10);
  final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
  ctx.fillStyle = '#36a2eb'.toJS;
  ctx.fillRect(0, 0, 10, 10);
  ctx.fillStyle = '#ff6384'.toJS;
  ctx.fillRect(0, 0, 5, 5);
  ctx.fillRect(5, 5, 5, 5);
  return canvas;
}

/// A gradient created in another frame: its creation is not recorded.
Future<web.CanvasGradient> foreignGradient() async {
  final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement;
  final loaded = Completer<void>();
  iframe.onload = ((web.Event _) => loaded.complete()).toJS;
  web.document.body!.appendChild(iframe);
  await loaded.future;
  final doc = iframe.contentDocument!;
  final ctx = (doc.createElement('canvas') as web.HTMLCanvasElement).getContext('2d') as web.CanvasRenderingContext2D;
  final gradient = ctx.createLinearGradient(20, 0, 180, 0);
  gradient.addColorStop(0, 'green');
  gradient.addColorStop(1, 'blue');
  addTearDown(() => iframe.remove());
  return gradient;
}

void main() {
  setUpChartTests();
  setUpAll(installCanvasStyleRecorder);

  group('SVG export of gradients and patterns', () {
    test('linear gradient as <linearGradient>, under a transform', () async {
      final (svg, ratio) = await compareDrawing((ctx) {
        ctx.fillStyle = linear(ctx);
        ctx.fillRect(10, 10, 180, 50);
        ctx.translate(100, 110);
        ctx.rotate(math.pi / 8);
        ctx.beginPath();
        ctx.arc(0, 0, 30, 0, 2 * math.pi);
        ctx.fill();
      });
      final doc = parseSvg(svg);
      expect(doc.querySelectorAll('linearGradient').length, 2);
      expect(doc.querySelectorAll('linearGradient stop').length, 6);
      expect(doc.querySelector('image'), isNull, reason: 'vector, not raster');
      expect(ratio, lessThan(0.005));
    });

    test('radial gradient as <radialGradient> (focal circle inside)', () async {
      final (svg, ratio) = await compareDrawing((ctx) {
        final gradient = ctx.createRadialGradient(90, 70, 5, 100, 75, 70);
        gradient.addColorStop(0, 'white');
        gradient.addColorStop(1, '#4bc0c0');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, 200, 150);
      });
      final gradient = parseSvg(svg).querySelector('radialGradient')!;
      expect(gradient.getAttribute('fr'), '5');
      expect(ratio, lessThan(0.005));
    });

    test('radial gradient that SVG cannot express: embedded bitmap', () async {
      final (svg, ratio) = await compareDrawing((ctx) {
        final gradient = ctx.createRadialGradient(30, 75, 10, 150, 75, 30);
        gradient.addColorStop(0, 'red');
        gradient.addColorStop(1, 'blue');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, 200, 150);
      });
      final doc = parseSvg(svg);
      expect(doc.querySelector('radialGradient'), isNull);
      expect(doc.querySelector('pattern image'), isNotNull);
      expect(ratio, lessThan(0.005));
    });

    test('repeating pattern as <pattern>', () async {
      final source = tile();
      final (svg, ratio) = await compareDrawing((ctx) {
        ctx.fillStyle = ctx.createPattern(source, 'repeat')!;
        ctx.fillRect(10, 10, 180, 60);
        ctx.translate(3, 2);
        ctx.fillRect(10, 90, 100, 50);
      });
      final pattern = parseSvg(svg).querySelector('pattern')!;
      expect(pattern.getAttribute('width'), '10');
      expect(ratio, lessThan(0.005));
    });

    test('non-repeating pattern: embedded bitmap', () async {
      final source = tile();
      final (svg, ratio) = await compareDrawing((ctx) {
        ctx.fillStyle = ctx.createPattern(source, 'no-repeat')!;
        ctx.fillRect(0, 0, 200, 150);
      });
      expect(parseSvg(svg).querySelector('pattern')!.getAttribute('width'), '200');
      expect(ratio, lessThan(0.005));
    });

    test('rotated text and strokes painted with a gradient', () async {
      final (_, ratio) = await compareDrawing((ctx) {
        final gradient = linear(ctx);
        ctx.font = 'bold 28px Arial';
        ctx.fillStyle = gradient;
        ctx.strokeStyle = gradient;
        ctx.lineWidth = 6;
        ctx.strokeRect(15, 15, 170, 120);
        ctx.translate(100, 75);
        ctx.rotate(-0.3);
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText('Gradient', 0, 0);
      });
      expect(ratio, lessThan(0.005));
    });

    test('gradient whose creation was not recorded: embedded bitmap', () async {
      final gradient = await foreignGradient();
      final (svg, ratio) = await compareDrawing((ctx) {
        ctx.fillStyle = gradient;
        ctx.fillRect(10, 10, 180, 130);
      });
      expect(parseSvg(svg).querySelector('pattern image'), isNotNull);
      expect(ratio, lessThan(0.005));
    });

    test('chart with gradient and pattern backgrounds', () async {
      final canvas = createCanvas(10, 10);
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      final gradient = ctx.createLinearGradient(0, 0, 0, 400);
      gradient.addColorStop(0, 'rgba(255, 99, 132, 1)');
      gradient.addColorStop(1, 'rgba(54, 162, 235, 1)');
      final pattern = ctx.createPattern(tile(), 'repeat');

      final chart = acquireChart(<String, dynamic>{
        'type': 'bar',
        'data': <String, dynamic>{
          'labels': <dynamic>['a', 'b', 'c'],
          'datasets': <dynamic>[
            <String, dynamic>{'label': 'gradient', 'data': <dynamic>[3, 5, 2], 'backgroundColor': gradient},
            <String, dynamic>{'label': 'pattern', 'data': <dynamic>[4, 1, 6], 'backgroundColor': pattern},
          ],
        },
      });
      final doc = parseSvg(chart.toSvg());
      expect(doc.querySelector('linearGradient'), isNotNull);
      expect(doc.querySelector('pattern'), isNotNull);
      expect(await svgDiffRatio(chart), lessThan(0.0005));
    });
  });
}
