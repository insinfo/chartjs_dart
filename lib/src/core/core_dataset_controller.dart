// Port of Chart.js 2.6.0 `src/core/core.datasetController.js`.

import 'dart:collection';

import '../js_compat.dart';
import 'core_controller.dart';
import 'core_element.dart';
import 'core_helpers.dart' as helpers;
import 'core_scale.dart';

/// Creates an element from its configuration (JS `new type({...})` where
/// `type` is `datasetElementType` / `dataElementType`).
typedef ElementFactory = Element Function(Map<String, dynamic> configuration);

/// Creates a dataset controller (JS `new ControllerClass(chart, datasetIndex)`).
typedef DatasetControllerFactory = DatasetController Function(Chart chart, int datasetIndex);

/// Object notified of the array modifications of a [ChartDataList]
/// (JS: the `onData*` methods looked up on the listener object).
abstract interface class ArrayEventListener {
  void onDataPush(List items);
  void onDataPop();
  void onDataShift();
  void onDataSplice(int start, int count, List items);
  void onDataUnshift(List items);
}

/// PORT NOTE: JS `listenArrayEvents(array, listener)` hooks the array
/// methods that add or remove values ('push', 'pop', 'shift', 'splice',
/// 'unshift') by redefining them on the array instance, so that charts
/// animate real-time data additions/removals. Dart lists cannot be
/// monkey-patched: use a [ChartDataList] as `dataset['data']` to get the
/// same behaviour. With a plain `List` the meta data is still re-synchronized
/// on every `chart.update()` (`resyncElements`), like when the JS array
/// instance is replaced.
///
/// Notifying operations (listeners are called AFTER the list has been
/// altered, with the same arguments as the JS methods):
/// `push`/`add`/`addAll` (onDataPush), `pop`/`removeLast` (onDataPop),
/// `shift`/`removeAt(0)` (onDataShift), `splice`/`insert`/`insertAll`/
/// `removeAt`/`removeRange` (onDataSplice), `unshift` (onDataUnshift).
class ChartDataList<E> extends ListBase<E> {
  ChartDataList([Iterable<E>? items]) : _inner = items == null ? <E>[] : List<E>.of(items);

  final List<E> _inner;

  /// JS `array._chartjs.listeners`.
  final List<ArrayEventListener> $listeners = <ArrayEventListener>[];

  void _notify(void Function(ArrayEventListener l) fn) {
    for (final l in List<ArrayEventListener>.of($listeners)) {
      fn(l);
    }
  }

  @override
  int get length => _inner.length;

  @override
  set length(int value) => _inner.length = value;

  @override
  E operator [](int index) => _inner[index];

  @override
  void operator []=(int index, E value) => _inner[index] = value;

  /// JS `array.push(...items)`. Returns the new length.
  int push(E item, [List<E> more = const []]) {
    final items = <E>[item, ...more];
    _inner.addAll(items);
    _notify((l) => l.onDataPush(items));
    return _inner.length;
  }

  /// JS `array.pop()`.
  E? pop() {
    if (_inner.isEmpty) {
      _notify((l) => l.onDataPop());
      return null;
    }
    final res = _inner.removeLast();
    _notify((l) => l.onDataPop());
    return res;
  }

  /// JS `array.shift()`.
  E? shift() {
    if (_inner.isEmpty) {
      _notify((l) => l.onDataShift());
      return null;
    }
    final res = _inner.removeAt(0);
    _notify((l) => l.onDataShift());
    return res;
  }

  /// JS `array.unshift(...items)`. Returns the new length.
  int unshift(List<E> items) {
    _inner.insertAll(0, items);
    _notify((l) => l.onDataUnshift(items));
    return _inner.length;
  }

  /// JS `array.splice(start, deleteCount, ...items)`. Returns the removed items.
  List<E> splice(int start, [int? deleteCount, List<E> items = const []]) {
    final len = _inner.length;
    var s = start < 0 ? (len + start < 0 ? 0 : len + start) : (start > len ? len : start);
    var count = deleteCount ?? (len - s);
    if (count < 0) count = 0;
    if (s + count > len) count = len - s;
    final removed = _inner.sublist(s, s + count);
    _inner.replaceRange(s, s + count, items);
    _notify((l) => l.onDataSplice(start, deleteCount ?? count, items));
    return removed;
  }

  @override
  void add(E element) {
    push(element);
  }

  @override
  void addAll(Iterable<E> iterable) {
    final items = List<E>.of(iterable);
    if (items.isEmpty) return;
    push(items.first, items.sublist(1));
  }

  @override
  E removeLast() {
    if (_inner.isEmpty) throw RangeError('removeLast on empty list');
    return pop() as E;
  }

  @override
  E removeAt(int index) {
    RangeError.checkValidIndex(index, this);
    if (index == 0) {
      return shift() as E;
    }
    return splice(index, 1).first;
  }

  @override
  void insert(int index, E element) {
    splice(index, 0, <E>[element]);
  }

  @override
  void insertAll(int index, Iterable<E> iterable) {
    splice(index, 0, List<E>.of(iterable));
  }

  @override
  void removeRange(int start, int end) {
    splice(start, end - start);
  }
}

/// Base class for all dataset controllers (line, bar, etc)
///
/// JS `Chart.DatasetController`.
class DatasetController implements ArrayEventListener {
  DatasetController(Chart chart, int datasetIndex) {
    initialize(chart, datasetIndex);
  }

  /// Element type used to generate a meta dataset (e.g. Chart.element.Line).
  /// @type {Chart.core.element}
  ElementFactory? get datasetElementType => null;

  /// Element type used to generate a meta data (e.g. Chart.element.Point).
  /// @type {Chart.core.element}
  ElementFactory? get dataElementType => null;

  late Chart chart;
  late int index;

  /// JS `_data`: the data array currently listened.
  List? $data;

  void initialize(Chart chart, int datasetIndex) {
    final me = this;
    me.chart = chart;
    me.index = datasetIndex;
    me.linkScales();
    me.addElements();
  }

  void updateIndex(int datasetIndex) {
    index = datasetIndex;
  }

  void linkScales() {
    final me = this;
    final meta = me.getMeta();
    final dataset = me.getDataset();

    if (meta.xAxisID == null) {
      meta.xAxisID = jsOr(dataset['xAxisID'],
          (((me.chart.options['scales'] as Map)['xAxes'] as List)[0] as Map)['id']) as String?;
    }
    if (meta.yAxisID == null) {
      meta.yAxisID = jsOr(dataset['yAxisID'],
          (((me.chart.options['scales'] as Map)['yAxes'] as List)[0] as Map)['id']) as String?;
    }
  }

  Map getDataset() {
    return (chart.data['datasets'] as List)[index] as Map;
  }

  ChartMeta getMeta() {
    return chart.getDatasetMeta(index);
  }

  Scale? getScaleForId(Object? scaleID) {
    return chart.scales[scaleID];
  }

  void reset() {
    update(true);
  }

  /// @private
  void destroy() {
    final data = $data;
    if (data != null) {
      _unlistenArrayEvents(data, this);
    }
  }

  Element? createMetaDataset() {
    final me = this;
    final type = me.datasetElementType;
    return type == null
        ? null
        : type(<String, dynamic>{
            '_chart': me.chart,
            '_datasetIndex': me.index,
          });
  }

  Element? createMetaData(int index) {
    final me = this;
    final type = me.dataElementType;
    return type == null
        ? null
        : type(<String, dynamic>{
            '_chart': me.chart,
            '_datasetIndex': me.index,
            '_index': index,
          });
  }

  void addElements() {
    final me = this;
    final meta = me.getMeta();
    final data = (me.getDataset()['data'] as List?) ?? const [];
    final metaData = meta.data;
    int i, ilen;

    ilen = data.length;
    for (i = 0; i < ilen; ++i) {
      if (i < metaData.length) {
        // JS: metaData[i] = metaData[i] || me.createMetaData(i);
        continue;
      } else {
        metaData.add(me.createMetaData(i)!);
      }
    }

    meta.dataset = meta.dataset ?? me.createMetaDataset();
  }

  void addElementAndReset(int index) {
    final element = createMetaData(index);
    // PORT NOTE: JS `splice(index, 0, element)` clamps `index` to the array
    // length (e.g. `onDataPush` inserts at `data.length - 1` for every pushed
    // item, which can be past the end of the meta data).
    final metaData = getMeta().data;
    metaData.insert(index > metaData.length ? metaData.length : index, element!);
    updateElement(element, index, true);
  }

  void buildOrUpdateElements() {
    final me = this;
    final dataset = me.getDataset();
    final data = (dataset['data'] as List?) ?? (dataset['data'] = <dynamic>[]);

    // In order to correctly handle data addition/deletion animation (an thus simulate
    // real-time charts), we need to monitor these data modifications and synchronize
    // the internal meta data accordingly.
    if (!identical(me.$data, data)) {
      if (me.$data != null) {
        // This case happens when the user replaced the data array instance.
        _unlistenArrayEvents(me.$data!, me);
      }

      _listenArrayEvents(data, me);
      me.$data = data;
    }

    // Re-sync meta data in case the user replaced the data array or if we missed
    // any updates and so make sure that we handle number of datapoints changing.
    me.resyncElements();
  }

  /// JS `update: helpers.noop` (overridden by every controller).
  void update([bool reset = false]) {}

  /// PORT NOTE: not defined on the JS base prototype (each controller defines
  /// it and `addElementAndReset` calls it); declared here for typing.
  void updateElement(Element element, int index, [bool reset = false]) {}

  void transition(num easingValue) {
    final meta = getMeta();
    final elements = meta.data;
    final ilen = elements.length;
    var i = 0;

    for (; i < ilen; ++i) {
      elements[i].transition(easingValue);
    }

    if (meta.dataset != null) {
      meta.dataset!.transition(easingValue);
    }
  }

  void draw([num? easingValue]) {
    final meta = getMeta();
    final elements = meta.data;
    final ilen = elements.length;
    var i = 0;

    if (meta.dataset != null) {
      meta.dataset!.draw();
    }

    for (; i < ilen; ++i) {
      elements[i].draw();
    }
  }

  void removeHoverStyle(Element element, [Map? elementOpts]) {
    final dataset = (chart.data['datasets'] as List)[element.$datasetIndex!] as Map,
        index = element.$index!,
        custom = element.custom ?? const <String, dynamic>{},
        valueOrDefault = helpers.getValueAtIndexOrDefault,
        model = element.$model!;
    final opts = elementOpts ?? const <String, dynamic>{};

    model['backgroundColor'] = jsTruthy(custom['backgroundColor'])
        ? custom['backgroundColor']
        : valueOrDefault(dataset['backgroundColor'], index, opts['backgroundColor']);
    model['borderColor'] = jsTruthy(custom['borderColor'])
        ? custom['borderColor']
        : valueOrDefault(dataset['borderColor'], index, opts['borderColor']);
    model['borderWidth'] = jsTruthy(custom['borderWidth'])
        ? custom['borderWidth']
        : valueOrDefault(dataset['borderWidth'], index, opts['borderWidth']);
  }

  void setHoverStyle(Element element) {
    final dataset = (chart.data['datasets'] as List)[element.$datasetIndex!] as Map,
        index = element.$index!,
        custom = element.custom ?? const <String, dynamic>{},
        valueOrDefault = helpers.getValueAtIndexOrDefault,
        getHoverColor = helpers.getHoverColor,
        model = element.$model!;

    model['backgroundColor'] = jsTruthy(custom['hoverBackgroundColor'])
        ? custom['hoverBackgroundColor']
        : valueOrDefault(dataset['hoverBackgroundColor'], index, getHoverColor(model['backgroundColor']));
    model['borderColor'] = jsTruthy(custom['hoverBorderColor'])
        ? custom['hoverBorderColor']
        : valueOrDefault(dataset['hoverBorderColor'], index, getHoverColor(model['borderColor']));
    model['borderWidth'] = jsTruthy(custom['hoverBorderWidth'])
        ? custom['hoverBorderWidth']
        : valueOrDefault(dataset['hoverBorderWidth'], index, model['borderWidth']);
  }

  /// @private
  void resyncElements() {
    final me = this;
    final meta = me.getMeta();
    final data = me.getDataset()['data'] as List;
    final numMeta = meta.data.length;
    final numData = data.length;

    if (numData < numMeta) {
      meta.data.removeRange(numData, numMeta);
    } else if (numData > numMeta) {
      me.insertElements(numMeta, numData - numMeta);
    }
  }

  /// @private
  void insertElements(int start, int count) {
    for (var i = 0; i < count; ++i) {
      addElementAndReset(start + i);
    }
  }

  /// @private
  @override
  void onDataPush(List items) {
    insertElements((getDataset()['data'] as List).length - 1, items.length);
  }

  /// @private
  @override
  void onDataPop() {
    final data = getMeta().data;
    if (data.isNotEmpty) data.removeLast();
  }

  /// @private
  @override
  void onDataShift() {
    final data = getMeta().data;
    if (data.isNotEmpty) data.removeAt(0);
  }

  /// @private
  @override
  void onDataSplice(int start, int count, List items) {
    final data = getMeta().data;
    final int s = (start < 0 ? data.length + start : start).clamp(0, data.length).toInt();
    data.removeRange(s, (s + count).clamp(s, data.length).toInt());
    insertElements(start, items.length);
  }

  /// @private
  @override
  void onDataUnshift(List items) {
    insertElements(0, items.length);
  }
}

/// Hooks the array methods that add or remove values ('push', pop', 'shift', 'splice',
/// 'unshift') and notify the listener AFTER the array has been altered. Listeners are
/// called on the 'onData*' callbacks (e.g. onDataPush, etc.) with same arguments.
///
/// PORT NOTE: only [ChartDataList] instances can be listened.
void _listenArrayEvents(List array, ArrayEventListener listener) {
  if (array is ChartDataList) {
    if (!array.$listeners.contains(listener)) {
      array.$listeners.add(listener);
    }
  }
}

/// Removes the given array event listener and cleanup extra attached properties (such as
/// the _chartjs stub and overridden methods) if array doesn't have any more listeners.
void _unlistenArrayEvents(List array, ArrayEventListener listener) {
  if (array is ChartDataList) {
    array.$listeners.remove(listener);
  }
}
