// Port of Chart.js 2.6.0 `src/core/core.layoutService.js`.
//
// `Chart.layoutService` is a namespace object in JS; here it is this library,
// imported with a prefix: `import 'core_layout_service.dart' as layoutService;`.

import 'dart:math' as math;

import '../js_compat.dart';
import 'core_controller.dart';
import 'core_helpers.dart' as helpers;

/// JS `@interface ILayoutItem`.
///
/// @prop {String} position - The position of the item in the chart layout. Possible values are
/// 'left', 'top', 'right', 'bottom', and 'chartArea'
/// @prop {Number} weight - The weight used to sort the item. Higher weights are further away from the chart area
/// @prop {Boolean} fullWidth - if true, and the item is horizontal, then push vertical boxes down
/// @prop {Function} isHorizontal - returns true if the layout item is horizontal (ie. top or bottom)
/// @prop {Function} update - Takes two parameters: width and height. Returns size of item
/// @prop {Function} getPadding -  Returns an object with padding on the edges
/// @prop {Number} width - Width of item. Must be valid after update()
/// @prop {Number} height - Height of item. Must be valid after update()
/// @prop {Number} left - Left edge of the item. Set by layout system and cannot be used in update
/// @prop {Number} top - Top edge of the item. Set by layout system and cannot be used in update
/// @prop {Number} right - Right edge of the item. Set by layout system and cannot be used in update
/// @prop {Number} bottom - Bottom edge of the item. Set by layout system and cannot be used in update
///
/// PORT NOTE: `getPadding` is optional in JS (`if (box.getPadding)`); here
/// it returns `null` when the item has no padding information.
abstract interface class LayoutItem {
  abstract String? position;
  abstract num? weight;
  abstract bool? fullWidth;

  abstract double left;
  abstract double top;
  abstract double right;
  abstract double bottom;
  abstract double width;
  abstract double height;

  bool isHorizontal();

  /// Returns the minimum size `{width, height}` of the item.
  Map<String, dynamic>? update(num maxWidth, num maxHeight, [Map<String, dynamic>? margins]);

  /// Returns `{left, top, right, bottom}` or `null`.
  Map<String, dynamic>? getPadding();

  void draw([Map<String, dynamic>? chartArea]);
}

List<LayoutItem> _filterByPosition(List<LayoutItem> array, String position) {
  return array.where((v) => v.position == position).toList();
}

void _sortByWeight(List<LayoutItem> array, bool reverse) {
  // PORT NOTE: JS stores a temporary `_tmpIndex_` on each item to get a
  // stable sort; an identity map does the same.
  final tmpIndex = Map<LayoutItem, int>.identity();
  for (var i = 0; i < array.length; i++) {
    tmpIndex[array[i]] = i;
  }
  array.sort((a, b) {
    final v0 = reverse ? b : a;
    final v1 = reverse ? a : b;
    final w0 = v0.weight ?? 0, w1 = v1.weight ?? 0;
    final num r = w0 == w1 ? tmpIndex[v0]! - tmpIndex[v1]! : w0 - w1;
    return r.sign.toInt();
  });
}

// The layout service is very self explanatory.  It's responsible for the layout within a chart.
// Scales, Legends and Plugins all rely on the layout service and can easily register to be placed anywhere they need
// It is this service's responsibility of carrying out that layout.

/// JS `Chart.layoutService.defaults`.
final Map<String, dynamic> defaults = <String, dynamic>{};

/// Register a box to a chart.
/// A box is simply a reference to an object that requires layout. eg. Scales, Legend, Title.
/// @param {Chart} chart - the chart to use
/// @param {ILayoutItem} item - the item to add to be layed out
void addBox(Chart chart, LayoutItem item) {
  chart.boxes ??= <LayoutItem>[];

  // initialize item with default values
  item.fullWidth = item.fullWidth ?? false;
  item.position = jsTruthy(item.position) ? item.position : 'top';
  item.weight = jsTruthy(item.weight) ? item.weight : 0;

  chart.boxes!.add(item);
}

/// Remove a layoutItem from a chart
/// @param {Chart} chart - the chart to remove the box from
/// @param {Object} layoutItem - the item to remove from the layout
void removeBox(Chart chart, LayoutItem layoutItem) {
  final index = chart.boxes != null ? chart.boxes!.indexOf(layoutItem) : -1;
  if (index != -1) {
    chart.boxes!.removeAt(index);
  }
}

/// Sets (or updates) options on the given `item`.
/// @param {Chart} chart - the chart in which the item lives (or will be added to)
/// @param {Object} item - the item to configure with the given options
/// @param {Object} options - the new item options.
void configure(Chart chart, LayoutItem item, Map options) {
  const props = ['fullWidth', 'position', 'weight'];
  final ilen = props.length;
  var i = 0;
  String prop;

  for (; i < ilen; ++i) {
    prop = props[i];
    if (options.containsKey(prop)) {
      switch (prop) {
        case 'fullWidth':
          item.fullWidth = options[prop] as bool?;
          break;
        case 'position':
          item.position = options[prop] as String?;
          break;
        case 'weight':
          item.weight = options[prop] as num?;
          break;
      }
    }
  }
}

/// Fits boxes of the given chart into the given size by having each box measure itself
/// then running a fitting algorithm
/// @param {Chart} chart - the chart
/// @param {Number} width - the width to fit into
/// @param {Number} height - the height to fit into
void update(Chart? chart, num width, num height) {
  if (chart == null) {
    return;
  }

  final layoutOptions = chart.options['layout'] as Map?;
  final padding = layoutOptions != null ? layoutOptions['padding'] : null;

  num leftPadding = 0;
  num rightPadding = 0;
  num topPadding = 0;
  num bottomPadding = 0;

  if (!jsIsNaN(padding is Map ? null : (padding ?? 0))) {
    // options.layout.padding is a number. assign to all
    // PORT NOTE: without `options.layout` JS gets `padding === null`
    // (`isNaN(null) === false`) and the arithmetic treats it as 0; here a
    // missing padding (Dart `null`) also takes this branch with 0.
    final p = padding == null ? 0 : jsNumber(padding);
    leftPadding = p;
    rightPadding = p;
    topPadding = p;
    bottomPadding = p;
  } else {
    final pm = padding as Map;
    leftPadding = (jsOr(pm['left'], 0) as num);
    rightPadding = (jsOr(pm['right'], 0) as num);
    topPadding = (jsOr(pm['top'], 0) as num);
    bottomPadding = (jsOr(pm['bottom'], 0) as num);
  }

  final boxes = chart.boxes ?? <LayoutItem>[];
  final leftBoxes = _filterByPosition(boxes, 'left');
  final rightBoxes = _filterByPosition(boxes, 'right');
  final topBoxes = _filterByPosition(boxes, 'top');
  final bottomBoxes = _filterByPosition(boxes, 'bottom');
  final chartAreaBoxes = _filterByPosition(boxes, 'chartArea');

  // Sort boxes by weight. A higher weight is further away from the chart area
  _sortByWeight(leftBoxes, true);
  _sortByWeight(rightBoxes, false);
  _sortByWeight(topBoxes, true);
  _sortByWeight(bottomBoxes, false);

  // Essentially we now have any number of boxes on each of the 4 sides.
  // Our canvas looks like the following.
  // The areas L1 and L2 are the left axes. R1 is the right axis, T1 is the top axis and
  // B1 is the bottom axis
  // There are also 4 quadrant-like locations (left to right instead of clockwise) reserved for chart overlays
  // These locations are single-box locations only, when trying to register a chartArea location that is already taken,
  // an error will be thrown.
  //
  // |----------------------------------------------------|
  // |                  T1 (Full Width)                   |
  // |----------------------------------------------------|
  // |    |    |                 T2                  |    |
  // |    |----|-------------------------------------|----|
  // |    |    | C1 |                           | C2 |    |
  // |    |    |----|                           |----|    |
  // |    |    |                                     |    |
  // | L1 | L2 |           ChartArea (C0)            | R1 |
  // |    |    |                                     |    |
  // |    |    |----|                           |----|    |
  // |    |    | C3 |                           | C4 |    |
  // |    |----|-------------------------------------|----|
  // |    |    |                 B1                  |    |
  // |----------------------------------------------------|
  // |                  B2 (Full Width)                   |
  // |----------------------------------------------------|
  //
  // What we do to find the best sizing, we do the following
  // 1. Determine the minimum size of the chart area.
  // 2. Split the remaining width equally between each vertical axis
  // 3. Split the remaining height equally between each horizontal axis
  // 4. Give each layout the maximum size it can be. The layout will return it's minimum size
  // 5. Adjust the sizes of each axis based on it's minimum reported size.
  // 6. Refit each axis
  // 7. Position each axis in the final location
  // 8. Tell the chart the final location of the chart area
  // 9. Tell any axes that overlay the chart area the positions of the chart area

  // Step 1
  final chartWidth = width - leftPadding - rightPadding;
  final chartHeight = height - topPadding - bottomPadding;
  final chartAreaWidth = chartWidth / 2; // min 50%
  final chartAreaHeight = chartHeight / 2; // min 50%

  // Step 2
  final verticalBoxWidth = (width - chartAreaWidth) / (leftBoxes.length + rightBoxes.length);

  // Step 3
  final horizontalBoxHeight = (height - chartAreaHeight) / (topBoxes.length + bottomBoxes.length);

  // Step 4
  num maxChartAreaWidth = chartWidth;
  num maxChartAreaHeight = chartHeight;
  final minBoxSizes = <Map<String, dynamic>>[];

  void getMinimumBoxSize(LayoutItem box) {
    Map<String, dynamic>? minSize;
    final isHorizontal = box.isHorizontal();

    if (isHorizontal) {
      minSize = box.update(box.fullWidth == true ? chartWidth : maxChartAreaWidth, horizontalBoxHeight);
      maxChartAreaHeight -= minSize!['height'] as num;
    } else {
      minSize = box.update(verticalBoxWidth, chartAreaHeight);
      maxChartAreaWidth -= minSize!['width'] as num;
    }

    minBoxSizes.add(<String, dynamic>{
      'horizontal': isHorizontal,
      'minSize': minSize,
      'box': box,
    });
  }

  [...leftBoxes, ...rightBoxes, ...topBoxes, ...bottomBoxes].forEach(getMinimumBoxSize);

  // If a horizontal box has padding, we move the left boxes over to avoid ugly charts (see issue #2478)
  num maxHorizontalLeftPadding = 0;
  num maxHorizontalRightPadding = 0;
  num maxVerticalTopPadding = 0;
  num maxVerticalBottomPadding = 0;

  for (final horizontalBox in [...topBoxes, ...bottomBoxes]) {
    final boxPadding = horizontalBox.getPadding();
    if (boxPadding != null) {
      maxHorizontalLeftPadding = math.max(maxHorizontalLeftPadding, boxPadding['left'] as num);
      maxHorizontalRightPadding = math.max(maxHorizontalRightPadding, boxPadding['right'] as num);
    }
  }

  for (final verticalBox in [...leftBoxes, ...rightBoxes]) {
    final boxPadding = verticalBox.getPadding();
    if (boxPadding != null) {
      maxVerticalTopPadding = math.max(maxVerticalTopPadding, boxPadding['top'] as num);
      maxVerticalBottomPadding = math.max(maxVerticalBottomPadding, boxPadding['bottom'] as num);
    }
  }

  // At this point, maxChartAreaHeight and maxChartAreaWidth are the size the chart area could
  // be if the axes are drawn at their minimum sizes.
  // Steps 5 & 6
  num totalLeftBoxesWidth = leftPadding;
  num totalRightBoxesWidth = rightPadding;
  num totalTopBoxesHeight = topPadding;
  num totalBottomBoxesHeight = bottomPadding;

  // Function to fit a box
  void fitBox(LayoutItem box) {
    final minBoxSize = helpers.findNextWhere(minBoxSizes, (minBox) {
      return identical((minBox as Map)['box'], box);
    }) as Map?;

    if (minBoxSize != null) {
      if (box.isHorizontal()) {
        final scaleMargin = <String, dynamic>{
          'left': math.max(totalLeftBoxesWidth, maxHorizontalLeftPadding),
          'right': math.max(totalRightBoxesWidth, maxHorizontalRightPadding),
          'top': 0,
          'bottom': 0,
        };

        // Don't use min size here because of label rotation. When the labels are rotated, their rotation highly depends
        // on the margin. Sometimes they need to increase in size slightly
        box.update(box.fullWidth == true ? chartWidth : maxChartAreaWidth, chartHeight / 2, scaleMargin);
      } else {
        box.update((minBoxSize['minSize'] as Map)['width'] as num, maxChartAreaHeight);
      }
    }
  }

  // Update, and calculate the left and right margins for the horizontal boxes
  [...leftBoxes, ...rightBoxes].forEach(fitBox);

  for (final box in leftBoxes) {
    totalLeftBoxesWidth += box.width;
  }

  for (final box in rightBoxes) {
    totalRightBoxesWidth += box.width;
  }

  // Set the Left and Right margins for the horizontal boxes
  [...topBoxes, ...bottomBoxes].forEach(fitBox);

  // Figure out how much margin is on the top and bottom of the vertical boxes
  for (final box in topBoxes) {
    totalTopBoxesHeight += box.height;
  }

  for (final box in bottomBoxes) {
    totalBottomBoxesHeight += box.height;
  }

  void finalFitVerticalBox(LayoutItem box) {
    final minBoxSize = helpers.findNextWhere(minBoxSizes, (minSize) {
      return identical((minSize as Map)['box'], box);
    }) as Map?;

    final scaleMargin = <String, dynamic>{
      'left': 0,
      'right': 0,
      'top': totalTopBoxesHeight,
      'bottom': totalBottomBoxesHeight,
    };

    if (minBoxSize != null) {
      box.update((minBoxSize['minSize'] as Map)['width'] as num, maxChartAreaHeight, scaleMargin);
    }
  }

  // Let the left layout know the final margin
  [...leftBoxes, ...rightBoxes].forEach(finalFitVerticalBox);

  // Recalculate because the size of each layout might have changed slightly due to the margins (label rotation for instance)
  totalLeftBoxesWidth = leftPadding;
  totalRightBoxesWidth = rightPadding;
  totalTopBoxesHeight = topPadding;
  totalBottomBoxesHeight = bottomPadding;

  for (final box in leftBoxes) {
    totalLeftBoxesWidth += box.width;
  }

  for (final box in rightBoxes) {
    totalRightBoxesWidth += box.width;
  }

  for (final box in topBoxes) {
    totalTopBoxesHeight += box.height;
  }
  for (final box in bottomBoxes) {
    totalBottomBoxesHeight += box.height;
  }

  // We may be adding some padding to account for rotated x axis labels
  final leftPaddingAddition = math.max(maxHorizontalLeftPadding - totalLeftBoxesWidth, 0);
  totalLeftBoxesWidth += leftPaddingAddition;
  totalRightBoxesWidth += math.max(maxHorizontalRightPadding - totalRightBoxesWidth, 0);

  final topPaddingAddition = math.max(maxVerticalTopPadding - totalTopBoxesHeight, 0);
  totalTopBoxesHeight += topPaddingAddition;
  totalBottomBoxesHeight += math.max(maxVerticalBottomPadding - totalBottomBoxesHeight, 0);

  // Figure out if our chart area changed. This would occur if the dataset layout label rotation
  // changed due to the application of the margins in step 6. Since we can only get bigger, this is safe to do
  // without calling `fit` again
  final newMaxChartAreaHeight = height - totalTopBoxesHeight - totalBottomBoxesHeight;
  final newMaxChartAreaWidth = width - totalLeftBoxesWidth - totalRightBoxesWidth;

  if (newMaxChartAreaWidth != maxChartAreaWidth || newMaxChartAreaHeight != maxChartAreaHeight) {
    for (final box in leftBoxes) {
      box.height = newMaxChartAreaHeight.toDouble();
    }

    for (final box in rightBoxes) {
      box.height = newMaxChartAreaHeight.toDouble();
    }

    for (final box in topBoxes) {
      if (box.fullWidth != true) {
        box.width = newMaxChartAreaWidth.toDouble();
      }
    }

    for (final box in bottomBoxes) {
      if (box.fullWidth != true) {
        box.width = newMaxChartAreaWidth.toDouble();
      }
    }

    maxChartAreaHeight = newMaxChartAreaHeight;
    maxChartAreaWidth = newMaxChartAreaWidth;
  }

  // Step 7 - Position the boxes
  num left = leftPadding + leftPaddingAddition;
  num top = topPadding + topPaddingAddition;

  void placeBox(LayoutItem box) {
    if (box.isHorizontal()) {
      box.left = (box.fullWidth == true ? leftPadding : totalLeftBoxesWidth).toDouble();
      box.right = (box.fullWidth == true
              ? width - rightPadding
              : totalLeftBoxesWidth + maxChartAreaWidth)
          .toDouble();
      box.top = top.toDouble();
      box.bottom = (top + box.height).toDouble();

      // Move to next point
      top = box.bottom;
    } else {
      box.left = left.toDouble();
      box.right = (left + box.width).toDouble();
      box.top = totalTopBoxesHeight.toDouble();
      box.bottom = (totalTopBoxesHeight + maxChartAreaHeight).toDouble();

      // Move to next point
      left = box.right;
    }
  }

  [...leftBoxes, ...topBoxes].forEach(placeBox);

  // Account for chart width and height
  left += maxChartAreaWidth;
  top += maxChartAreaHeight;

  rightBoxes.forEach(placeBox);
  bottomBoxes.forEach(placeBox);

  // Step 8
  chart.chartArea = <String, dynamic>{
    'left': totalLeftBoxesWidth,
    'top': totalTopBoxesHeight,
    'right': totalLeftBoxesWidth + maxChartAreaWidth,
    'bottom': totalTopBoxesHeight + maxChartAreaHeight,
  };

  // Step 9
  for (final box in chartAreaBoxes) {
    final chartArea = chart.chartArea!;
    box.left = (chartArea['left'] as num).toDouble();
    box.top = (chartArea['top'] as num).toDouble();
    box.right = (chartArea['right'] as num).toDouble();
    box.bottom = (chartArea['bottom'] as num).toDouble();

    box.update(maxChartAreaWidth, maxChartAreaHeight);
  }
}
