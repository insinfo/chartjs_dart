// Port of Chart.js 2.6.0 `src/controllers/controller.bar.js`.

import 'dart:math' as math;

import '../core/core_canvas_helpers.dart' as canvasHelpers;
import '../core/core_controller.dart';
import '../core/core_dataset_controller.dart';
import '../core/core_element.dart';
import '../core/core_helpers.dart' as helpers;
import '../core/core_model.dart';
import '../core/core_scale.dart';
import '../elements/element_rectangle.dart';
import '../js_compat.dart';

/// PORT NOTE: Dart-only. JS `Number(array[index])`: `Number(undefined)` (out of
/// bounds) is `NaN` while `Number(null)` is `0`.
double _numberAt(Object? array, int index) {
  if (array is! List || index < 0 || index >= array.length) {
    return double.nan;
  }
  return jsNumber(array[index]);
}

/// JS `module.exports = function(Chart) {...}` side effects:
/// `Chart.defaults.bar`, `Chart.controllers.bar`, `Chart.defaults.horizontalBar`
/// and `Chart.controllers.horizontalBar`.
void initControllerBar() {
  Chart.defaults['bar'] = <String, dynamic>{
    'hover': <String, dynamic>{
      'mode': 'label',
    },
    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{
          'type': 'category',

          // Specific to Bar Controller
          'categoryPercentage': 0.8,
          'barPercentage': 0.9,

          // grid line settings
          'gridLines': <String, dynamic>{
            'offsetGridLines': true,
          },
        },
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear',
        },
      ],
    },
  };

  Chart.controllers['bar'] = BarController.new;

  // including horizontalBar in the bar file, instead of a file of its own
  // it extends bar (like pie extends doughnut)
  Chart.defaults['horizontalBar'] = <String, dynamic>{
    'hover': <String, dynamic>{
      'mode': 'label',
    },
    'scales': <String, dynamic>{
      'xAxes': <dynamic>[
        <String, dynamic>{
          'type': 'linear',
          'position': 'bottom',
        },
      ],
      'yAxes': <dynamic>[
        <String, dynamic>{
          'position': 'left',
          'type': 'category',

          // Specific to Horizontal Bar Controller
          'categoryPercentage': 0.8,
          'barPercentage': 0.9,

          // grid line settings
          'gridLines': <String, dynamic>{
            'offsetGridLines': true,
          },
        },
      ],
    },
    'elements': <String, dynamic>{
      'rectangle': <String, dynamic>{
        'borderSkipped': 'left',
      },
    },
    'tooltips': <String, dynamic>{
      'callbacks': <String, dynamic>{
        'title': (dynamic tooltipItems, dynamic data) {
          // Pick first xLabel for now
          Object? title = '';

          final items = tooltipItems as List;
          if (items.isNotEmpty) {
            final first = items[0] as Map;
            final labels = (data as Map)['labels'] as List;
            if (jsTruthy(first['yLabel'])) {
              title = first['yLabel'];
            } else if (labels.isNotEmpty && (first['index'] as num) < labels.length) {
              title = labels[(first['index'] as num).toInt()];
            }
          }

          return title;
        },
        'label': (dynamic tooltipItem, dynamic data) {
          final item = tooltipItem as Map;
          final datasetLabel =
              jsOr(((data as Map)['datasets'] as List)[(item['datasetIndex'] as num).toInt()]['label'], '');
          return '${jsToString(datasetLabel)}: ${jsToString(item['xLabel'])}';
        },
      },
    },
  };

  Chart.controllers['horizontalBar'] = HorizontalBarController.new;
}

/// JS `Chart.controllers.bar`.
class BarController extends DatasetController {
  BarController(super.chart, super.datasetIndex);

  @override
  ElementFactory? get dataElementType => Rectangle.new;

  /// JS `_ruler`.
  Map<String, dynamic>? $ruler;

  @override
  void initialize(Chart chart, int datasetIndex) {
    final me = this;
    ChartMeta meta;

    super.initialize(chart, datasetIndex);

    meta = me.getMeta();
    meta.stack = me.getDataset()['stack'];
    meta.bar = true;
  }

  @override
  void update([bool reset = false]) {
    final me = this;
    final elements = me.getMeta().data;
    int i, ilen;

    me.$ruler = me.getRuler();

    ilen = elements.length;
    for (i = 0; i < ilen; ++i) {
      me.updateElement(elements[i], i, reset);
    }
  }

  @override
  void updateElement(Element rectangle, int index, [bool reset = false]) {
    final me = this;
    final chart = me.chart;
    final meta = me.getMeta();
    final dataset = me.getDataset();
    final custom = rectangle.custom ?? const <String, dynamic>{};
    final rectangleOptions = (chart.options['elements'] as Map)['rectangle'] as Map;

    rectangle.$xScale = me.getScaleForId(meta.xAxisID);
    rectangle.$yScale = me.getScaleForId(meta.yAxisID);
    rectangle.$datasetIndex = me.index;
    rectangle.$index = index;

    rectangle.$model = ElementModel(rectangleShape)
      ..setSlot(RectangleSlots.datasetLabel, dataset['label'])
      ..setSlot(RectangleSlots.label, helpers.valueAt(chart.data['labels'] as List?, index))
      ..setSlot(RectangleSlots.borderSkipped,
          jsTruthy(custom['borderSkipped']) ? custom['borderSkipped'] : rectangleOptions['borderSkipped'])
      ..setSlot(
          RectangleSlots.backgroundColor,
          jsTruthy(custom['backgroundColor'])
              ? custom['backgroundColor']
              : helpers.getValueAtIndexOrDefault(
                  dataset['backgroundColor'], index, rectangleOptions['backgroundColor']))
      ..setSlot(
          RectangleSlots.borderColor,
          jsTruthy(custom['borderColor'])
              ? custom['borderColor']
              : helpers.getValueAtIndexOrDefault(dataset['borderColor'], index, rectangleOptions['borderColor']))
      ..setSlot(
          RectangleSlots.borderWidth,
          jsTruthy(custom['borderWidth'])
              ? custom['borderWidth']
              : helpers.getValueAtIndexOrDefault(dataset['borderWidth'], index, rectangleOptions['borderWidth']));

    me.updateElementGeometry(rectangle, index, reset);

    rectangle.pivot();
  }

  /// @private
  void updateElementGeometry(Element rectangle, int index, bool reset) {
    final me = this;
    final model = rectangle.$model!;
    final vscale = me.getValueScale()!;
    final base = vscale.getBasePixel().toDouble();
    final horizontal = vscale.isHorizontal();
    final ruler = me.$ruler ?? me.getRuler();
    final vpixels = me.calculateBarValuePixels(me.index, index);
    final ipixels = me.calculateBarIndexPixels(me.index, index, ruler);

    model['horizontal'] = horizontal;
    model['base'] = reset ? base : vpixels['base'];
    model['x'] = horizontal
        ? reset
            ? base
            : vpixels['head']
        : ipixels['center'];
    model['y'] = horizontal
        ? ipixels['center']
        : reset
            ? base
            : vpixels['head'];
    model['height'] = horizontal ? ipixels['size'] : null;
    model['width'] = horizontal ? null : ipixels['size'];
  }

  /// @private
  String? getValueScaleId() {
    return getMeta().yAxisID;
  }

  /// @private
  String? getIndexScaleId() {
    return getMeta().xAxisID;
  }

  /// @private
  Scale? getValueScale() {
    return getScaleForId(getValueScaleId());
  }

  /// @private
  Scale? getIndexScale() {
    return getScaleForId(getIndexScaleId());
  }

  /// Returns the effective number of stacks based on groups and bar visibility.
  /// @private
  int getStackCount([int? last]) {
    final me = this;
    final chart = me.chart;
    final scale = me.getIndexScale()!;
    final stacked = scale.options['stacked'];
    final ilen = last == null ? (chart.data['datasets'] as List).length : last + 1;
    final stacks = <Object?>[];
    int i;
    ChartMeta meta;

    for (i = 0; i < ilen; ++i) {
      meta = chart.getDatasetMeta(i);
      if (meta.bar == true &&
          chart.isDatasetVisible(i) &&
          (stacked == false ||
              (stacked == true && helpers.indexOf(stacks, meta.stack) == -1) ||
              (stacked == null && (meta.stack == null || helpers.indexOf(stacks, meta.stack) == -1)))) {
        stacks.add(meta.stack);
      }
    }

    return stacks.length;
  }

  /// Returns the stack index for the given dataset based on groups and bar visibility.
  /// @private
  int getStackIndex(int datasetIndex) {
    return getStackCount(datasetIndex) - 1;
  }

  /// @private
  Map<String, dynamic> getRuler() {
    final me = this;
    final scale = me.getIndexScale()!;
    final options = scale.options;
    final stackCount = me.getStackCount();
    final num fullSize = scale.isHorizontal() ? scale.width : scale.height;
    final tickSize = fullSize / scale.ticks.length;
    // PORT NOTE: JS `tickSize * undefined` is NaN (e.g. bar datasets in a
    // line chart, whose index scale has no categoryPercentage/barPercentage).
    final categorySize = tickSize * ((options['categoryPercentage'] as num?) ?? double.nan);
    final fullBarSize = categorySize / stackCount;
    num barSize = fullBarSize * ((options['barPercentage'] as num?) ?? double.nan);

    barSize = math.min(helpers.getValueOrDefault(options['barThickness'], barSize) as num,
        helpers.getValueOrDefault(options['maxBarThickness'], double.infinity) as num);

    return <String, dynamic>{
      'stackCount': stackCount,
      'tickSize': tickSize,
      'categorySize': categorySize,
      'categorySpacing': tickSize - categorySize,
      'fullBarSize': fullBarSize,
      'barSize': barSize,
      'barSpacing': fullBarSize - barSize,
      'scale': scale,
    };
  }

  /// Note: pixel values are not clamped to the scale area.
  /// @private
  Map<String, dynamic> calculateBarValuePixels(int datasetIndex, int index) {
    final me = this;
    final chart = me.chart;
    final meta = me.getMeta();
    final scale = me.getValueScale()!;
    final datasets = chart.data['datasets'] as List;
    final value = _numberAt((datasets[datasetIndex] as Map)['data'], index);
    final stacked = scale.options['stacked'];
    final stack = meta.stack;
    double start = 0;
    int i;
    ChartMeta imeta;
    double ivalue, base, head, size;

    if (jsTruthy(stacked) || (stacked == null && stack != null)) {
      for (i = 0; i < datasetIndex; ++i) {
        imeta = chart.getDatasetMeta(i);

        if (imeta.bar == true &&
            helpers.strictEquals(imeta.stack, stack) &&
            (imeta.controller as BarController).getValueScaleId() == scale.id &&
            chart.isDatasetVisible(i)) {
          ivalue = _numberAt((datasets[i] as Map)['data'], index);
          if ((value < 0 && ivalue < 0) || (value >= 0 && ivalue > 0)) {
            start += ivalue;
          }
        }
      }
    }

    base = scale.getPixelForValue(start).toDouble();
    head = scale.getPixelForValue(start + value).toDouble();
    size = (head - base) / 2;

    return <String, dynamic>{
      'size': size,
      'base': base,
      'head': head,
      'center': head + size / 2,
    };
  }

  /// @private
  Map<String, dynamic> calculateBarIndexPixels(int datasetIndex, int index, Map<String, dynamic> ruler) {
    final me = this;
    final scale = ruler['scale'] as Scale;
    final isCombo = me.chart.isCombo;
    final stackIndex = me.getStackIndex(datasetIndex);
    var base = scale.getPixelForValue(null, index, datasetIndex, isCombo).toDouble();
    final size = ruler['barSize'] as num;

    base -= isCombo ? (ruler['tickSize'] as num) / 2 : 0;
    base += (ruler['fullBarSize'] as num) * stackIndex;
    base += (ruler['categorySpacing'] as num) / 2;
    base += (ruler['barSpacing'] as num) / 2;

    return <String, dynamic>{
      'size': size,
      'base': base,
      'head': base + size,
      'center': base + size / 2,
    };
  }

  @override
  void draw([num? easingValue]) {
    final me = this;
    final chart = me.chart;
    final elements = me.getMeta().data;
    final dataset = me.getDataset();
    final ilen = elements.length;
    var i = 0;
    Object? d;

    canvasHelpers.clipArea(chart.ctx!, chart.chartArea!);

    for (; i < ilen; ++i) {
      d = helpers.valueAt(dataset['data'] as List?, i);
      if (d != null && !jsIsNaN(d)) {
        elements[i].draw();
      }
    }

    canvasHelpers.unclipArea(chart.ctx!);
  }

  @override
  void setHoverStyle(Element rectangle) {
    final dataset = (chart.data['datasets'] as List)[rectangle.$datasetIndex!] as Map;
    final index = rectangle.$index!;
    final custom = rectangle.custom ?? const <String, dynamic>{};
    final model = rectangle.$model!;

    model['backgroundColor'] = jsTruthy(custom['hoverBackgroundColor'])
        ? custom['hoverBackgroundColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['hoverBackgroundColor'], index, helpers.getHoverColor(model['backgroundColor']));
    model['borderColor'] = jsTruthy(custom['hoverBorderColor'])
        ? custom['hoverBorderColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['hoverBorderColor'], index, helpers.getHoverColor(model['borderColor']));
    model['borderWidth'] = jsTruthy(custom['hoverBorderWidth'])
        ? custom['hoverBorderWidth']
        : helpers.getValueAtIndexOrDefault(dataset['hoverBorderWidth'], index, model['borderWidth']);
  }

  @override
  void removeHoverStyle(Element rectangle, [Map? elementOpts]) {
    final dataset = (chart.data['datasets'] as List)[rectangle.$datasetIndex!] as Map;
    final index = rectangle.$index!;
    final custom = rectangle.custom ?? const <String, dynamic>{};
    final model = rectangle.$model!;
    final rectangleElementOptions = (chart.options['elements'] as Map)['rectangle'] as Map;

    model['backgroundColor'] = jsTruthy(custom['backgroundColor'])
        ? custom['backgroundColor']
        : helpers.getValueAtIndexOrDefault(
            dataset['backgroundColor'], index, rectangleElementOptions['backgroundColor']);
    model['borderColor'] = jsTruthy(custom['borderColor'])
        ? custom['borderColor']
        : helpers.getValueAtIndexOrDefault(dataset['borderColor'], index, rectangleElementOptions['borderColor']);
    model['borderWidth'] = jsTruthy(custom['borderWidth'])
        ? custom['borderWidth']
        : helpers.getValueAtIndexOrDefault(dataset['borderWidth'], index, rectangleElementOptions['borderWidth']);
  }
}

/// JS `Chart.controllers.horizontalBar` (`Chart.controllers.bar.extend({...})`).
class HorizontalBarController extends BarController {
  HorizontalBarController(super.chart, super.datasetIndex);

  /// @private
  @override
  String? getValueScaleId() {
    return getMeta().xAxisID;
  }

  /// @private
  @override
  String? getIndexScaleId() {
    return getMeta().yAxisID;
  }
}
