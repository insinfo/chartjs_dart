// PORT NOTE: Dart-only helper (no moment.js counterpart). On the web the
// native `Date.parse` is used, exactly like moment's
// `createFromInputFallback` (`new Date(string)`).
import 'dart:js_interop';

@JS('Date.parse')
external double _jsDateParse(String s);

/// JS `Date.parse(s)` (time value in ms, `NaN` when not parseable).
double jsDateParse(String s) => _jsDateParse(s);
