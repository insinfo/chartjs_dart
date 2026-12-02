// Port of Chart.js 2.6.0 `test/jasmine.utils.js`, `test/jasmine.index.js`
// and `test/jasmine.context.js` for `package:test` (`dart test -p chrome`).
@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:chartjs_dart/chartjs_dart.dart';
import 'package:chartjs_dart/helpers.dart' as helpers;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'pixelmatch.dart';

/// Root of the package as served by `dart test -p chrome`.
Uri packageRootUri() {
  final base = Uri.base;
  final path = base.path;
  final idx = path.lastIndexOf('/test/');
  return base.replace(path: path.substring(0, idx + 1), query: '');
}

/// JS `loadJSON(url, callback)` (url relative to the package root).
Future<Map<String, dynamic>> loadJSON(String relativePath) async {
  final url = packageRootUri().resolve(relativePath).toString();
  final res = await web.window.fetch(url.toJS).toDart;
  if (!res.ok) {
    throw StateError('Failed to fetch $url (${res.status})');
  }
  final text = (await res.text().toDart).toDart;
  return _deepNormalize(jsonDecode(text)) as Map<String, dynamic>;
}

/// JSON decoded maps are `Map<String, dynamic>` already; lists `List<dynamic>`.
Object? _deepNormalize(Object? v) {
  if (v is Map) {
    return <String, dynamic>{for (final e in v.entries) e.key as String: _deepNormalize(e.value)};
  }
  if (v is List) {
    return <dynamic>[for (final e in v) _deepNormalize(e)];
  }
  return v;
}

/// JS `createCanvas(w, h)`.
web.HTMLCanvasElement createCanvas(int w, int h) {
  final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
  canvas.width = w;
  canvas.height = h;
  return canvas;
}

/// JS `readImageData(url, callback)`.
Future<web.ImageData> readImageData(String relativePath) {
  final completer = Completer<web.ImageData>();
  final image = web.HTMLImageElement();
  image.onload = ((web.Event _) {
    final h = image.height;
    final w = image.width;
    final canvas = createCanvas(w, h);
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.drawImage(image, 0, 0, w, h);
    completer.complete(ctx.getImageData(0, 0, w, h));
  }).toJS;
  image.onerror = ((web.Event _) {
    completer.completeError(StateError('Failed to load image $relativePath'));
  }).toJS;
  image.src = packageRootUri().resolve(relativePath).toString();
  return completer.future;
}

/// Additional per-chart test info (JS `chart.$test`).
final Expando<Map<String, dynamic>> _chartTest = Expando<Map<String, dynamic>>();

/// Keep track of all acquired charts to automatically release them after each specs
final Map<int, Chart> _charts = <int, Chart>{};

/// Injects a new canvas (and div wrapper) and creates teh associated Chart instance
/// using the given config. Additional options allow tweaking elements generation.
/// @param {object} config - Chart config.
/// @param {object} options - Chart acquisition options.
/// @param {object} options.canvas - Canvas attributes.
/// @param {object} options.wrapper - Canvas wrapper attributes.
/// @param {boolean} options.persistent - If true, the chart will not be released after the spec.
Chart acquireChart([Map<String, dynamic>? config, Map<String, dynamic>? options]) {
  final wrapper = web.document.createElement('div') as web.HTMLDivElement;
  final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;

  config = config ?? <String, dynamic>{};
  options = options ?? <String, dynamic>{};
  final canvasAttrs = (options['canvas'] as Map?) ?? {'height': 512, 'width': 512};
  final wrapperAttrs = (options['wrapper'] as Map?) ?? {'class': 'chartjs-wrapper'};

  canvasAttrs.forEach((key, value) {
    canvas.setAttribute(key as String, '$value');
  });

  wrapperAttrs.forEach((key, value) {
    wrapper.setAttribute(key as String, '$value');
  });

  // by default, remove chart animation and auto resize
  final opts = helpers.writableMap((config['options'] as Map?) ?? <String, dynamic>{});
  config['options'] = opts;
  if (!opts.containsKey('animation')) opts['animation'] = false;
  if (!opts.containsKey('responsive')) opts['responsive'] = false;
  opts['defaultFontFamily'] = opts['defaultFontFamily'] ?? 'Arial';

  wrapper.appendChild(canvas);
  web.document.body!.appendChild(wrapper);

  final chart = Chart(canvas.getContext('2d'), config);
  _chartTest[chart] = <String, dynamic>{
    'persistent': options['persistent'],
    'wrapper': wrapper,
  };
  _charts[chart.id] = chart;

  return chart;
}

/// JS `releaseChart(chart)`.
void releaseChart(Chart chart) {
  chart.destroy();

  final wrapper = _chartTest[chart]?['wrapper'] as web.Element?;
  if (wrapper != null && wrapper.parentNode != null) {
    wrapper.parentNode!.removeChild(wrapper);
  }
  _charts.remove(chart.id);
}

/// The wrapper `div` created by [acquireChart].
web.HTMLDivElement chartWrapper(Chart chart) =>
    _chartTest[chart]!['wrapper'] as web.HTMLDivElement;

/// JS `injectCSS(css)`.
void injectCSS(String css) {
  // http://stackoverflow.com/q/3922139
  final head = web.document.getElementsByTagName('head').item(0)!;
  final style = web.document.createElement('style');
  style.setAttribute('type', 'text/css');
  style.appendChild(web.document.createTextNode(css));
  head.appendChild(style);
}

bool _cssInjected = false;

/// JS `jasmine.index.js`: call at the top of `main()` of every chart spec.
/// Injects the test CSS and auto-releases acquired charts after each test.
void setUpChartTests() {
  if (!_cssInjected) {
    _cssInjected = true;
    // some style initialization to limit differences between browsers across different plateforms.
    injectCSS('.chartjs-wrapper, .chartjs-wrapper canvas {'
        'border: 0;'
        'margin: 0;'
        'padding: 0;'
        '}'
        '.chartjs-wrapper {'
        'position: absolute'
        '}');
  }

  tearDown(() {
    // Auto releasing acquired charts
    for (final chart in List<Chart>.of(_charts.values)) {
      if (_chartTest[chart]?['persistent'] != true) {
        releaseChart(chart);
      }
    }
  });
}

// ---------------------------------------------------------------------------
// Matchers (port of `test/jasmine.matchers.js`)

/// JS `toBeCloseToPixel(expected)`.
Matcher closeToPixel(num expected) => _CloseToPixel(expected);

class _CloseToPixel extends Matcher {
  _CloseToPixel(this.expected);
  final num expected;

  @override
  bool matches(Object? actual, Map matchState) {
    if (actual is! num) return false;
    if (actual.isNaN || expected.isNaN) return false;
    final diff = (actual - expected).abs();
    final a = actual.abs();
    final b = expected.abs();
    const percentDiff = 0.005; // 0.5% diff
    return (diff <= (a > b ? a : b) * percentDiff) || diff < 2; // 2 pixels is fine
  }

  @override
  Description describe(Description description) =>
      description.add('close to pixel ').addDescriptionOf(expected);
}

/// JS `toEqualOneOf(expecteds)`.
Matcher equalOneOf(List expecteds) => predicate(
    (Object? actual) => expecteds.any((e) => e == actual), 'equal one of $expecteds');

/// JS `toBeValidChart()`.
Matcher isValidChart() => predicate((Object? actual) {
      if (actual is! Chart) return false;
      if (actual.canvas == null || actual.ctx == null) return false;
      final h = actual.height, w = actual.width;
      return h != null && h.isFinite && w != null && w.isFinite;
    }, 'a valid chart');

/// JS `toBeChartOfSize({dw, dh, rw, rh})`.
Matcher chartOfSize(Map<String, num> expected) => _ChartOfSize(expected);

class _ChartOfSize extends Matcher {
  _ChartOfSize(this.expected);
  final Map<String, num> expected;

  @override
  bool matches(Object? actual, Map matchState) {
    if (!isValidChart().matches(actual, matchState)) {
      matchState['message'] = 'not a valid chart';
      return false;
    }
    final chart = actual as Chart;
    String? message;
    final canvas = chart.ctx!.canvas;
    final style = web.window.getComputedStyle(canvas);
    final pixelRatio = web.window.devicePixelRatio;
    final dh = int.parse(style.height.replaceAll(RegExp(r'[^0-9].*$'), ''));
    final dw = int.parse(style.width.replaceAll(RegExp(r'[^0-9].*$'), ''));
    final rh = canvas.height;
    final rw = canvas.width;
    final orh = rh / pixelRatio;
    final orw = rw / pixelRatio;

    // sanity checks
    if (chart.height != orh) {
      message = 'Expected chart height ${chart.height} to be equal to original render height $orh';
    } else if (chart.width != orw) {
      message = 'Expected chart width ${chart.width} to be equal to original render width $orw';
    }

    // validity checks
    if (dh != expected['dh']) {
      message = 'Expected display height $dh to be equal to ${expected['dh']}';
    } else if (dw != expected['dw']) {
      message = 'Expected display width $dw to be equal to ${expected['dw']}';
    } else if (rh != expected['rh']) {
      message = 'Expected render height $rh to be equal to ${expected['rh']}';
    } else if (rw != expected['rw']) {
      message = 'Expected render width $rw to be equal to ${expected['rw']}';
    }
    matchState['message'] = message;
    return message == null;
  }

  @override
  Description describe(Description description) =>
      description.add('a chart of size $expected');

  @override
  Description describeMismatch(Object? item, Description mismatchDescription,
          Map matchState, bool verbose) =>
      mismatchDescription.add('${matchState['message']}');
}

/// JS `toEqualImageData(expected, opts)`: compares the chart canvas pixels
/// with [expected] using pixelmatch. Returns null when equal, else a message.
String? compareImageData(Chart chart, web.ImageData expected, [Map? opts]) {
  opts ??= const {};
  final tolerance = (opts['tolerance'] as num?)?.toDouble() ?? 0.001;
  final threshold = (opts['threshold'] as num?)?.toDouble() ?? 0.1;
  final ctx = chart.ctx!;
  final h = expected.height;
  final w = expected.width;
  final idata = ctx.getImageData(0, 0, w, h);
  final actualBytes = Uint8List.fromList(idata.data.toDart);
  final expectedBytes = Uint8List.fromList(expected.data.toDart);
  final count = pixelmatch(actualBytes, expectedBytes, w, h, threshold: threshold);
  final ratio = count / (w * h);
  if (ratio > tolerance) {
    return 'diff: ${count}px (${(ratio * 10000).round() / 100}%), '
        'thr: ${threshold * 100}%, tol: ${tolerance * 100}%';
  }
  return null;
}

/// JS `specsFromFixtures(path)`: one test per `<name>.json` / `<name>.png`
/// pair under `test/fixtures/<path>`.
void specsFromFixtures(String path, List<String> names) {
  for (final name in names) {
    test('$path$name', () async {
      final json = await loadJSON('test/fixtures/$path$name.json');
      final chart = acquireChart(
          (json['config'] as Map).cast<String, dynamic>(), (json['options'] as Map?)?.cast<String, dynamic>());
      final expected = await readImageData('test/fixtures/$path$name.png');
      final message = compareImageData(chart, expected, json);
      if (json['debug'] != true) {
        releaseChart(chart);
      }
      expect(message, isNull, reason: message);
    });
  }
}

// ---------------------------------------------------------------------------
// Mock context (port of `test/jasmine.context.js`). The original JS source
// is evaluated in the browser so that the recorded calls are identical.

const String _contextSource = r'''
(function() {
var Context = function() {
	this._calls = [];
	this._initMethods();
	this._fillStyle = null;
	this._lineCap = null;
	this._lineDashOffset = null;
	this._lineJoin = null;
	this._lineWidth = null;
	this._strokeStyle = null;
	Object.defineProperties(this, {
		fillStyle: {get: function() { return this._fillStyle; }, set: function(style) { this._fillStyle = style; this.record('setFillStyle', [style]); }},
		lineCap: {get: function() { return this._lineCap; }, set: function(cap) { this._lineCap = cap; this.record('setLineCap', [cap]); }},
		lineDashOffset: {get: function() { return this._lineDashOffset; }, set: function(offset) { this._lineDashOffset = offset; this.record('setLineDashOffset', [offset]); }},
		lineJoin: {get: function() { return this._lineJoin; }, set: function(join) { this._lineJoin = join; this.record('setLineJoin', [join]); }},
		lineWidth: {get: function() { return this._lineWidth; }, set: function(width) { this._lineWidth = width; this.record('setLineWidth', [width]); }},
		strokeStyle: {get: function() { return this._strokeStyle; }, set: function(style) { this._strokeStyle = style; this.record('setStrokeStyle', [style]); }}
	});
};
Context.prototype._initMethods = function() {
	var me = this;
	var methods = {
		arc: function() {}, beginPath: function() {}, bezierCurveTo: function() {}, clearRect: function() {},
		closePath: function() {}, fill: function() {}, fillRect: function() {}, fillText: function() {},
		lineTo: function() {},
		measureText: function(text) { return text ? {width: text.length * 10} : {width: 0}; },
		moveTo: function() {}, quadraticCurveTo: function() {}, restore: function() {}, rotate: function() {},
		save: function() {}, setLineDash: function() {}, stroke: function() {}, strokeRect: function() {},
		setTransform: function() {}, translate: function() {}
	};
	Object.keys(methods).forEach(function(name) {
		me[name] = function() {
			me.record(name, arguments);
			return methods[name].apply(me, arguments);
		};
	});
};
Context.prototype.record = function(methodName, args) {
	this._calls.push({name: methodName, args: Array.prototype.slice.call(args)});
};
Context.prototype.getCalls = function() { return this._calls; };
Context.prototype.resetCalls = function() { this._calls = []; };
return Context;
})()
''';

JSFunction? _contextCtor;

/// A recording mock of `CanvasRenderingContext2D` (JS `window.createMockContext()`).
class MockContext {
  MockContext._(this.js);

  /// The JS mock object.
  final JSObject js;

  /// The mock seen as a canvas context (to pass to elements: `element.$chart`...).
  web.CanvasRenderingContext2D get ctx => js as web.CanvasRenderingContext2D;

  /// Recorded calls: `[{name, args}]`.
  List<Map<String, dynamic>> getCalls() {
    final calls = (js.callMethod('getCalls'.toJS) as JSArray).toDart;
    return calls.map((c) {
      final o = c as JSObject;
      final args = (o.getProperty('args'.toJS) as JSArray).toDart.map(_toDart).toList();
      return <String, dynamic>{
        'name': (o.getProperty('name'.toJS) as JSString).toDart,
        'args': args,
      };
    }).toList();
  }

  void resetCalls() {
    js.callMethod('resetCalls'.toJS);
  }
}

Object? _toDart(JSAny? v) {
  if (v == null) return null;
  if (v.isA<JSString>()) return (v as JSString).toDart;
  if (v.isA<JSNumber>()) {
    final d = (v as JSNumber).toDartDouble;
    return d == d.truncateToDouble() && d.isFinite ? d.toInt() : d;
  }
  if (v.isA<JSBoolean>()) return (v as JSBoolean).toDart;
  if (v.isA<JSArray>()) return (v as JSArray).toDart.map(_toDart).toList();
  return v;
}

/// JS `createMockContext()`.
MockContext createMockContext() {
  _contextCtor ??= globalContext.callMethod('eval'.toJS, _contextSource.toJS) as JSFunction;
  return MockContext._(_contextCtor!.callAsConstructor<JSObject>());
}

/// PORT NOTE: element specs pass `_chart: {ctx: mockContext}` (a plain JS
/// object); `Element.$chart` is a [Chart], so this creates a bare chart (no
/// canvas: the constructor logs "Failed to create chart") whose `ctx` is the mock.
Chart mockChart(MockContext mockContext) {
  final chart = Chart(null);
  Chart.instances.remove(chart.id);
  chart.ctx = mockContext.ctx;
  return chart;
}

/// JS `new MouseEvent(type, init)`; [init] values are converted with `jsify`
/// (so fractional `clientX`/`clientY` are kept, like in JS).
web.MouseEvent createMouseEvent(String type, Map<String, dynamic> init) {
  return web.MouseEvent(type, init.jsify() as web.MouseEventInit);
}

/// A plain JS object used as a fake native event (JS specs pass object
/// literals such as `{clientX, clientY, currentTarget}` to the interaction
/// modes).
web.Event fakeEvent(Map<String, dynamic> props) {
  return props.jsify() as web.Event;
}
