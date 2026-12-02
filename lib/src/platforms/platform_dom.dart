// Port of Chart.js 2.6.0 `src/platforms/platform.dom.js`.
//
// Chart.Platform implementation for targeting a web browser

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../js_compat.dart';
import 'platform.dart';

/// DOM event types -> Chart.js event types.
/// Note: only events with different types are mapped.
/// https://developer.mozilla.org/en-US/docs/Web/Events
const Map<String, String> eventTypeMap = <String, String>{
  // Touch events
  'touchstart': 'mousedown',
  'touchmove': 'mousemove',
  'touchend': 'mouseup',

  // Pointer events
  'pointerenter': 'mouseenter',
  'pointerdown': 'mousedown',
  'pointermove': 'mousemove',
  'pointerup': 'mouseup',
  'pointerleave': 'mouseout',
  'pointerout': 'mouseout',
};

/// JS `_chartjs` expando property, set on:
/// * the canvas (`{initial: {height, width, style: {display, height, width}}}`),
/// * the canvas parent node (resize listener stub: `{ticking, resizer}`),
/// * the listener functions (`{proxies: {'<chartId>_<type>': JSFunction}}`).
///
/// PORT NOTE: JS stores a `_chartjs` property directly on these objects; Dart
/// uses this [Expando] (identity of DOM objects is preserved by dart2js/DDC).
final Expando<Map<String, dynamic>> chartjsExpando = Expando<Map<String, dynamic>>('_chartjs');

final RegExp _reUsedSize = RegExp(r'^(\d+)(\.\d+)?px$');

/// The "used" size is the final value of a dimension property after all calculations have
/// been performed. This method uses the computed style of `element` but returns undefined
/// if the computed style is not expressed in pixels. That can happen in some cases where
/// `element` has a size relative to its parent and this last one is not yet displayed,
/// for example because of `display: none` on a parent node.
/// @see https://developer.mozilla.org/en-US/docs/Web/CSS/used_value
/// @returns {Number} Size in pixels or undefined if unknown.
int? _readUsedSize(web.Element element, String property) {
  final value = helpers.getStyle(element, property);
  final matches = value.isNotEmpty ? _reUsedSize.firstMatch(value) : null;
  return matches != null ? jsNumber(matches.group(1)).toInt() : null;
}

/// Initializes the canvas style and render size without modifying the canvas display size,
/// since responsiveness is handled by the controller.resize() method. The config is used
/// to determine the aspect ratio to apply in case no explicit height has been specified.
web.HTMLCanvasElement _initCanvas(web.HTMLCanvasElement canvas, Map<String, dynamic> config) {
  final style = canvas.style;

  // NOTE(SB) canvas.getAttribute('width') !== canvas.width: in the first case it
  // returns null or '' if no explicit value has been set to the canvas attribute.
  final renderHeight = canvas.getAttribute('height');
  final renderWidth = canvas.getAttribute('width');

  // Chart.js modifies some canvas values that we want to restore on destroy
  chartjsExpando[canvas] = <String, dynamic>{
    'initial': <String, dynamic>{
      'height': renderHeight,
      'width': renderWidth,
      'style': <String, dynamic>{
        'display': style.display,
        'height': style.height,
        'width': style.width,
      },
    },
  };

  // Force canvas to display as block to avoid extra space caused by inline
  // elements, which would interfere with the responsive resize process.
  // https://github.com/chartjs/Chart.js/issues/2538
  style.display = style.display.isNotEmpty ? style.display : 'block';

  int? displayWidth;
  if (renderWidth == null || renderWidth == '') {
    displayWidth = _readUsedSize(canvas, 'width');
    if (displayWidth != null) {
      canvas.width = displayWidth;
    }
  }

  if (renderHeight == null || renderHeight == '') {
    if (canvas.style.height == '') {
      // If no explicit render height and style height, let's apply the aspect ratio,
      // which one can be specified by the user but also by charts as default option
      // (i.e. options.aspectRatio). If not specified, use canvas aspect ratio of 2.
      final options = config['options'] as Map?;
      final aspectRatio = jsOr(options?['aspectRatio'], 2);
      // PORT NOTE: the canvas `height` setter truncates the value (WebIDL
      // `unsigned long`).
      final h = canvas.width / jsNumber(aspectRatio);
      canvas.height = h.isFinite ? h.truncate() : 0;
    } else {
      final displayHeight = _readUsedSize(canvas, 'height');
      // PORT NOTE: the JS code tests `displayWidth` here (sic); assigning
      // `undefined` to `canvas.height` sets it to 0.
      if (displayWidth != null) {
        canvas.height = displayHeight ?? 0;
      }
    }
  }

  return canvas;
}

ChartEvent _createEvent(String type, Chart chart, [num? x, num? y, web.Event? nativeEvent]) {
  return ChartEvent(
    type: type,
    chart: chart,
    native: nativeEvent,
    x: x,
    y: y,
  );
}

ChartEvent _fromNativeEvent(web.Event event, Chart chart) {
  final type = eventTypeMap[event.type] ?? event.type;
  final pos = helpers.getRelativePosition(event, chart);
  return _createEvent(type, chart, pos['x'] as num?, pos['y'] as num?, event);
}

web.HTMLIFrameElement _createResizer(void Function() handler) {
  final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement;
  iframe.className = 'chartjs-hidden-iframe';
  iframe.style.cssText = 'display:block;'
      'overflow:hidden;'
      'border:0;'
      'margin:0;'
      'top:0;'
      'left:0;'
      'bottom:0;'
      'right:0;'
      'height:100%;'
      'width:100%;'
      'position:absolute;'
      'pointer-events:none;'
      'z-index:-1;';

  // Prevent the iframe to gain focus on tab.
  // https://github.com/chartjs/Chart.js/issues/3090
  iframe.tabIndex = -1;

  final JSFunction jsHandler = ((web.Event e) {
    handler();
  }).toJS;

  // If the iframe is re-attached to the DOM, the resize listener is removed because the
  // content is reloaded, so make sure to install the handler after the iframe is loaded.
  // https://github.com/chartjs/Chart.js/issues/3521
  helpers.addEvent(
      iframe,
      'load',
      ((web.Event e) {
        final web.EventTarget target = iframe.contentWindow ?? iframe;
        helpers.addEvent(target, 'resize', jsHandler);

        // The iframe size might have changed while loading, which can also
        // happen if the size has been changed while detached from the DOM.
        handler();
      }).toJS);

  return iframe;
}

void _addResizeListener(web.Node node, ChartEventListener listener, Chart chart) {
  final stub = chartjsExpando[node] = <String, dynamic>{
    'ticking': false,
  };

  // Throttle the callback notification until the next animation frame.
  void notify() {
    if (stub['ticking'] != true) {
      stub['ticking'] = true;
      helpers.requestAnimFrame(() {
        if (stub['resizer'] != null) {
          stub['ticking'] = false;
          listener(_createEvent('resize', chart));
        }
      });
    }
  }

  // Let's keep track of this added iframe and thus avoid DOM query when removing it.
  final resizer = _createResizer(notify);
  stub['resizer'] = resizer;

  node.insertBefore(resizer, node.firstChild);
}

void _removeResizeListener(web.Node? node) {
  if (node == null || chartjsExpando[node] == null) {
    return;
  }

  final stub = chartjsExpando[node]!;
  final resizer = stub['resizer'] as web.HTMLIFrameElement?;
  if (resizer != null) {
    resizer.parentNode!.removeChild(resizer);
    stub['resizer'] = null;
  }

  chartjsExpando[node] = null;
}

/// Returns whether [value] is a JS object (as opposed to a Dart object).
bool _isJsObject(Object? value) {
  if (value == null ||
      value is String ||
      value is num ||
      value is bool ||
      value is Map ||
      value is List ||
      value is Function) {
    return false;
  }
  // ignore: invalid_runtime_check_with_js_interop_types
  return value is JSObject;
}

/// JS `typeof value === 'object' || typeof value === 'function'` (non null),
/// valid for objects of any frame (unlike `isA<JSObject>()`).
bool _isJsObjectValue(JSAny? value) =>
    value != null && (value.typeofEquals('object') || value.typeofEquals('function'));

/// JS `typeof value === 'function'`, valid for functions of any frame (unlike
/// `isA<JSFunction>()`).
bool _isJsFunctionValue(JSAny? value) => value != null && value.typeofEquals('function');

/// JS `Chart.platform` DOM implementation (the object returned by
/// `platform.dom.js`).
class DomPlatform extends Platform {
  /// [item] is a canvas id (`String`), an `HTMLCanvasElement`, a
  /// `CanvasRenderingContext2D` (or any JS object with a `canvas` property), or
  /// a `List` whose first item is one of these (array based queries such as jQuery).
  @override
  web.CanvasRenderingContext2D? acquireContext(Object? item, Map<String, dynamic> config) {
    if (item is String) {
      item = web.document.getElementById(item);
    } else if (item is List) {
      // Support for array based queries (such as jQuery)
      if (item.isNotEmpty) {
        item = item[0];
      }
    } else if (_isJsObject(item)) {
      // PORT NOTE: JS `item.length` on a JS array-like object (NodeList, jQuery...).
      final jsList = item as JSObject;
      final length = jsList.getProperty<JSAny?>('length'.toJS);
      if (length != null && length.isA<JSNumber>() && jsTruthy((length as JSNumber).toDartDouble)) {
        item = jsList.getProperty<JSAny?>(0.toJS);
      }
    }

    // PORT NOTE: the JS property checks (`item.canvas`, `item.getContext`) are
    // done on the JS object with `dart:js_interop_unsafe` (no `instanceof`).
    if (!_isJsObject(item)) {
      return null;
    }
    var jsItem = item as JSObject;

    // PORT NOTE: `isA<JSObject>()`/`isA<JSFunction>()` are `instanceof` checks
    // against the globals of the current frame, which fail for objects created
    // in another frame (e.g. a canvas inside an iframe), so `typeof` checks
    // (`_isJsObjectValue`, `_isJsFunctionValue`) are used instead.
    final canvasProp = jsItem.getProperty<JSAny?>('canvas'.toJS);
    if (canvasProp != null && jsTruthy(_isJsObjectValue(canvasProp) ? true : canvasProp.dartify())) {
      // Support for any object associated to a canvas (including a context2d)
      if (!_isJsObjectValue(canvasProp)) {
        return null;
      }
      jsItem = canvasProp as JSObject;
    }

    // To prevent canvas fingerprinting, some add-ons undefine the getContext
    // method, for example: https://github.com/kkapsner/CanvasBlocker
    // https://github.com/chartjs/Chart.js/issues/2807
    JSAny? context;
    if (jsItem.has('getContext') && _isJsFunctionValue(jsItem.getProperty<JSAny?>('getContext'.toJS))) {
      context = jsItem.callMethod<JSAny?>('getContext'.toJS, '2d'.toJS);
    }

    // `instanceof HTMLCanvasElement/CanvasRenderingContext2D` fails when the item is
    // inside an iframe or when running in a protected environment. We could guess the
    // types from their toString() value but let's keep things flexible and assume it's
    // a sufficient condition if the item has a context2D which has item as `canvas`.
    // https://github.com/chartjs/Chart.js/issues/3887
    // https://github.com/chartjs/Chart.js/issues/4102
    // https://github.com/chartjs/Chart.js/issues/4152
    if (context != null &&
        _isJsObjectValue(context) &&
        (context as JSObject).getProperty<JSAny?>('canvas'.toJS).strictEquals(jsItem).toDart) {
      _initCanvas(jsItem as web.HTMLCanvasElement, config);
      return context as web.CanvasRenderingContext2D;
    }

    return null;
  }

  @override
  bool? releaseContext(web.CanvasRenderingContext2D? context) {
    final canvas = context!.canvas;
    final stub = chartjsExpando[canvas];
    if (stub == null) {
      return null;
    }

    final initial = stub['initial'] as Map;
    for (final prop in <String>['height', 'width']) {
      final value = initial[prop];
      if (value == null) {
        canvas.removeAttribute(prop);
      } else {
        canvas.setAttribute(prop, value as String);
      }
    }

    helpers.each(initial['style'] ?? <String, dynamic>{}, (Object? value, Object? key) {
      // JS `canvas.style[key] = value`
      (canvas.style as JSObject).setProperty((key as String).toJS, (value as String?)?.toJS);
    });

    // The canvas render size might have been changed (and thus the state stack discarded),
    // we can't use save() and restore() to restore the initial state. So make sure that at
    // least the canvas context is reset to the default state by setting the canvas width.
    // https://www.w3.org/TR/2011/WD-html5-20110525/the-canvas-element.html
    canvas.width = canvas.width;

    chartjsExpando[canvas] = null;
    return null;
  }

  @override
  void addEventListener(Chart chart, String type, ChartEventListener listener) {
    final canvas = chart.canvas!;
    if (type == 'resize') {
      // Note: the resize event is not supported on all browsers.
      _addResizeListener(canvas.parentNode!, listener, chart);
      return;
    }

    final stub = chartjsExpando[listener] ??= <String, dynamic>{};
    final proxies = (stub['proxies'] ??= <String, JSFunction>{}) as Map<String, JSFunction>;
    final JSFunction proxy = proxies['${chart.id}_$type'] = ((web.Event event) {
      listener(_fromNativeEvent(event, chart));
    }).toJS;

    helpers.addEvent(canvas, type, proxy);
  }

  @override
  void removeEventListener(Chart chart, String type, ChartEventListener listener) {
    final canvas = chart.canvas!;
    if (type == 'resize') {
      // Note: the resize event is not supported on all browsers.
      _removeResizeListener(canvas.parentNode);
      return;
    }

    final stub = chartjsExpando[listener] ?? <String, dynamic>{};
    final proxies = (stub['proxies'] as Map<String, JSFunction>?) ?? <String, JSFunction>{};
    final proxy = proxies['${chart.id}_$type'];
    if (proxy == null) {
      return;
    }

    helpers.removeEvent(canvas, type, proxy);
  }
}
