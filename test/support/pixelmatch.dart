// Port of mapbox `pixelmatch` (v5), the comparator Playwright's
// `toMatchSnapshot` uses for PNG snapshots (default `threshold: 0.2`,
// anti-aliased pixels are not counted).
//
// Platform agnostic: works on RGBA byte buffers in the VM and the browser.

import 'dart:math' as math;
import 'dart:typed_data';

/// Returns the number of mismatched pixels between [img1] and [img2]
/// (RGBA, `width * height * 4` bytes each). When [output] is given the diff
/// image is written into it.
int pixelmatch(
  Uint8List img1,
  Uint8List img2,
  int width,
  int height, {
  Uint8List? output,
  double threshold = 0.1,
  bool includeAA = false,
  double alpha = 0.1,
  List<int> aaColor = const [255, 255, 0],
  List<int> diffColor = const [255, 0, 0],
  List<int>? diffColorAlt,
  bool diffMask = false,
}) {
  if (img1.length != img2.length ||
      (output != null && output.length != img1.length)) {
    throw ArgumentError('Image sizes do not match.');
  }
  if (img1.length != width * height * 4) {
    throw ArgumentError('Image data size does not match width/height.');
  }

  final len = width * height;
  final a32 = img1.buffer.asUint32List(img1.offsetInBytes, len);
  final b32 = img2.buffer.asUint32List(img2.offsetInBytes, len);
  var identical = true;
  for (var i = 0; i < len; i++) {
    if (a32[i] != b32[i]) {
      identical = false;
      break;
    }
  }
  if (identical) {
    if (output != null && !diffMask) {
      for (var i = 0; i < len; i++) {
        _drawGrayPixel(img1, 4 * i, alpha, output);
      }
    }
    return 0;
  }

  // maximum acceptable square distance between two colors;
  // 35215 is the maximum possible value for the YIQ difference metric
  final maxDelta = 35215 * threshold * threshold;
  var diff = 0;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final pos = (y * width + x) * 4;
      final delta = _colorDelta(img1, img2, pos, pos, false);

      if (delta.abs() > maxDelta) {
        // check it's a real rendering difference or just anti-aliasing
        if (!includeAA &&
            (_antialiased(img1, x, y, width, height, img2) ||
                _antialiased(img2, x, y, width, height, img1))) {
          if (output != null && !diffMask) {
            _drawPixel(output, pos, aaColor[0], aaColor[1], aaColor[2]);
          }
        } else {
          if (output != null) {
            final c =
                delta < 0 && diffColorAlt != null ? diffColorAlt : diffColor;
            _drawPixel(output, pos, c[0], c[1], c[2]);
          }
          diff++;
        }
      } else if (output != null && !diffMask) {
        _drawGrayPixel(img1, pos, alpha, output);
      }
    }
  }
  return diff;
}

// check if a pixel is likely a part of anti-aliasing;
// based on "Anti-aliased Pixel and Intensity Slope Detector" paper by V. Vysniauskas, 2009
bool _antialiased(
    Uint8List img, int x1, int y1, int width, int height, Uint8List img2) {
  final x0 = math.max(x1 - 1, 0);
  final y0 = math.max(y1 - 1, 0);
  final x2 = math.min(x1 + 1, width - 1);
  final y2 = math.min(y1 + 1, height - 1);
  final pos = (y1 * width + x1) * 4;
  var zeroes = x1 == x0 || x1 == x2 || y1 == y0 || y1 == y2 ? 1 : 0;
  var min = 0.0;
  var max = 0.0;
  var minX = 0, minY = 0, maxX = 0, maxY = 0;

  // go through 8 adjacent pixels
  for (var x = x0; x <= x2; x++) {
    for (var y = y0; y <= y2; y++) {
      if (x == x1 && y == y1) continue;

      // brightness delta between the center pixel and adjacent one
      final delta = _colorDelta(img, img, pos, (y * width + x) * 4, true);

      // count the number of equal, darker and brighter adjacent pixels
      if (delta == 0) {
        zeroes++;
        // if found more than 2 equal siblings, it's definitely not anti-aliasing
        if (zeroes > 2) return false;

        // remember the darkest pixel
      } else if (delta < min) {
        min = delta;
        minX = x;
        minY = y;

        // remember the brightest pixel
      } else if (delta > max) {
        max = delta;
        maxX = x;
        maxY = y;
      }
    }
  }

  // if there are no both darker and brighter pixels among siblings, it's not anti-aliasing
  if (min == 0 || max == 0) return false;

  // if either the darkest or the brightest pixel has 3+ equal siblings in both images
  // (definitely not anti-aliased), this pixel is anti-aliased
  return (_hasManySiblings(img, minX, minY, width, height) &&
          _hasManySiblings(img2, minX, minY, width, height)) ||
      (_hasManySiblings(img, maxX, maxY, width, height) &&
          _hasManySiblings(img2, maxX, maxY, width, height));
}

// check if a pixel has 3+ adjacent pixels of the same color.
bool _hasManySiblings(Uint8List img, int x1, int y1, int width, int height) {
  final x0 = math.max(x1 - 1, 0);
  final y0 = math.max(y1 - 1, 0);
  final x2 = math.min(x1 + 1, width - 1);
  final y2 = math.min(y1 + 1, height - 1);
  final pos = (y1 * width + x1) * 4;
  var zeroes = x1 == x0 || x1 == x2 || y1 == y0 || y1 == y2 ? 1 : 0;

  // go through 8 adjacent pixels
  for (var x = x0; x <= x2; x++) {
    for (var y = y0; y <= y2; y++) {
      if (x == x1 && y == y1) continue;

      final pos2 = (y * width + x) * 4;
      if (img[pos] == img[pos2] &&
          img[pos + 1] == img[pos2 + 1] &&
          img[pos + 2] == img[pos2 + 2] &&
          img[pos + 3] == img[pos2 + 3]) {
        zeroes++;
      }

      if (zeroes > 2) return true;
    }
  }

  return false;
}

// calculate color difference according to the paper "Measuring perceived color difference
// using YIQ NTSC transmission color space in mobile applications" by Y. Kotsarenko and F. Ramos
double _colorDelta(Uint8List img1, Uint8List img2, int k, int m, bool yOnly) {
  double r1 = img1[k + 0].toDouble();
  double g1 = img1[k + 1].toDouble();
  double b1 = img1[k + 2].toDouble();
  double a1 = img1[k + 3].toDouble();

  double r2 = img2[m + 0].toDouble();
  double g2 = img2[m + 1].toDouble();
  double b2 = img2[m + 2].toDouble();
  double a2 = img2[m + 3].toDouble();

  if (a1 == a2 && r1 == r2 && g1 == g2 && b1 == b2) return 0;

  if (a1 < 255) {
    a1 /= 255;
    r1 = _blend(r1, a1);
    g1 = _blend(g1, a1);
    b1 = _blend(b1, a1);
  }

  if (a2 < 255) {
    a2 /= 255;
    r2 = _blend(r2, a2);
    g2 = _blend(g2, a2);
    b2 = _blend(b2, a2);
  }

  final y1 = _rgb2y(r1, g1, b1);
  final y2 = _rgb2y(r2, g2, b2);
  final y = y1 - y2;

  if (yOnly) return y; // brightness difference only

  final i = _rgb2i(r1, g1, b1) - _rgb2i(r2, g2, b2);
  final q = _rgb2q(r1, g1, b1) - _rgb2q(r2, g2, b2);

  final delta = 0.5053 * y * y + 0.299 * i * i + 0.1957 * q * q;

  // encode whether the pixel lightens or darkens in the sign
  return y1 > y2 ? -delta : delta;
}

double _rgb2y(double r, double g, double b) =>
    r * 0.29889531 + g * 0.58662247 + b * 0.11448223;
double _rgb2i(double r, double g, double b) =>
    r * 0.59597799 - g * 0.27417610 - b * 0.32180189;
double _rgb2q(double r, double g, double b) =>
    r * 0.21147017 - g * 0.52261711 + b * 0.31114694;

// blend semi-transparent color with white
double _blend(double c, double a) => 255 + (c - 255) * a;

void _drawPixel(Uint8List output, int pos, int r, int g, int b) {
  output[pos + 0] = r;
  output[pos + 1] = g;
  output[pos + 2] = b;
  output[pos + 3] = 255;
}

void _drawGrayPixel(Uint8List img, int i, double alpha, Uint8List output) {
  final r = img[i + 0];
  final g = img[i + 1];
  final b = img[i + 2];
  final val = _blend(_rgb2y(r.toDouble(), g.toDouble(), b.toDouble()),
          alpha * img[i + 3] / 255)
      .round();
  _drawPixel(output, i, val, val, val);
}

/// Result of a Playwright-like `toMatchSnapshot` comparison.
class SnapshotComparison {
  SnapshotComparison(this.diffPixels, this.totalPixels, {this.sizeMismatch});

  final int diffPixels;
  final int totalPixels;

  /// Non-null when the sizes differ (`'WxH vs WxH'`).
  final String? sizeMismatch;

  double get ratio => totalPixels == 0 ? 0 : diffPixels / totalPixels;

  /// Playwright: fails when `diffPixels > maxDiffPixelRatio * totalPixels`.
  bool passes(double maxDiffPixelRatio) =>
      sizeMismatch == null && ratio <= maxDiffPixelRatio;

  @override
  String toString() => sizeMismatch != null
      ? 'size mismatch: $sizeMismatch'
      : '$diffPixels/$totalPixels pixels differ '
          '(ratio ${ratio.toStringAsFixed(5)})';
}

/// Compares two RGBA images the way Playwright's image comparator does
/// (`pixelmatch` with `threshold: 0.2`).
SnapshotComparison compareRgba(
  Uint8List actual,
  int actualWidth,
  int actualHeight,
  Uint8List expected,
  int expectedWidth,
  int expectedHeight, {
  double threshold = 0.2,
}) {
  if (actualWidth != expectedWidth || actualHeight != expectedHeight) {
    return SnapshotComparison(0, expectedWidth * expectedHeight,
        sizeMismatch:
            '${actualWidth}x$actualHeight vs ${expectedWidth}x$expectedHeight');
  }
  final diff = pixelmatch(Uint8List.fromList(actual),
      Uint8List.fromList(expected), actualWidth, actualHeight,
      threshold: threshold);
  return SnapshotComparison(diff, actualWidth * actualHeight);
}
