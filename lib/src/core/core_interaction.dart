// Port of Chart.js 2.6.0 `src/core/core.interaction.js`.

import 'package:web/web.dart' as web;

import '../js_compat.dart';
import '../platforms/platform.dart' show ChartEvent;
import 'core_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;

/// Signature of the functions of [Interaction.modes].
///
/// [e] is a [ChartEvent] (platform event) or a native `web.Event`.
typedef InteractionModeFn = List<Element> Function(Chart chart, Object e, Map<String, dynamic>? options);

/// Helper function to get relative position for an event
/// @param {Event|IEvent} event - The event to get the position for
/// @param {Chart} chart - The chart
/// @returns {Point} the event position
Map<String, dynamic> _getRelativePosition(Object e, Chart chart) {
  if (e is ChartEvent && e.native != null) {
    return <String, dynamic>{
      'x': e.x,
      'y': e.y,
    };
  }

  // PORT NOTE: a ChartEvent without native event (e.g. 'resize') fails here
  // like in JS (helpers.getRelativePosition expects a DOM event).
  return helpers.getRelativePosition(e as web.Event, chart);
}

double _num(Object? value) {
  if (value is num) return value.toDouble();
  // JS: `undefined` -> NaN
  if (value == null) return double.nan;
  return jsNumber(value);
}

/// Helper function to traverse all of the visible elements in the chart
/// @param chart {chart} the chart
/// @param handler {Function} the callback to execute for each visible item
void _parseVisibleItems(Chart chart, void Function(Element element) handler) {
  final datasets = chart.data['datasets'] as List;
  ChartMeta meta;

  for (var i = 0, ilen = datasets.length; i < ilen; ++i) {
    if (!chart.isDatasetVisible(i)) {
      continue;
    }

    meta = chart.getDatasetMeta(i);
    for (var j = 0, jlen = meta.data.length; j < jlen; ++j) {
      final element = meta.data[j];
      if (!jsTruthy(element.$view!['skip'])) {
        handler(element);
      }
    }
  }
}

/// Helper function to get the items that intersect the event position
/// @param items {ChartElement[]} elements to filter
/// @param position {Point} the point to be nearest to
/// @return {ChartElement[]} the nearest items
List<Element> _getIntersectItems(Chart chart, Map<String, dynamic> position) {
  final elements = <Element>[];

  _parseVisibleItems(chart, (Element element) {
    if (element.inRange(_num(position['x']), _num(position['y']))) {
      elements.add(element);
    }
  });

  return elements;
}

/// Helper function to get the items nearest to the event position considering all visible items in teh chart
/// @param chart {Chart} the chart to look at elements from
/// @param position {Point} the point to be nearest to
/// @param intersect {Boolean} if true, only consider items that intersect the position
/// @param distanceMetric {Function} Optional function to provide the distance between
/// @return {ChartElement[]} the nearest items
List<Element> _getNearestItems(Chart chart, Map<String, dynamic> position, bool intersect,
    [double Function(Map pt1, Map pt2)? distanceMetric]) {
  var minDistance = double.infinity;
  var nearestItems = <Element>[];

  distanceMetric ??= helpers.distanceBetweenPoints;

  _parseVisibleItems(chart, (Element element) {
    if (intersect && !element.inRange(_num(position['x']), _num(position['y']))) {
      return;
    }

    final center = element.getCenterPoint();
    final distance = distanceMetric!(position, center);

    if (distance < minDistance) {
      nearestItems = <Element>[element];
      minDistance = distance;
    } else if (distance == minDistance) {
      // Can have multiple items at the same distance in which case we sort by size
      nearestItems.add(element);
    }
  });

  return nearestItems;
}

/// PORT NOTE: [options] is an `Object?` because the deprecated `'x-axis'`
/// mode calls it with `true` (so `options.intersect` is `undefined`).
List<Element> _indexMode(Chart chart, Object e, Object? options) {
  final position = _getRelativePosition(e, chart);
  double distanceMetric(Map pt1, Map pt2) {
    return (_num(pt1['x']) - _num(pt2['x'])).abs();
  }

  final intersect = options is Map && jsTruthy(options['intersect']);
  final items = intersect
      ? _getIntersectItems(chart, position)
      : _getNearestItems(chart, position, false, distanceMetric);
  final elements = <Element>[];

  if (items.isEmpty) {
    return <Element>[];
  }

  final datasets = chart.data['datasets'] as List;
  for (var datasetIndex = 0; datasetIndex < datasets.length; datasetIndex++) {
    if (chart.isDatasetVisible(datasetIndex)) {
      final meta = chart.getDatasetMeta(datasetIndex);
      final element = helpers.valueAt(meta.data, items[0].$index!) as Element?;

      // don't count items that are skipped (null data)
      if (element != null && !jsTruthy(element.$view!['skip'])) {
        elements.add(element);
      }
    }
  }

  return elements;
}

/// JS `a.sort(compare)` is stable (ES2019); Dart's `List.sort` is not
/// guaranteed to be.
/// PORT NOTE: stable insertion sort.
void _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  for (var i = 1; i < list.length; i++) {
    final item = list[i];
    var j = i - 1;
    while (j >= 0 && compare(list[j], item) > 0) {
      list[j + 1] = list[j];
      j--;
    }
    list[j + 1] = item;
  }
}

/// @interface IInteractionOptions
///
/// If true, only consider items that intersect the point
/// @name IInterfaceOptions#boolean
/// @type Boolean

/// Contains interaction related functions
/// @namespace Chart.Interaction
class Interaction {
  Interaction._();

  /// Helper function for different modes
  static final Map<String, InteractionModeFn> modes = <String, InteractionModeFn>{
    'single': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      final elements = <Element>[];

      _parseVisibleItems(chart, (Element element) {
        if (element.inRange(_num(position['x']), _num(position['y']))) {
          elements.add(element);
          return;
        }
      });

      return elements.sublist(0, elements.isEmpty ? 0 : 1);
    },

    /// @function Chart.Interaction.modes.label
    /// @deprecated since version 2.4.0
    /// @todo remove at version 3
    /// @private
    'label': _indexMode,

    /// Returns items at the same index. If the options.intersect parameter is true, we only return items if we intersect something
    /// If the options.intersect mode is false, we find the nearest item and return the items at the same index as that item
    /// @function Chart.Interaction.modes.index
    /// @since v2.4.0
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @param options {IInteractionOptions} options to use during interaction
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'index': _indexMode,

    /// Returns items in the same dataset. If the options.intersect parameter is true, we only return items if we intersect something
    /// If the options.intersect is false, we find the nearest item and return the items in that dataset
    /// @function Chart.Interaction.modes.dataset
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @param options {IInteractionOptions} options to use during interaction
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'dataset': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      var items = jsTruthy(options?['intersect'])
          ? _getIntersectItems(chart, position)
          : _getNearestItems(chart, position, false);

      if (items.isNotEmpty) {
        items = chart.getDatasetMeta(items[0].$datasetIndex!).data;
      }

      return items;
    },

    /// @function Chart.Interaction.modes.x-axis
    /// @deprecated since version 2.4.0. Use index mode and intersect == true
    /// @todo remove at version 3
    /// @private
    'x-axis': (Chart chart, Object e, Map<String, dynamic>? options) {
      return _indexMode(chart, e, true);
    },

    /// Point mode returns all elements that hit test based on the event position
    /// of the event
    /// @function Chart.Interaction.modes.intersect
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'point': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      return _getIntersectItems(chart, position);
    },

    /// nearest mode returns the element closest to the point
    /// @function Chart.Interaction.modes.intersect
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @param options {IInteractionOptions} options to use
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'nearest': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      final nearestItems = _getNearestItems(chart, position, jsTruthy(options?['intersect']));

      // We have multiple items at the same distance from the event. Now sort by smallest
      if (nearestItems.length > 1) {
        _stableSort(nearestItems, (Element a, Element b) {
          final sizeA = a.getArea();
          final sizeB = b.getArea();
          var ret = sizeA - sizeB;

          if (ret == 0) {
            // if equal sort by dataset index
            ret = (_num(a.$datasetIndex) - _num(b.$datasetIndex));
          }

          // PORT NOTE: JS comparators return any number (NaN counts as 0).
          return ret.isNaN ? 0 : ret.sign.toInt();
        });
      }

      // Return only 1 item
      return nearestItems.sublist(0, nearestItems.isEmpty ? 0 : 1);
    },

    /// x mode returns the elements that hit-test at the current x coordinate
    /// @function Chart.Interaction.modes.x
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @param options {IInteractionOptions} options to use
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'x': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      var items = <Element>[];
      var intersectsItem = false;

      _parseVisibleItems(chart, (Element element) {
        if (element.inXRange(_num(position['x']))) {
          items.add(element);
        }

        if (element.inRange(_num(position['x']), _num(position['y']))) {
          intersectsItem = true;
        }
      });

      // If we want to trigger on an intersect and we don't have any items
      // that intersect the position, return nothing
      if (jsTruthy(options?['intersect']) && !intersectsItem) {
        items = <Element>[];
      }
      return items;
    },

    /// y mode returns the elements that hit-test at the current y coordinate
    /// @function Chart.Interaction.modes.y
    /// @param chart {chart} the chart we are returning items from
    /// @param e {Event} the event we are find things at
    /// @param options {IInteractionOptions} options to use
    /// @return {Chart.Element[]} Array of elements that are under the point. If none are found, an empty array is returned
    'y': (Chart chart, Object e, Map<String, dynamic>? options) {
      final position = _getRelativePosition(e, chart);
      var items = <Element>[];
      var intersectsItem = false;

      _parseVisibleItems(chart, (Element element) {
        if (element.inYRange(_num(position['y']))) {
          items.add(element);
        }

        if (element.inRange(_num(position['x']), _num(position['y']))) {
          intersectsItem = true;
        }
      });

      // If we want to trigger on an intersect and we don't have any items
      // that intersect the position, return nothing
      if (jsTruthy(options?['intersect']) && !intersectsItem) {
        items = <Element>[];
      }
      return items;
    },
  };
}
