// Records how canvas gradients and patterns are created, so that the SVG
// export can write them as SVG paint servers (see `svg_context.dart`).
//
// `CanvasGradient` and `CanvasPattern` are opaque: their geometry, color stops
// and source image can't be read back. The creation methods of the 2D
// contexts (`createLinearGradient`, `createRadialGradient`, `createPattern`)
// and `CanvasGradient.addColorStop` / `CanvasPattern.setTransform` are wrapped
// (once, when the library is initialized) to keep a description of each
// object. The wrappers call the original methods first, so the behavior of
// the canvas is unchanged.
//
// Gradients and patterns created before the recorder is installed (or by
// another frame) are still exported exactly, as an embedded bitmap: see
// `SvgContext`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Description of a recorded `CanvasGradient` or `CanvasPattern`.
sealed class CanvasStyleDefinition {}

/// A `createLinearGradient(x0, y0, x1, y1)` gradient.
class LinearGradientDefinition extends CanvasStyleDefinition {
  LinearGradientDefinition(this.x0, this.y0, this.x1, this.y1);

  final double x0, y0, x1, y1;

  /// `(offset, color)` pairs, in the order of `addColorStop` calls.
  final List<(double, String)> stops = <(double, String)>[];
}

/// A `createRadialGradient(x0, y0, r0, x1, y1, r1)` gradient.
class RadialGradientDefinition extends CanvasStyleDefinition {
  RadialGradientDefinition(this.x0, this.y0, this.r0, this.x1, this.y1, this.r1);

  final double x0, y0, r0, x1, y1, r1;

  /// `(offset, color)` pairs, in the order of `addColorStop` calls.
  final List<(double, String)> stops = <(double, String)>[];
}

/// A `createPattern(image, repetition)` pattern.
class PatternDefinition extends CanvasStyleDefinition {
  PatternDefinition(this.href, this.width, this.height, this.repetition);

  /// The source image (a `data:` URL for canvases, else the image URL), as
  /// it was when the pattern was created.
  final String? href;
  final double width, height;

  /// `repeat`, `repeat-x`, `repeat-y` or `no-repeat`.
  final String repetition;

  /// Whether `setTransform()` was called on the pattern.
  bool transformed = false;
}

final Expando<CanvasStyleDefinition> _definitions = Expando<CanvasStyleDefinition>('chartjsSvgStyle');
bool _installed = false;

/// The recorded description of a gradient or pattern, if any.
CanvasStyleDefinition? canvasStyleDefinition(JSAny? style) {
  if (style == null || !style.typeofEquals('object')) {
    return null;
  }
  return _definitions[style as Object];
}

double _d(JSAny? v) => v != null && v.typeofEquals('number') ? (v as JSNumber).toDartDouble : double.nan;

/// Wraps the canvas gradient / pattern methods to record their parameters.
/// Idempotent; called when the library is initialized.
void installCanvasStyleRecorder() {
  if (_installed) {
    return;
  }
  _installed = true;

  for (final name in ['CanvasRenderingContext2D', 'OffscreenCanvasRenderingContext2D']) {
    final ctor = globalContext.getProperty<JSAny?>(name.toJS);
    if (ctor == null) {
      continue;
    }
    final proto = (ctor as JSObject).getProperty<JSObject>('prototype'.toJS);

    final linear = proto.getProperty<JSFunction?>('createLinearGradient'.toJS);
    if (linear != null) {
      proto.setProperty(
          'createLinearGradient'.toJS,
          ((JSObject self, JSAny? x0, JSAny? y0, JSAny? x1, JSAny? y1) {
            final gradient = linear.callAsFunction(self, x0, y0, x1, y1);
            if (gradient != null) {
              _definitions[gradient as Object] = LinearGradientDefinition(_d(x0), _d(y0), _d(x1), _d(y1));
            }
            return gradient;
          }).toJSCaptureThis);
    }

    final radial = proto.getProperty<JSFunction?>('createRadialGradient'.toJS);
    if (radial != null) {
      proto.setProperty(
          'createRadialGradient'.toJS,
          ((JSObject self, JSAny? x0, JSAny? y0, JSAny? r0, JSAny? x1, JSAny? y1, JSAny? r1) {
            final gradient = radial.callMethodVarArgs<JSAny?>('call'.toJS, [self, x0, y0, r0, x1, y1, r1]);
            if (gradient != null) {
              _definitions[gradient as Object] =
                  RadialGradientDefinition(_d(x0), _d(y0), _d(r0), _d(x1), _d(y1), _d(r1));
            }
            return gradient;
          }).toJSCaptureThis);
    }

    final pattern = proto.getProperty<JSFunction?>('createPattern'.toJS);
    if (pattern != null) {
      proto.setProperty(
          'createPattern'.toJS,
          ((JSObject self, JSAny? image, JSAny? repetition) {
            final result = pattern.callAsFunction(self, image, repetition);
            if (result != null && image != null) {
              final definition = _describePattern(image as JSObject, repetition);
              if (definition != null) {
                _definitions[result as Object] = definition;
              }
            }
            return result;
          }).toJSCaptureThis);
    }
  }

  final gradientCtor = globalContext.getProperty<JSAny?>('CanvasGradient'.toJS);
  if (gradientCtor != null) {
    final proto = (gradientCtor as JSObject).getProperty<JSObject>('prototype'.toJS);
    final addColorStop = proto.getProperty<JSFunction>('addColorStop'.toJS);
    proto.setProperty(
        'addColorStop'.toJS,
        ((JSObject self, JSAny? offset, JSAny? color) {
          addColorStop.callAsFunction(self, offset, color); // throws on invalid values
          final definition = _definitions[self];
          final stop = (_d(offset), _colorString(color));
          if (definition is LinearGradientDefinition) {
            definition.stops.add(stop);
          } else if (definition is RadialGradientDefinition) {
            definition.stops.add(stop);
          }
        }).toJSCaptureThis);
  }

  final patternCtor = globalContext.getProperty<JSAny?>('CanvasPattern'.toJS);
  if (patternCtor != null) {
    final proto = (patternCtor as JSObject).getProperty<JSObject>('prototype'.toJS);
    final setTransform = proto.getProperty<JSFunction?>('setTransform'.toJS);
    if (setTransform != null) {
      proto.setProperty(
          'setTransform'.toJS,
          ((JSObject self, JSAny? matrix) {
            setTransform.callAsFunction(self, matrix);
            final definition = _definitions[self];
            if (definition is PatternDefinition) {
              definition.transformed = true;
            }
          }).toJSCaptureThis);
    }
  }
}

String _colorString(JSAny? color) {
  if (color != null && color.typeofEquals('string')) {
    return (color as JSString).toDart;
  }
  return color == null ? 'undefined' : (color as JSObject).callMethod<JSString>('toString'.toJS).toDart;
}

PatternDefinition? _describePattern(JSObject image, JSAny? repetition) {
  final rep = repetition == null || !repetition.typeofEquals('string') || (repetition as JSString).toDart.isEmpty
      ? 'repeat'
      : repetition.toDart;

  double size(String a, String b) {
    final v = _d(image.getProperty(a.toJS));
    return v.isNaN || v == 0 ? _d(image.getProperty(b.toJS)) : v;
  }

  final width = size('naturalWidth', 'width');
  final height = size('naturalHeight', 'height');
  if (width.isNaN || height.isNaN || width <= 0 || height <= 0) {
    return null;
  }

  String? href;
  try {
    // A snapshot, like the pattern itself (a canvas may be redrawn later).
    final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement
      ..width = width.ceil()
      ..height = height.ceil();
    (canvas.getContext('2d') as web.CanvasRenderingContext2D).drawImage(image, 0, 0);
    href = canvas.toDataURL();
  } catch (_) {
    // Cross-origin image: keep its URL.
    final src = image.getProperty<JSAny?>('src'.toJS);
    href = src != null && src.typeofEquals('string') ? (src as JSString).toDart : null;
  }
  return PatternDefinition(href, width, height, rep);
}
