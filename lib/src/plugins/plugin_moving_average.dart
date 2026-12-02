// Moving average plugin (not part of Chart.js 2.6.0).
//
// Implements upstream feature request chartjs/Chart.js#11314 ("add option to
// show arithmetic moving average like excel graph"): the Excel "Moving
// Average" trendline. A dataset with a `movingAverage` option gets a derived
// line dataset, inserted right after it and recomputed on each update, so the
// legend, tooltips, animations and scales handle it like any other dataset.
//
// ```dart
// 'datasets': [
//   {
//     'type': 'bar',
//     'label': 'Positive cases',
//     'data': weeklyCases,
//     'movingAverage': {
//       'period': 4,
//       'label': '4 weeks moving average',
//       'borderColor': 'red',
//       'borderDash': [6, 3],
//     },
//   },
// ],
// ```
//
// `movingAverage` is the period (`'movingAverage': 4`), an options map (the
// `period` plus any line dataset option, which override the defaults below),
// or a list of those for several trendlines.

import '../core/core_controller.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_plugin.dart';
import '../js_compat.dart';

/// Arithmetic moving average of [data] over [period] points, like Excel's
/// "Moving Average" trendline: the value at index `i` is the mean of the
/// values at `i - period + 1 .. i`, and the first `period - 1` values are
/// `null`.
///
/// Items can be numbers or `{x, y}` maps (the result keeps `x` and averages
/// `y`). `null` and non-numeric values are skipped in the mean; a window
/// without numbers gives `null`.
List<dynamic> movingAverage(List<dynamic> data, int period) {
  if (period < 1) {
    throw ArgumentError.value(period, 'period', 'must be at least 1');
  }
  num? valueOf(Object? item) {
    final value = item is Map ? item['y'] : item;
    return value is num && value.isFinite ? value : null;
  }

  final result = <dynamic>[];
  for (var i = 0; i < data.length; ++i) {
    num? average;
    if (i >= period - 1) {
      var sum = 0.0;
      var count = 0;
      for (var j = i - period + 1; j <= i; ++j) {
        final v = valueOf(data[j]);
        if (v != null) {
          sum += v;
          count++;
        }
      }
      average = count > 0 ? sum / count : null;
    }
    final item = data[i];
    result.add(item is Map ? <String, dynamic>{'x': item['x'], 'y': average} : average);
  }
  return result;
}

/// Derived dataset -> source dataset.
final Expando<Map> _sourceOf = Expando<Map>('movingAverageSource');

/// Source dataset -> its derived datasets (one per `movingAverage` entry).
final Expando<List<Map<String, dynamic>>> _derivedOf = Expando<List<Map<String, dynamic>>>('movingAverageDerived');

/// Source dataset -> its visibility at the last update.
final Expando<bool> _lastVisible = Expando<bool>('movingAverageVisible');

/// Whether [dataset] was created by the moving average plugin.
bool isMovingAverageDataset(Object? dataset) => dataset is Map && _sourceOf[dataset] != null;

List<Map<String, dynamic>> _entries(Object? option) {
  if (option == null || option == false) {
    return const [];
  }
  if (option is List) {
    return [for (final item in option) ..._entries(item)];
  }
  if (option is num) {
    return [
      <String, dynamic>{'period': option}
    ];
  }
  if (option is Map) {
    return [Map<String, dynamic>.from(option)];
  }
  return const [];
}

Object? _firstColor(Object? color) {
  if (color is List) {
    return color.isEmpty ? null : color.first;
  }
  return color;
}

void _configure(Map<String, dynamic> derived, Map source, Map<String, dynamic> entry) {
  final period = (entry['period'] as num).toInt();
  final color = _firstColor(source['borderColor']) ?? _firstColor(source['backgroundColor']);
  derived
    ..clear()
    ..addAll(<String, dynamic>{
      'type': 'line',
      'label': '$period per. Mov. Avg. (${jsToString(source['label'])})',
      if (color != null) 'borderColor': color,
      if (color != null) 'backgroundColor': color,
      'borderWidth': 2,
      'fill': false,
      'lineTension': 0,
      'pointRadius': 0,
      'pointHoverRadius': 0,
      'pointHitRadius': 4,
      if (source['xAxisID'] != null) 'xAxisID': source['xAxisID'],
      if (source['yAxisID'] != null) 'yAxisID': source['yAxisID'],
      if (source['hidden'] != null) 'hidden': source['hidden'],
    })
    ..addAll(entry..remove('period'));
  // The legend box is filled with backgroundColor: follow the line color.
  if (!entry.containsKey('backgroundColor') && derived['borderColor'] != null) {
    derived['backgroundColor'] = derived['borderColor'];
  }
  final data = source['data'];
  derived['data'] = movingAverage(data is List ? data : const [], period);
}

/// The `movingAverage` plugin, registered with the built-in plugins.
ChartPlugin initPluginMovingAverage() {
  return ChartPlugin(
    id: 'movingAverage',
    hooks: <String, Function>{
      'beforeUpdate': (Chart chart, dynamic options) {
        final datasets = chart.data['datasets'];
        if (datasets is! List) {
          return;
        }

        // Rebuild the list: sources followed by their derived datasets.
        final result = <dynamic>[];
        final pairs = <MapEntry<Map, Map<String, dynamic>>>[];
        for (final dataset in datasets) {
          if (isMovingAverageDataset(dataset)) {
            continue; // re-added after its source, if still wanted
          }
          result.add(dataset);
          if (dataset is! Map) {
            continue;
          }
          final entries = _entries(dataset['movingAverage'])
              .where((e) => e['period'] is num && (e['period'] as num) >= 1)
              .toList();
          if (entries.isEmpty) {
            _derivedOf[dataset] = null;
            continue;
          }
          final derivedList = _derivedOf[dataset] ?? <Map<String, dynamic>>[];
          while (derivedList.length < entries.length) {
            final derived = <String, dynamic>{};
            _sourceOf[derived] = dataset;
            derivedList.add(derived);
          }
          derivedList.length = entries.length;
          _derivedOf[dataset] = derivedList;
          for (var i = 0; i < entries.length; ++i) {
            _configure(derivedList[i], dataset, entries[i]);
            result.add(derivedList[i]);
            pairs.add(MapEntry(dataset, derivedList[i]));
          }
        }

        var changed = result.length != datasets.length;
        for (var i = 0; !changed && i < result.length; ++i) {
          changed = !identical(result[i], datasets[i]);
        }
        if (changed) {
          if (helpers.acceptsValue(datasets, <String, dynamic>{})) {
            // Item by item: a typed list (e.g. `List<Map<String, Object?>>`)
            // accepts each map but not an `Iterable<dynamic>`.
            datasets.clear();
            for (final dataset in result) {
              datasets.add(dataset);
            }
          } else {
            chart.data['datasets'] = result;
          }
        }

        // Hiding / showing a source (e.g. from the legend) does the same to its
        // trendlines, which can still be toggled on their own.
        final list = chart.data['datasets'] as List;
        for (final pair in pairs) {
          final sourceIndex = list.indexOf(pair.key);
          final derivedIndex = list.indexOf(pair.value);
          final visible = chart.isDatasetVisible(sourceIndex);
          final last = _lastVisible[pair.key];
          if (last != null && last != visible) {
            chart.getDatasetMeta(derivedIndex).hidden = visible ? null : true;
          }
        }
        for (final pair in pairs) {
          _lastVisible[pair.key] = chart.isDatasetVisible(list.indexOf(pair.key));
        }
      },
    },
  );
}
