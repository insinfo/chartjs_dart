// Port of Chart.js 2.6.0 `src/controllers/controller.polarArea.js`.

import 'dart:math' as math;

import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../elements/element_arc.dart';
import '../js_compat.dart';
import '../scales/scale_radial_linear.dart';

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
/// `Chart.defaults.polarArea` and `Chart.controllers.polarArea`.
void initControllerPolarArea() {
  Chart.defaults['polarArea'] = <String, dynamic>{
    'scale': <String, dynamic>{
      'type': 'radialLinear',
      'angleLines': <String, dynamic>{
        'display': false,
      },
      'gridLines': <String, dynamic>{
        'circular': true,
      },
      'pointLabels': <String, dynamic>{
        'display': false,
      },
      'ticks': <String, dynamic>{
        'beginAtZero': true,
      },
    },

    // Boolean - Whether to animate the rotation of the chart
    'animation': <String, dynamic>{
      'animateRotate': true,
      'animateScale': true,
    },

    'startAngle': -0.5 * math.pi,
    'aspectRatio': 1,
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
              final arc = meta.data[i];
              final custom = arc.custom ?? const <String, dynamic>{};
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
          meta.data[index].hidden = !meta.data[index].hidden;
        }

        chart.update();
      },
    },

    // Need to override these to give a nice default
    'tooltips': <String, dynamic>{
      'callbacks': <String, dynamic>{
        'title': () {
          return '';
        },
        'label': (dynamic tooltipItem, dynamic data) {
          final item = tooltipItem as Map;
          final label = helpers.valueAt((data as Map)['labels'] as List?, (item['index'] as num).toInt());
          return '${_str(label)}: ${_str(item['yLabel'])}';
        },
      },
    },
  };

  Chart.controllers['polarArea'] = PolarAreaController.new;
}

/// JS `Chart.controllers.polarArea`.
class PolarAreaController extends DatasetController {
  PolarAreaController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get dataElementType => Arc.new;

  /// Set by [update].
  num? outerRadius;

  /// Set by [update].
  num? innerRadius;

  /// JS `linkScales: helpers.noop`.
  @override
  void linkScales() {}

  @override
  void update([bool reset = false]) {
    final me = this;
    final chart = me.chart;
    final chartArea = chart.chartArea!;
    final meta = me.getMeta();
    final opts = chart.options;
    final arcOpts = (opts['elements'] as Map)['arc'] as Map;
    final minSize = math.min((chartArea['right'] as num) - (chartArea['left'] as num),
        (chartArea['bottom'] as num) - (chartArea['top'] as num));
    chart.outerRadius = math.max((minSize - (arcOpts['borderWidth'] as num) / 2) / 2, 0);
    chart.innerRadius = math.max(
        jsTruthy(opts['cutoutPercentage']) ? (chart.outerRadius! / 100) * (opts['cutoutPercentage'] as num) : 1, 0);
    chart.radiusLength = (chart.outerRadius! - chart.innerRadius!) / chart.getVisibleDatasetCount();

    me.outerRadius = chart.outerRadius! - (chart.radiusLength! * me.index);
    me.innerRadius = me.outerRadius! - chart.radiusLength!;

    meta.extra['count'] = me.countVisibleElements();

    helpers.each(meta.data, (Object? arc, Object? index) {
      me.updateElement(arc as Element, index as int, reset);
    });
  }

  @override
  void updateElement(Element arc, int index, [bool reset = false]) {
    final me = this;
    final chart = me.chart;
    final dataset = me.getDataset();
    final opts = chart.options;
    final animationOpts = opts['animation'];
    final animateRotate = animationOpts is Map ? animationOpts['animateRotate'] : null;
    final animateScale = animationOpts is Map ? animationOpts['animateScale'] : null;
    final scale = chart.scale as RadialLinearScale;
    const getValueAtIndexOrDefault = helpers.getValueAtIndexOrDefault;
    final labels = chart.data['labels'] as List?;
    final data = dataset['data'] as List?;

    final circumference = me.calculateCircumference(helpers.valueAt(data, index));
    final centerX = scale.xCenter;
    final centerY = scale.yCenter;

    // If there is NaN data before us, we need to calculate the starting angle correctly.
    // We could be way more efficient here, but its unlikely that the polar area chart will have a lot of data
    var visibleCount = 0;
    final meta = me.getMeta();
    for (var i = 0; i < index; ++i) {
      if (!_isNaNAt(data, i) && !meta.data[i].hidden) {
        ++visibleCount;
      }
    }

    // var negHalfPI = -0.5 * Math.PI;
    final datasetStartAngle = opts['startAngle'] as num;
    final distance = arc.hidden ? 0 : scale.getDistanceFromCenterForValue(helpers.valueAt(data, index));
    final startAngle = datasetStartAngle + (circumference * visibleCount);
    final endAngle = startAngle + (arc.hidden ? 0 : circumference);

    final resetRadius = jsTruthy(animateScale) ? 0 : scale.getDistanceFromCenterForValue(helpers.valueAt(data, index));

    // Utility
    arc.$datasetIndex = me.index;
    arc.$index = index;
    arc.$scale = scale;

    // Desired view properties
    arc.$model = ElementModel(arcShape)
      ..setSlot(ArcSlots.x, centerX)
      ..setSlot(ArcSlots.y, centerY)
      ..setSlot(ArcSlots.innerRadius, 0)
      ..setSlot(ArcSlots.outerRadius, reset ? resetRadius : distance)
      ..setSlot(ArcSlots.startAngle, reset && jsTruthy(animateRotate) ? datasetStartAngle : startAngle)
      ..setSlot(ArcSlots.endAngle, reset && jsTruthy(animateRotate) ? datasetStartAngle : endAngle)
      ..setSlot(ArcSlots.label, getValueAtIndexOrDefault(labels, index, helpers.valueAt(labels, index)));

    // Apply border and fill style
    me.removeHoverStyle(arc);

    arc.pivot();
  }

  @override
  void removeHoverStyle(Element arc, [Map? elementOpts]) {
    super.removeHoverStyle(arc, (chart.options['elements'] as Map)['arc'] as Map);
  }

  int countVisibleElements() {
    final dataset = getDataset();
    final meta = getMeta();
    var count = 0;

    helpers.each(meta.data, (Object? element, Object? index) {
      if (!_isNaNAt(dataset['data'], index as int) && !(element as Element).hidden) {
        count++;
      }
    });

    return count;
  }

  /// [value] is a value of the dataset data array.
  double calculateCircumference(Object? value) {
    final count = getMeta().extra['count'] as num?;
    if (count != null && count > 0 && !_isNaN(value)) {
      return (2 * math.pi) / count;
    }
    return 0;
  }
}
