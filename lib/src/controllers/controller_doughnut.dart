// Port of Chart.js 2.6.0 `src/controllers/controller.doughnut.js`.

import 'dart:math' as math;

import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../elements/element_arc.dart';
import '../js_compat.dart';

/// PORT NOTE: Dart-only. JS `isNaN(value)` for a value read (in bounds) from a
/// data array: Dart `null` stands for the JS `null` stored in the array, and
/// `isNaN(null) === false` (`Number(null) === 0`).
bool _isNaN(Object? value) {
  if (value == null) {
    return false;
  }
  if (value is List) {
    return jsIsNaN(value.map((e) => e == null ? '' : jsToString(e)).join(','));
  }
  return jsIsNaN(value);
}

/// PORT NOTE: Dart-only. JS `isNaN(array[index])`: out of bounds gives
/// `undefined` (`isNaN(undefined) === true`).
bool _isNaNAt(Object? array, int index) {
  if (array is! List || index < 0 || index >= array.length) {
    return true;
  }
  return _isNaN(array[index]);
}

/// PORT NOTE: Dart-only. JS `ToNumber(value)` (used by relational operators):
/// `undefined` -> NaN, `null` -> 0, arrays through their string form.
double _toNumber(Object? value) {
  if (value == null) {
    return double.nan;
  }
  if (value is List) {
    return jsNumber(value.map((e) => e == null ? '' : jsToString(e)).join(','));
  }
  if (value is num || value is String || value is bool) {
    return jsNumber(value);
  }
  return double.nan;
}

/// PORT NOTE: Dart-only. JS string concatenation of a value (`'' + value`).
String _str(Object? value) {
  if (value == null) {
    return 'undefined';
  }
  if (value is List) {
    return value.map((e) => e == null ? '' : _str(e)).join(',');
  }
  return jsToString(value);
}

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.doughnut`, `Chart.defaults.pie`, `Chart.controllers.doughnut`
/// and `Chart.controllers.pie`.
void initControllerDoughnut() {
  final defaults = Chart.defaults;

  defaults['doughnut'] = <String, dynamic>{
    'animation': <String, dynamic>{
      // Boolean - Whether we animate the rotation of the Doughnut
      'animateRotate': true,
      // Boolean - Whether we animate scaling the Doughnut from the centre
      'animateScale': false,
    },
    'aspectRatio': 1,
    'hover': <String, dynamic>{
      'mode': 'single',
    },
    'legendCallback': (Chart chart) {
      final text = <String>[];
      text.add('<ul class="${chart.id}-legend">');

      final data = chart.data;
      final datasets = data['datasets'] as List;
      final labels = data['labels'] as List;

      if (datasets.isNotEmpty) {
        final ds0 = datasets[0] as Map;
        final ds0Data = ds0['data'] as List;
        for (var i = 0; i < ds0Data.length; ++i) {
          // PORT NOTE: JS `backgroundColor[i]` (a character when it is a string).
          final bg = ds0['backgroundColor'];
          final Object? color = bg is List
              ? helpers.valueAt(bg, i)
              : bg is String
                  ? (i < bg.length ? bg[i] : null)
                  : null;
          text.add('<li><span style="background-color:${_str(color)}"></span>');
          final label = helpers.valueAt(labels, i);
          if (jsTruthy(label)) {
            text.add(_str(label));
          }
          text.add('</li>');
        }
      }

      text.add('</ul>');
      return text.join('');
    },
    'legend': <String, dynamic>{
      'labels': <String, dynamic>{
        'generateLabels': (Chart chart) {
          final data = chart.data;
          final labels = data['labels'] as List;
          final datasets = data['datasets'] as List;
          if (labels.isNotEmpty && datasets.isNotEmpty) {
            final result = <Map<String, dynamic>>[];
            for (var i = 0; i < labels.length; i++) {
              final label = labels[i];
              final meta = chart.getDatasetMeta(0);
              final ds = datasets[0] as Map;
              final Element? arc = helpers.valueAt(meta.data, i) as Element?;
              final custom = (arc != null ? arc.custom : null) ?? const <String, dynamic>{};
              const getValueAtIndexOrDefault = helpers.getValueAtIndexOrDefault;
              final arcOpts = (chart.options['elements'] as Map)['arc'] as Map;
              final fill = jsTruthy(custom['backgroundColor'])
                  ? custom['backgroundColor']
                  : getValueAtIndexOrDefault(ds['backgroundColor'], i, arcOpts['backgroundColor']);
              final stroke = jsTruthy(custom['borderColor'])
                  ? custom['borderColor']
                  : getValueAtIndexOrDefault(ds['borderColor'], i, arcOpts['borderColor']);
              final bw = jsTruthy(custom['borderWidth'])
                  ? custom['borderWidth']
                  : getValueAtIndexOrDefault(ds['borderWidth'], i, arcOpts['borderWidth']);

              result.add(<String, dynamic>{
                'text': label,
                'fillStyle': fill,
                'strokeStyle': stroke,
                'lineWidth': bw,
                'hidden': _isNaNAt(ds['data'], i) || meta.data[i].hidden,

                // Extra data used for toggling the correct item
                'index': i,
              });
            }
            return result;
          }
          return <Map<String, dynamic>>[];
        },
      },

      // PORT NOTE: the JS `this` (the legend) is received as the extra last argument.
      'onClick': (dynamic e, dynamic legendItem, dynamic legend) {
        final index = ((legendItem as Map)['index'] as num).toInt();
        final chart = legend.chart as Chart;
        int i, ilen;
        ChartMeta meta;

        ilen = ((chart.data['datasets'] as List?) ?? const <dynamic>[]).length;
        for (i = 0; i < ilen; ++i) {
          meta = chart.getDatasetMeta(i);
          // toggle visibility of index if exists
          if (index < meta.data.length) {
            meta.data[index].hidden = !meta.data[index].hidden;
          }
        }

        chart.update();
      },
    },

    // The percentage of the chart that we cut out of the middle.
    'cutoutPercentage': 50,

    // The rotation of the chart, where the first data arc begins.
    'rotation': math.pi * -0.5,

    // The total circumference of the chart.
    'circumference': math.pi * 2.0,

    // Need to override these to give a nice default
    'tooltips': <String, dynamic>{
      'callbacks': <String, dynamic>{
        'title': () {
          return '';
        },
        'label': (dynamic tooltipItem, dynamic data) {
          final item = tooltipItem as Map;
          final d = data as Map;
          final index = (item['index'] as num).toInt();
          Object? dataLabel = helpers.valueAt(d['labels'] as List?, index);
          final value = ': ${_str(helpers.valueAt(
            ((d['datasets'] as List)[(item['datasetIndex'] as num).toInt()] as Map)['data'] as List?,
            index,
          ))}';

          if (helpers.isArray(dataLabel)) {
            // show value on first line of multiline label
            // need to clone because we are changing the value
            final cloned = List<dynamic>.of(dataLabel as List);
            cloned[0] = _str(cloned[0]) + value;
            dataLabel = cloned;
          } else {
            dataLabel = _str(dataLabel) + value;
          }

          return dataLabel;
        },
      },
    },
  };

  defaults['pie'] = helpers.clone(defaults['doughnut'] as Map);
  helpers.extend(defaults['pie'], <String, dynamic>{
    'cutoutPercentage': 0,
  });

  Chart.controllers['doughnut'] = Chart.controllers['pie'] = DoughnutController.new;
}

/// JS `Chart.controllers.doughnut` / `Chart.controllers.pie`.
class DoughnutController extends DatasetController {
  DoughnutController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get dataElementType => Arc.new;

  /// Set by [update].
  num? outerRadius;

  /// Set by [update].
  num? innerRadius;

  /// JS `linkScales: helpers.noop`.
  @override
  void linkScales() {}

  // Get index of the dataset in relation to the visible datasets. This allows determining the inner and outer radius correctly
  int getRingIndex(int datasetIndex) {
    var ringIndex = 0;

    for (var j = 0; j < datasetIndex; ++j) {
      if (chart.isDatasetVisible(j)) {
        ++ringIndex;
      }
    }

    return ringIndex;
  }

  @override
  void update([bool reset = false]) {
    final me = this;
    final chart = me.chart,
        chartArea = chart.chartArea!,
        opts = chart.options,
        arcOpts = (opts['elements'] as Map)['arc'] as Map,
        availableWidth = (chartArea['right'] as num) - (chartArea['left'] as num) - (arcOpts['borderWidth'] as num),
        availableHeight = (chartArea['bottom'] as num) - (chartArea['top'] as num) - (arcOpts['borderWidth'] as num);
    var minSize = math.min(availableWidth, availableHeight);
    var offset = <String, dynamic>{
      'x': 0,
      'y': 0,
    };
    final meta = me.getMeta(),
        cutoutPercentage = opts['cutoutPercentage'],
        circumference = opts['circumference'] as num;

    // If the chart's circumference isn't a full circle, calculate minSize as a ratio of the width/height of the arc
    if (circumference < math.pi * 2.0) {
      var startAngle = jsMod(opts['rotation'] as num, math.pi * 2.0);
      startAngle += math.pi *
          2.0 *
          (startAngle >= math.pi
              ? -1
              : startAngle < -math.pi
                  ? 1
                  : 0);
      final endAngle = startAngle + circumference;
      final start = <String, dynamic>{'x': math.cos(startAngle), 'y': math.sin(startAngle)};
      final end = <String, dynamic>{'x': math.cos(endAngle), 'y': math.sin(endAngle)};
      final contains0 =
          (startAngle <= 0 && 0 <= endAngle) || (startAngle <= math.pi * 2.0 && math.pi * 2.0 <= endAngle);
      final contains90 = (startAngle <= math.pi * 0.5 && math.pi * 0.5 <= endAngle) ||
          (startAngle <= math.pi * 2.5 && math.pi * 2.5 <= endAngle);
      final contains180 =
          (startAngle <= -math.pi && -math.pi <= endAngle) || (startAngle <= math.pi && math.pi <= endAngle);
      final contains270 = (startAngle <= -math.pi * 0.5 && -math.pi * 0.5 <= endAngle) ||
          (startAngle <= math.pi * 1.5 && math.pi * 1.5 <= endAngle);
      final cutout = (cutoutPercentage as num) / 100.0;
      final double sx = start['x'], sy = start['y'], ex = end['x'], ey = end['y'];
      final min = <String, dynamic>{
        'x': contains180 ? -1 : math.min(sx * (sx < 0 ? 1 : cutout), ex * (ex < 0 ? 1 : cutout)),
        'y': contains270 ? -1 : math.min(sy * (sy < 0 ? 1 : cutout), ey * (ey < 0 ? 1 : cutout)),
      };
      final max = <String, dynamic>{
        'x': contains0 ? 1 : math.max(sx * (sx > 0 ? 1 : cutout), ex * (ex > 0 ? 1 : cutout)),
        'y': contains90 ? 1 : math.max(sy * (sy > 0 ? 1 : cutout), ey * (ey > 0 ? 1 : cutout)),
      };
      final size = <String, dynamic>{
        'width': ((max['x'] as num) - (min['x'] as num)) * 0.5,
        'height': ((max['y'] as num) - (min['y'] as num)) * 0.5,
      };
      minSize = math.min(availableWidth / (size['width'] as num), availableHeight / (size['height'] as num));
      offset = <String, dynamic>{
        'x': ((max['x'] as num) + (min['x'] as num)) * -0.5,
        'y': ((max['y'] as num) + (min['y'] as num)) * -0.5,
      };
    }

    chart.borderWidth = me.getMaxBorderWidth(meta.data);
    chart.outerRadius = math.max((minSize - chart.borderWidth!) / 2, 0);
    chart.innerRadius =
        math.max(jsTruthy(cutoutPercentage) ? (chart.outerRadius! / 100) * (cutoutPercentage as num) : 0, 0);
    chart.radiusLength = (chart.outerRadius! - chart.innerRadius!) / chart.getVisibleDatasetCount();
    chart.offsetX = (offset['x'] as num) * chart.outerRadius!;
    chart.offsetY = (offset['y'] as num) * chart.outerRadius!;

    meta.total = me.calculateTotal();

    me.outerRadius = chart.outerRadius! - (chart.radiusLength! * me.getRingIndex(me.index));
    me.innerRadius = math.max(me.outerRadius! - chart.radiusLength!, 0);

    helpers.each(meta.data, (Object? arc, Object? index) {
      me.updateElement(arc as Element, index as int, reset);
    });
  }

  @override
  void updateElement(Element arc, int index, [bool reset = false]) {
    final me = this;
    final chart = me.chart,
        chartArea = chart.chartArea!,
        opts = chart.options,
        animationOpts = opts['animation'],
        animateRotate = animationOpts is Map ? animationOpts['animateRotate'] : null,
        animateScale = animationOpts is Map ? animationOpts['animateScale'] : null,
        centerX = ((chartArea['left'] as num) + (chartArea['right'] as num)) / 2,
        centerY = ((chartArea['top'] as num) + (chartArea['bottom'] as num)) / 2,
        startAngle = opts['rotation'], // non reset case handled later
        endAngle = opts['rotation'], // non reset case handled later
        dataset = me.getDataset(),
        circumference = reset && jsTruthy(animateRotate)
            ? 0
            : arc.hidden
                ? 0
                : me.calculateCircumference(helpers.valueAt(dataset['data'] as List?, index)) *
                    ((opts['circumference'] as num) / (2.0 * math.pi)),
        innerRadius = reset && jsTruthy(animateScale) ? 0 : me.innerRadius,
        outerRadius = reset && jsTruthy(animateScale) ? 0 : me.outerRadius;
    const valueAtIndexOrDefault = helpers.getValueAtIndexOrDefault;

    // Utility
    arc.$datasetIndex = me.index;
    arc.$index = index;

    // Desired view properties
    arc.$model = ElementModel(arcShape)
      ..setSlot(ArcSlots.x, centerX + chart.offsetX!)
      ..setSlot(ArcSlots.y, centerY + chart.offsetY!)
      ..setSlot(ArcSlots.startAngle, startAngle)
      ..setSlot(ArcSlots.endAngle, endAngle)
      ..setSlot(ArcSlots.circumference, circumference)
      ..setSlot(ArcSlots.outerRadius, outerRadius)
      ..setSlot(ArcSlots.innerRadius, innerRadius)
      ..setSlot(ArcSlots.label,
          valueAtIndexOrDefault(dataset['label'], index, helpers.valueAt(chart.data['labels'] as List?, index)));

    final model = arc.$model!;
    // Resets the visual styles
    removeHoverStyle(arc);

    // Set correct angles if not resetting
    if (!reset || !jsTruthy(animateRotate)) {
      if (index == 0) {
        model['startAngle'] = opts['rotation'];
      } else {
        model['startAngle'] = me.getMeta().data[index - 1].$model!['endAngle'];
      }

      model['endAngle'] = (model['startAngle'] as num) + (model['circumference'] as num);
    }

    arc.pivot();
  }

  @override
  void removeHoverStyle(Element arc, [Map? elementOpts]) {
    super.removeHoverStyle(arc, (chart.options['elements'] as Map)['arc'] as Map);
  }

  num calculateTotal() {
    final dataset = getDataset();
    final meta = getMeta();
    num total = 0;
    Object? value;

    helpers.each(meta.data, (Object? element, Object? index) {
      value = helpers.valueAt(dataset['data'] as List?, index as int);
      if (!_isNaNAt(dataset['data'], index) && !(element as Element).hidden) {
        total += jsNumber(value).abs();
      }
    });

    /* if (total === 0) {
				total = NaN;
			}*/

    return total;
  }

  /// [value] is a value of the dataset data array.
  double calculateCircumference(Object? value) {
    final total = getMeta().total;
    if (total != null && total > 0 && !_isNaN(value)) {
      return (math.pi * 2.0) * (jsNumber(value) / total);
    }
    return 0;
  }

  // gets the max border or hover width to properly scale pie charts
  num getMaxBorderWidth(List<Element> elements) {
    num max = 0;
    final index = this.index, length = elements.length;
    Object? borderWidth, hoverWidth;

    for (var i = 0; i < length; i++) {
      borderWidth = elements[i].$model != null ? elements[i].$model!['borderWidth'] : 0;
      hoverWidth = elements[i].$chart != null
          ? (((elements[i].$chart!.config['data'] as Map)['datasets'] as List)[index] as Map)['hoverBorderWidth']
          : 0;

      // PORT NOTE: JS relational comparison (`borderWidth > max`) coerces the
      // values to numbers; the (numeric) value is kept.
      max = _toNumber(borderWidth) > max ? _toNumber(borderWidth) : max;
      max = _toNumber(hoverWidth) > max ? _toNumber(hoverWidth) : max;
    }
    return max;
  }
}
