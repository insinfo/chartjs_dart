// Port of Chart.js 2.6.0 `src/platforms/platform.js`.

import 'package:web/web.dart' as web;

import '../core/core_controller.dart';
import 'platform_dom.dart';

/// Receives a notification ([ChartEvent]) when an event occurs.
typedef ChartEventListener = void Function(ChartEvent e);

/// @interface IEvent
/// @prop {String} type - The event type name, possible values are:
/// 'contextmenu', 'mouseenter', 'mousedown', 'mousemove', 'mouseup', 'mouseout',
/// 'click', 'dblclick', 'keydown', 'keypress', 'keyup' and 'resize'
/// @prop {*} native - The original native event (null for emulated events, e.g. 'resize')
/// @prop {Number} x - The mouse x position, relative to the canvas (null for incompatible events)
/// @prop {Number} y - The mouse y position, relative to the canvas (null for incompatible events)
///
/// PORT NOTE: the JS object literal `{type, chart, native, x, y}` created by
/// platform.dom `createEvent()` becomes this class.
class ChartEvent {
  ChartEvent({required this.type, this.chart, this.native, this.x, this.y});

  /// The event type name.
  String type;

  /// The chart (JS `chart`).
  Chart? chart;

  /// The original native event (null for emulated events, e.g. 'resize').
  web.Event? native;

  /// The mouse x position, relative to the canvas (null for incompatible events).
  num? x;

  /// The mouse y position, relative to the canvas (null for incompatible events).
  num? y;

  @override
  String toString() => 'ChartEvent(type: $type, x: $x, y: $y)';
}

/// @namespace Chart.platform
/// @see https://chartjs.gitbooks.io/proposals/content/Platform.html
/// @since 2.4.0
///
/// @interface IPlatform
/// Allows abstracting platform dependencies away from the chart
///
/// PORT NOTE: JS creates a base object with no-op methods and then
/// `helpers.extend(Chart.platform, implementation(Chart))` with the DOM
/// implementation. Here [Platform] is the base class and [DomPlatform]
/// (`platform_dom.dart`) the default implementation assigned to [platform].
class Platform {
  /// Called at chart construction time, returns a context2d instance implementing
  /// the [W3C Canvas 2D Context API standard]{@link https://www.w3.org/TR/2dcontext/}.
  /// @param {*} item - The native item from which to acquire context (platform specific)
  /// @param {Object} options - The chart options
  /// @returns {CanvasRenderingContext2D} context2d instance
  web.CanvasRenderingContext2D? acquireContext(Object? item, Map<String, dynamic> config) => null;

  /// Called at chart destruction time, releases any resources associated to the context
  /// previously returned by the acquireContext() method.
  /// @param {CanvasRenderingContext2D} context - The context2d instance
  /// @returns {Boolean} true if the method succeeded, else false
  bool? releaseContext(web.CanvasRenderingContext2D? context) => null;

  /// Registers the specified listener on the given chart.
  /// @param {Chart} chart - Chart from which to listen for event
  /// @param {String} type - The ({@link IEvent}) type to listen for
  /// @param {Function} listener - Receives a notification (an object that implements
  /// the {@link IEvent} interface) when an event of the specified type occurs.
  void addEventListener(Chart chart, String type, ChartEventListener listener) {}

  /// Removes the specified listener previously registered with addEventListener.
  /// @param {Chart} chart -Chart from which to remove the listener
  /// @param {String} type - The ({@link IEvent}) type to remove
  /// @param {Function} listener - The listener function to remove from the event target.
  void removeEventListener(Chart chart, String type, ChartEventListener listener) {}
}

/// JS `Chart.platform` (by default, select the browser (DOM) platform).
Platform platform = DomPlatform();
