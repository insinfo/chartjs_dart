// SVG export (not part of Chart.js 2.6.0).
//
// Implements upstream feature request chartjs/Chart.js#11237 ("please
// implement a way to export Charts to SVG using svgcanvas"): instead of
// wrapping the chart's canvas context with canvas2svg/svgcanvas (which
// interferes with the canvas rendering), [SvgContext] is a separate,
// self-contained implementation of the subset of `CanvasRenderingContext2D`
// used by Chart.js, recording the drawing as SVG elements. `chart.toSvg()`
// (see `chart_svg.dart`) renders the current state of a chart into it, so the
// canvas itself is never touched.
//
// The context is exposed to the drawing code as a real JS object (through
// `createJSInteropWrapper`), so it can be used wherever a
// `web.CanvasRenderingContext2D` is expected.
//
// Coordinates: path commands are transformed by the current transformation
// matrix when they are added (like the canvas does), so `<path>` elements are
// written in SVG user units (CSS pixels) without `transform`; texts and images
// keep their own `transform="matrix(...)"`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../color/color.dart';

class _Matrix {
  _Matrix([this.a = 1, this.b = 0, this.c = 0, this.d = 1, this.e = 0, this.f = 0]);

  double a, b, c, d, e, f;

  _Matrix copy() => _Matrix(a, b, c, d, e, f);

  /// this = this × [a2 b2 c2 d2 e2 f2]
  void multiply(double a2, double b2, double c2, double d2, double e2, double f2) {
    final na = a * a2 + c * b2;
    final nb = b * a2 + d * b2;
    final nc = a * c2 + c * d2;
    final nd = b * c2 + d * d2;
    final ne = a * e2 + c * f2 + e;
    final nf = b * e2 + d * f2 + f;
    a = na;
    b = nb;
    c = nc;
    d = nd;
    e = ne;
    f = nf;
  }

  double x(double px, double py) => a * px + c * py + e;
  double y(double px, double py) => b * px + d * py + f;

  double get determinant => a * d - b * c;

  /// Scale factor of the transform, used for line widths and radii.
  double get scaleFactor => math.sqrt(determinant.abs());

  bool get isIdentity => a == 1 && b == 0 && c == 0 && d == 1 && e == 0 && f == 0;
}

class _State {
  _State();

  _State.from(_State o)
      : fillStyle = o.fillStyle,
        strokeStyle = o.strokeStyle,
        lineWidth = o.lineWidth,
        lineCap = o.lineCap,
        lineJoin = o.lineJoin,
        miterLimit = o.miterLimit,
        lineDash = List<double>.of(o.lineDash),
        lineDashOffset = o.lineDashOffset,
        globalAlpha = o.globalAlpha,
        globalCompositeOperation = o.globalCompositeOperation,
        font = o.font,
        textAlign = o.textAlign,
        textBaseline = o.textBaseline,
        matrix = o.matrix.copy();

  /// A CSS color string, or a [JSAny] style this context can't convert
  /// (gradient or pattern created by another context).
  Object fillStyle = '#000000';
  Object strokeStyle = '#000000';
  double lineWidth = 1;
  String lineCap = 'butt';
  String lineJoin = 'miter';
  double miterLimit = 10;
  List<double> lineDash = <double>[];
  double lineDashOffset = 0;
  double globalAlpha = 1;
  String globalCompositeOperation = 'source-over';
  String font = '10px sans-serif';
  String textAlign = 'start';
  String textBaseline = 'alphabetic';
  _Matrix matrix = _Matrix();

  /// Number of `<g clip-path>` groups opened while this state was current.
  int openGroups = 0;
}

class _Node {
  _Node(this.tag, [Map<String, String>? attrs]) : attrs = attrs ?? <String, String>{};

  final String tag;
  final Map<String, String> attrs;
  final List<_Node> children = <_Node>[];
  String? text;

  void write(StringBuffer out) {
    out
      ..write('<')
      ..write(tag);
    attrs.forEach((key, value) {
      out
        ..write(' ')
        ..write(key)
        ..write('="')
        ..write(_escape(value))
        ..write('"');
    });
    if (children.isEmpty && text == null) {
      out.write('/>');
      return;
    }
    out.write('>');
    if (text != null) {
      out.write(_escape(text!));
    }
    for (final child in children) {
      child.write(out);
    }
    out
      ..write('</')
      ..write(tag)
      ..write('>');
  }
}

String _escape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _n(double v) {
  if (v == v.roundToDouble()) {
    return v.toInt().toString();
  }
  var s = v.toStringAsFixed(3);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  if (s.endsWith('.')) {
    s = s.substring(0, s.length - 1);
  }
  return s == '-0' ? '0' : s;
}

double? _num(JSAny? value) {
  if (value == null || !value.typeofEquals('number')) {
    return null;
  }
  final v = (value as JSNumber).toDartDouble;
  return v.isFinite ? v : null;
}

String? _str(JSAny? value) {
  if (value == null) {
    return null;
  }
  if (value.typeofEquals('string')) {
    return (value as JSString).toDart;
  }
  return null;
}

/// A `CanvasRenderingContext2D` look-alike that records the drawing as SVG.
///
/// ```dart
/// final svgContext = SvgContext(400, 300);
/// final ctx = svgContext.context; // a web.CanvasRenderingContext2D
/// ctx.fillStyle = 'red'.toJS;
/// ctx.fillRect(10, 10, 100, 50);
/// print(svgContext.toSvg());
/// ```
///
/// Supported: styles given as CSS colors (`fillStyle`, `strokeStyle`,
/// `globalAlpha`), line styles (`lineWidth`, `lineCap`, `lineJoin`,
/// `miterLimit`, `setLineDash`, `lineDashOffset`), paths (`beginPath`,
/// `moveTo`, `lineTo`, `quadraticCurveTo`, `bezierCurveTo`, `arc`, `rect`,
/// `closePath`, `fill`, `stroke`, `clip`), rectangles (`fillRect`,
/// `strokeRect`, `clearRect` of the whole surface), texts (`fillText`,
/// `strokeText`, `measureText`, `font`, `textAlign`, `textBaseline`),
/// transforms and `save`/`restore`, and `drawImage` of images and canvases.
/// Gradients and patterns created by another context can't be read back:
/// they are drawn with [fallbackColor].
class SvgContext {
  SvgContext(this.width, this.height, {this.canvas, this.fallbackColor = '#000000'});

  /// Width of the SVG surface, in CSS pixels.
  final num width;

  /// Height of the SVG surface, in CSS pixels.
  final num height;

  /// Value of the `canvas` property of the context (the chart's canvas).
  final web.HTMLCanvasElement? canvas;

  /// Color used for styles that can't be converted (gradients, patterns).
  final String fallbackColor;

  _State _state = _State();
  final List<_State> _stack = <_State>[];

  final _Node _defs = _Node('defs');
  final _Node _root = _Node('g');
  late final List<_Node> _containers = <_Node>[_root];
  int _clipCount = 0;

  // Current path, in SVG user units.
  final StringBuffer _path = StringBuffer();
  bool _hasCurrentPoint = false;

  web.CanvasRenderingContext2D? _context;
  static web.CanvasRenderingContext2D? _measureContext;

  /// This context as a `CanvasRenderingContext2D` (a JS object whose
  /// properties and methods are implemented by this instance).
  web.CanvasRenderingContext2D get context =>
      _context ??= createJSInteropWrapper<SvgContext>(this) as web.CanvasRenderingContext2D;

  /// The drawing as an SVG document.
  ///
  /// [backgroundColor], when given, fills the whole surface first.
  String toSvg({String? backgroundColor}) {
    final svg = _Node('svg', <String, String>{
      'xmlns': 'http://www.w3.org/2000/svg',
      'xmlns:xlink': 'http://www.w3.org/1999/xlink',
      'version': '1.1',
      'width': _n(width.toDouble()),
      'height': _n(height.toDouble()),
      'viewBox': '0 0 ${_n(width.toDouble())} ${_n(height.toDouble())}',
    });
    if (_defs.children.isNotEmpty) {
      svg.children.add(_defs);
    }
    if (backgroundColor != null) {
      final rect = _Node('rect', <String, String>{
        'x': '0',
        'y': '0',
        'width': _n(width.toDouble()),
        'height': _n(height.toDouble()),
      });
      _applyPaint(rect, 'fill', backgroundColor, 1);
      svg.children.add(rect);
    }
    svg.children.addAll(_root.children);
    final out = StringBuffer();
    svg.write(out);
    return out.toString();
  }

  _Node get _container => _containers.last;

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  @JSExport()
  void save() {
    _stack.add(_state);
    _state = _State.from(_state);
  }

  @JSExport()
  void restore() {
    if (_stack.isEmpty) {
      return;
    }
    for (var i = 0; i < _state.openGroups; ++i) {
      _containers.removeLast();
    }
    _state = _stack.removeLast();
  }

  @JSExport()
  JSAny get fillStyle => _styleToJS(_state.fillStyle);

  @JSExport()
  set fillStyle(JSAny? value) {
    final style = _readStyle(value);
    if (style != null) {
      _state.fillStyle = style;
    }
  }

  @JSExport()
  JSAny get strokeStyle => _styleToJS(_state.strokeStyle);

  @JSExport()
  set strokeStyle(JSAny? value) {
    final style = _readStyle(value);
    if (style != null) {
      _state.strokeStyle = style;
    }
  }

  @JSExport()
  JSAny get lineWidth => _state.lineWidth.toJS;

  @JSExport()
  set lineWidth(JSAny? value) {
    final v = _num(value);
    if (v != null && v > 0) {
      _state.lineWidth = v;
    }
  }

  @JSExport()
  JSAny get lineCap => _state.lineCap.toJS;

  @JSExport()
  set lineCap(JSAny? value) {
    final v = _str(value);
    if (v == 'butt' || v == 'round' || v == 'square') {
      _state.lineCap = v!;
    }
  }

  @JSExport()
  JSAny get lineJoin => _state.lineJoin.toJS;

  @JSExport()
  set lineJoin(JSAny? value) {
    final v = _str(value);
    if (v == 'miter' || v == 'round' || v == 'bevel') {
      _state.lineJoin = v!;
    }
  }

  @JSExport()
  JSAny get miterLimit => _state.miterLimit.toJS;

  @JSExport()
  set miterLimit(JSAny? value) {
    final v = _num(value);
    if (v != null && v > 0) {
      _state.miterLimit = v;
    }
  }

  @JSExport()
  JSAny get lineDashOffset => _state.lineDashOffset.toJS;

  @JSExport()
  set lineDashOffset(JSAny? value) {
    final v = _num(value);
    if (v != null) {
      _state.lineDashOffset = v;
    }
  }

  @JSExport()
  void setLineDash(JSAny? segments) {
    if (segments == null || !(segments as JSObject).has('length')) {
      return;
    }
    final list = <double>[];
    final length = _num(segments.getProperty('length'.toJS)) ?? 0;
    for (var i = 0; i < length; ++i) {
      final v = _num(segments.getProperty(i.toJS));
      if (v == null || v < 0) {
        return; // invalid: ignored, like the canvas
      }
      list.add(v);
    }
    _state.lineDash = list.length.isOdd ? <double>[...list, ...list] : list;
  }

  @JSExport()
  JSArray<JSNumber> getLineDash() => <JSNumber>[for (final v in _state.lineDash) v.toJS].toJS;

  @JSExport()
  JSAny get globalAlpha => _state.globalAlpha.toJS;

  @JSExport()
  set globalAlpha(JSAny? value) {
    final v = _num(value);
    if (v != null && v >= 0 && v <= 1) {
      _state.globalAlpha = v;
    }
  }

  @JSExport()
  JSAny get globalCompositeOperation => _state.globalCompositeOperation.toJS;

  @JSExport()
  set globalCompositeOperation(JSAny? value) {
    final v = _str(value);
    if (v != null) {
      _state.globalCompositeOperation = v;
    }
  }

  @JSExport()
  JSAny get font => _state.font.toJS;

  @JSExport()
  set font(JSAny? value) {
    final v = _str(value);
    if (v != null && _parseFont(v) != null) {
      _state.font = v;
    }
  }

  @JSExport()
  JSAny get textAlign => _state.textAlign.toJS;

  @JSExport()
  set textAlign(JSAny? value) {
    final v = _str(value);
    if (const ['start', 'end', 'left', 'right', 'center'].contains(v)) {
      _state.textAlign = v!;
    }
  }

  @JSExport()
  JSAny get textBaseline => _state.textBaseline.toJS;

  @JSExport()
  set textBaseline(JSAny? value) {
    final v = _str(value);
    if (const ['top', 'hanging', 'middle', 'alphabetic', 'ideographic', 'bottom'].contains(v)) {
      _state.textBaseline = v!;
    }
  }

  @JSExport('canvas')
  web.HTMLCanvasElement? get canvasElement => canvas;

  // ---------------------------------------------------------------------------
  // Transforms
  // ---------------------------------------------------------------------------

  @JSExport()
  void translate(num x, num y) {
    if (!x.isFinite || !y.isFinite) return;
    _state.matrix.multiply(1, 0, 0, 1, x.toDouble(), y.toDouble());
  }

  @JSExport()
  void rotate(num angle) {
    if (!angle.isFinite) return;
    final cos = math.cos(angle), sin = math.sin(angle);
    _state.matrix.multiply(cos, sin, -sin, cos, 0, 0);
  }

  @JSExport()
  void scale(num x, num y) {
    if (!x.isFinite || !y.isFinite) return;
    _state.matrix.multiply(x.toDouble(), 0, 0, y.toDouble(), 0, 0);
  }

  @JSExport()
  void transform(num a, num b, num c, num d, num e, num f) {
    if (![a, b, c, d, e, f].every((v) => v.isFinite)) return;
    _state.matrix.multiply(a.toDouble(), b.toDouble(), c.toDouble(), d.toDouble(), e.toDouble(), f.toDouble());
  }

  @JSExport()
  void setTransform(JSAny? a, [JSAny? b, JSAny? c, JSAny? d, JSAny? e, JSAny? f]) {
    final values = [_num(a), _num(b), _num(c), _num(d), _num(e), _num(f)];
    if (values.any((v) => v == null)) {
      if (a == null) resetTransform();
      return;
    }
    _state.matrix = _Matrix(values[0]!, values[1]!, values[2]!, values[3]!, values[4]!, values[5]!);
  }

  @JSExport()
  void resetTransform() {
    _state.matrix = _Matrix();
  }

  // ---------------------------------------------------------------------------
  // Paths
  // ---------------------------------------------------------------------------

  @JSExport()
  void beginPath() {
    _path.clear();
    _hasCurrentPoint = false;
  }

  void _moveToDevice(double x, double y) {
    _path.write('M${_n(x)} ${_n(y)}');
    _hasCurrentPoint = true;
  }

  void _lineToDevice(double x, double y) {
    _path.write('L${_n(x)} ${_n(y)}');
  }

  @JSExport()
  void moveTo(num x, num y) {
    if (!x.isFinite || !y.isFinite) return;
    final m = _state.matrix;
    _moveToDevice(m.x(x.toDouble(), y.toDouble()), m.y(x.toDouble(), y.toDouble()));
  }

  @JSExport()
  void lineTo(num x, num y) {
    if (!x.isFinite || !y.isFinite) return;
    final m = _state.matrix;
    final dx = m.x(x.toDouble(), y.toDouble()), dy = m.y(x.toDouble(), y.toDouble());
    if (!_hasCurrentPoint) {
      _moveToDevice(dx, dy);
    } else {
      _lineToDevice(dx, dy);
    }
  }

  @JSExport()
  void quadraticCurveTo(num cpx, num cpy, num x, num y) {
    if (![cpx, cpy, x, y].every((v) => v.isFinite)) return;
    final m = _state.matrix;
    final cx = m.x(cpx.toDouble(), cpy.toDouble()), cy = m.y(cpx.toDouble(), cpy.toDouble());
    if (!_hasCurrentPoint) {
      _moveToDevice(cx, cy);
    }
    final ex = m.x(x.toDouble(), y.toDouble()), ey = m.y(x.toDouble(), y.toDouble());
    _path.write('Q${_n(cx)} ${_n(cy)} ${_n(ex)} ${_n(ey)}');
  }

  @JSExport()
  void bezierCurveTo(num cp1x, num cp1y, num cp2x, num cp2y, num x, num y) {
    if (![cp1x, cp1y, cp2x, cp2y, x, y].every((v) => v.isFinite)) return;
    final m = _state.matrix;
    final c1x = m.x(cp1x.toDouble(), cp1y.toDouble()), c1y = m.y(cp1x.toDouble(), cp1y.toDouble());
    if (!_hasCurrentPoint) {
      _moveToDevice(c1x, c1y);
    }
    final c2x = m.x(cp2x.toDouble(), cp2y.toDouble()), c2y = m.y(cp2x.toDouble(), cp2y.toDouble());
    final ex = m.x(x.toDouble(), y.toDouble()), ey = m.y(x.toDouble(), y.toDouble());
    _path.write('C${_n(c1x)} ${_n(c1y)} ${_n(c2x)} ${_n(c2y)} ${_n(ex)} ${_n(ey)}');
  }

  /// Canvas `arc()`, following the HTML spec: a full circle when the sweep
  /// is at least 2π; otherwise the arc from `startAngle` to `endAngle`, in the
  /// given direction. Arcs are written as (at most) two SVG arc commands of at
  /// most π each, so that nearly complete circles (a single 100% doughnut
  /// segment, whose start and end points coincide) don't vanish in SVG.
  @JSExport()
  void arc(num x, num y, num radius, num startAngle, num endAngle, [bool? anticlockwise]) {
    if (![x, y, radius, startAngle, endAngle].every((v) => v.isFinite)) return;
    if (radius < 0) {
      throw web.DOMException('The radius provided ($radius) is negative.', 'IndexSizeError');
    }
    final ccw = anticlockwise ?? false;
    final cx = x.toDouble(), cy = y.toDouble(), r = radius.toDouble();
    final sa = startAngle.toDouble(), ea = endAngle.toDouble();
    const tau = 2 * math.pi;

    double sweep; // signed, user space
    if (!ccw && ea - sa >= tau) {
      sweep = tau;
    } else if (ccw && sa - ea >= tau) {
      sweep = -tau;
    } else {
      var delta = (ea - sa) % tau; // [0, 2π)
      if (ccw) {
        delta = delta == 0 ? 0 : delta - tau; // (-2π, 0]
      }
      sweep = delta;
    }

    final m = _state.matrix;
    double px(double angle) => m.x(cx + r * math.cos(angle), cy + r * math.sin(angle));
    double py(double angle) => m.y(cx + r * math.cos(angle), cy + r * math.sin(angle));

    final sx = px(sa), sy = py(sa);
    if (!_hasCurrentPoint) {
      _moveToDevice(sx, sy);
    } else {
      _lineToDevice(sx, sy);
    }
    if (sweep == 0 || r == 0) {
      return;
    }

    final rr = r * m.scaleFactor;
    // Canvas clockwise == SVG positive-angle direction (y axis down), unless
    // the transform mirrors the drawing.
    final positive = (sweep > 0) != (m.determinant < 0);
    final flag = positive ? 1 : 0;
    final mid = sa + sweep / 2;
    final end = sa + sweep;
    final mx = px(mid), my = py(mid), ex = px(end), ey = py(end);
    _path
      ..write('A${_n(rr)} ${_n(rr)} 0 0 $flag ${_n(mx)} ${_n(my)}')
      ..write('A${_n(rr)} ${_n(rr)} 0 0 $flag ${_n(ex)} ${_n(ey)}');
  }

  @JSExport()
  void rect(num x, num y, num w, num h) {
    if (![x, y, w, h].every((v) => v.isFinite)) return;
    _rectPath(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble(), _path);
    _hasCurrentPoint = true;
  }

  void _rectPath(double x, double y, double w, double h, StringBuffer out) {
    final m = _state.matrix;
    final corners = [
      [x, y],
      [x + w, y],
      [x + w, y + h],
      [x, y + h],
    ];
    for (var i = 0; i < corners.length; ++i) {
      final c = corners[i];
      out.write('${i == 0 ? 'M' : 'L'}${_n(m.x(c[0], c[1]))} ${_n(m.y(c[0], c[1]))}');
    }
    out.write('Z');
  }

  @JSExport()
  void closePath() {
    if (!_hasCurrentPoint) return;
    _path.write('Z');
  }

  @JSExport()
  void fill([JSAny? fillRule]) {
    if (_path.isEmpty) return;
    _fillPath(_path.toString(), _str(fillRule));
  }

  @JSExport()
  void stroke() {
    if (_path.isEmpty) return;
    _strokePath(_path.toString());
  }

  @JSExport()
  void clip([JSAny? fillRule]) {
    final id = 'chartjs-clip-${++_clipCount}';
    final clipPath = _Node('clipPath', <String, String>{'id': id, 'clipPathUnits': 'userSpaceOnUse'});
    final shape = _Node('path', <String, String>{'d': _path.isEmpty ? 'M0 0Z' : _path.toString()});
    if (_str(fillRule) == 'evenodd') {
      shape.attrs['clip-rule'] = 'evenodd';
    }
    clipPath.children.add(shape);
    _defs.children.add(clipPath);
    final group = _Node('g', <String, String>{'clip-path': 'url(#$id)'});
    _container.children.add(group);
    _containers.add(group);
    _state.openGroups++;
  }

  @JSExport()
  void fillRect(num x, num y, num w, num h) {
    if (![x, y, w, h].every((v) => v.isFinite) || w == 0 || h == 0) return;
    final d = StringBuffer();
    _rectPath(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble(), d);
    _fillPath(d.toString(), null);
  }

  @JSExport()
  void strokeRect(num x, num y, num w, num h) {
    if (![x, y, w, h].every((v) => v.isFinite)) return;
    final d = StringBuffer();
    _rectPath(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble(), d);
    _strokePath(d.toString());
  }

  /// Clearing the whole surface (what Chart.js does before each frame)
  /// removes everything drawn so far; partial clears can't be represented
  /// with SVG shapes and are ignored.
  @JSExport()
  void clearRect(num x, num y, num w, num h) {
    if (![x, y, w, h].every((v) => v.isFinite)) return;
    final m = _state.matrix;
    final xs = [m.x(x.toDouble(), y.toDouble()), m.x((x + w).toDouble(), (y + h).toDouble())];
    final ys = [m.y(x.toDouble(), y.toDouble()), m.y((x + w).toDouble(), (y + h).toDouble())];
    final covers = xs.reduce(math.min) <= 0 &&
        ys.reduce(math.min) <= 0 &&
        xs.reduce(math.max) >= width &&
        ys.reduce(math.max) >= height;
    if (covers && _containers.length == 1) {
      _root.children.clear();
      _defs.children.clear();
    }
  }

  void _fillPath(String d, String? fillRule) {
    final node = _Node('path', <String, String>{'d': d});
    _applyPaint(node, 'fill', _state.fillStyle, _state.globalAlpha);
    if (fillRule == 'evenodd') {
      node.attrs['fill-rule'] = 'evenodd';
    }
    node.attrs['stroke'] = 'none';
    _container.children.add(node);
  }

  void _strokePath(String d) {
    final node = _Node('path', <String, String>{'d': d, 'fill': 'none'});
    _applyPaint(node, 'stroke', _state.strokeStyle, _state.globalAlpha);
    _applyLineStyle(node, _state.matrix.scaleFactor);
    _container.children.add(node);
  }

  void _applyLineStyle(_Node node, double scale) {
    final s = _state;
    node.attrs['stroke-width'] = _n(s.lineWidth * scale);
    if (s.lineCap != 'butt') node.attrs['stroke-linecap'] = s.lineCap;
    if (s.lineJoin != 'miter') node.attrs['stroke-linejoin'] = s.lineJoin;
    if (s.miterLimit != 10) node.attrs['stroke-miterlimit'] = _n(s.miterLimit);
    if (s.lineDash.isNotEmpty) {
      node.attrs['stroke-dasharray'] = s.lineDash.map((v) => _n(v * scale)).join(',');
      if (s.lineDashOffset != 0) {
        node.attrs['stroke-dashoffset'] = _n(s.lineDashOffset * scale);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------------

  @JSExport()
  void fillText(JSAny? text, num x, num y, [num? maxWidth]) {
    _text(text, x, y, stroke: false);
  }

  @JSExport()
  void strokeText(JSAny? text, num x, num y, [num? maxWidth]) {
    _text(text, x, y, stroke: true);
  }

  @JSExport()
  web.TextMetrics measureText(JSAny? text) {
    final ctx = _measureContext ??=
        (web.document.createElement('canvas') as web.HTMLCanvasElement).getContext('2d') as web.CanvasRenderingContext2D;
    ctx.font = _state.font;
    ctx.textBaseline = 'alphabetic';
    return ctx.measureText(_jsString(text));
  }

  /// Vertical distance from the `textBaseline` line to the alphabetic
  /// baseline (where SVG places the text), measured by a real canvas.
  double _baselineOffset(String text) {
    final baseline = _state.textBaseline;
    if (baseline == 'alphabetic') return 0;
    final ctx = _measureContext ??=
        (web.document.createElement('canvas') as web.HTMLCanvasElement).getContext('2d') as web.CanvasRenderingContext2D;
    ctx.font = _state.font;
    ctx.textBaseline = baseline;
    final metrics = ctx.measureText(text);
    // `alphabeticBaseline`: distance from the `textBaseline` line to the
    // alphabetic baseline, negative when the latter is below.
    final alphabetic = _num((metrics as JSObject).getProperty('alphabeticBaseline'.toJS));
    if (alphabetic != null) {
      return -alphabetic;
    }
    // Fallback for browsers without `alphabeticBaseline`.
    final ascent = metrics.fontBoundingBoxAscent.toDouble();
    final descent = metrics.fontBoundingBoxDescent.toDouble();
    return switch (baseline) {
      'top' || 'hanging' => ascent,
      'middle' => (ascent - descent) / 2,
      _ => -descent,
    };
  }

  String _jsString(JSAny? value) {
    if (value == null) return 'undefined';
    if (value.typeofEquals('string')) return (value as JSString).toDart;
    return (value as JSObject).callMethod<JSString>('toString'.toJS).toDart;
  }

  void _text(JSAny? value, num x, num y, {required bool stroke}) {
    if (!x.isFinite || !y.isFinite) return;
    final text = _jsString(value);
    final font = _parseFont(_state.font)!;

    // Position the alphabetic baseline ourselves (instead of relying on
    // `dominant-baseline`, ignored by many SVG renderers).
    final dy = _baselineOffset(text);

    final anchor = switch (_state.textAlign) {
      'center' => 'middle',
      'right' || 'end' => 'end',
      _ => 'start',
    };

    final m = _state.matrix;
    final node = _Node('text', <String, String>{
      'x': _n(x.toDouble()),
      'y': _n(y.toDouble() + dy),
      if (!m.isIdentity) 'transform': 'matrix(${[m.a, m.b, m.c, m.d, m.e, m.f].map(_n).join(' ')})',
      'font-family': font.family,
      'font-size': _n(font.size),
      if (font.style != null) 'font-style': font.style!,
      if (font.weight != null) 'font-weight': font.weight!,
      if (font.variant != null) 'font-variant': font.variant!,
      if (anchor != 'start') 'text-anchor': anchor,
      'xml:space': 'preserve',
    });
    if (stroke) {
      node.attrs['fill'] = 'none';
      _applyPaint(node, 'stroke', _state.strokeStyle, _state.globalAlpha);
      _applyLineStyle(node, 1);
    } else {
      _applyPaint(node, 'fill', _state.fillStyle, _state.globalAlpha);
    }
    node.text = text;
    _container.children.add(node);
  }

  // ---------------------------------------------------------------------------
  // Images
  // ---------------------------------------------------------------------------

  @JSExport()
  void drawImage(JSAny? image, num a1, num a2, [num? a3, num? a4, num? a5, num? a6, num? a7, num? a8]) {
    if (image == null) return;
    final img = image as JSObject;
    String? href;
    if (img.has('toDataURL')) {
      href = img.callMethod<JSString>('toDataURL'.toJS).toDart;
    } else if (img.has('src')) {
      href = _str(img.getProperty('src'.toJS));
    }
    if (href == null || href.isEmpty) return;

    final naturalWidth = _num(img.getProperty('naturalWidth'.toJS)) ?? _num(img.getProperty('width'.toJS)) ?? 0;
    final naturalHeight = _num(img.getProperty('naturalHeight'.toJS)) ?? _num(img.getProperty('height'.toJS)) ?? 0;

    double dx, dy, dw, dh;
    if (a7 != null && a8 != null) {
      // drawImage(image, sx, sy, sw, sh, dx, dy, dw, dh): source rectangles are
      // not supported, the whole image is drawn in the destination.
      dx = a5!.toDouble();
      dy = a6!.toDouble();
      dw = a7.toDouble();
      dh = a8.toDouble();
    } else if (a3 != null && a4 != null) {
      dx = a1.toDouble();
      dy = a2.toDouble();
      dw = a3.toDouble();
      dh = a4.toDouble();
    } else {
      dx = a1.toDouble();
      dy = a2.toDouble();
      dw = naturalWidth;
      dh = naturalHeight;
    }
    final m = _state.matrix;
    final node = _Node('image', <String, String>{
      'x': _n(dx),
      'y': _n(dy),
      'width': _n(dw),
      'height': _n(dh),
      'preserveAspectRatio': 'none',
      'xlink:href': href,
      if (!m.isIdentity) 'transform': 'matrix(${[m.a, m.b, m.c, m.d, m.e, m.f].map(_n).join(' ')})',
      if (_state.globalAlpha != 1) 'opacity': _n(_state.globalAlpha),
    });
    _container.children.add(node);
  }

  // ---------------------------------------------------------------------------
  // Styles
  // ---------------------------------------------------------------------------

  Object? _readStyle(JSAny? value) {
    if (value == null) return null;
    if (value.typeofEquals('string')) {
      final s = (value as JSString).toDart;
      return Color(s).valid ? s : null;
    }
    if (value.typeofEquals('object')) {
      return value; // gradient / pattern
    }
    return null;
  }

  JSAny _styleToJS(Object style) => style is String ? style.toJS : style as JSAny;

  void _applyPaint(_Node node, String attr, Object style, double globalAlpha) {
    var color = style is String ? style : fallbackColor;
    var c = Color(color);
    if (!c.valid) {
      color = fallbackColor;
      c = Color(color);
    }
    final rgb = (c.values['rgb'] as List).cast<num>();
    final alpha = (c.values['alpha'] as num).toDouble() * globalAlpha;
    if (alpha <= 0) {
      node.attrs[attr] = 'none';
      return;
    }
    String hex(num v) => v.round().clamp(0, 255).toInt().toRadixString(16).padLeft(2, '0');
    node.attrs[attr] = '#${hex(rgb[0])}${hex(rgb[1])}${hex(rgb[2])}';
    if (alpha < 1) {
      node.attrs['$attr-opacity'] = _n(alpha);
    }
  }
}

class _Font {
  _Font(this.size, this.family, {this.style, this.weight, this.variant});

  final double size;
  final String family;
  final String? style;
  final String? weight;
  final String? variant;
}

final RegExp _fontPattern = RegExp(r'^\s*((?:[\w-]+\s+)*?)(\d+(?:\.\d+)?|\.\d+)px(?:\s*/\s*\S+)?\s+(.+?)\s*$');

_Font? _parseFont(String font) {
  final match = _fontPattern.firstMatch(font);
  if (match == null) return null;
  String? style, weight, variant;
  for (final token in match.group(1)!.trim().split(RegExp(r'\s+'))) {
    switch (token) {
      case 'italic':
      case 'oblique':
        style = token;
        break;
      case 'bold':
      case 'bolder':
      case 'lighter':
      case '100':
      case '200':
      case '300':
      case '400':
      case '500':
      case '600':
      case '700':
      case '800':
      case '900':
        weight = token;
        break;
      case 'small-caps':
        variant = token;
        break;
    }
  }
  return _Font(double.parse(match.group(2)!), match.group(3)!, style: style, weight: weight, variant: variant);
}
