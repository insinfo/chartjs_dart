// Oracle generator for test/moment/moment_test.dart.
//
// Runs the REAL moment 2.18.1 embedded in referencias/chart.js/dist/Chart.bundle.js
// and prints a Dart file with the expected values. Only timezone independent
// cases are generated (local calendar arithmetic or UTC moments); check it by
// generating with different timezones (first argument) and diffing the outputs.
//
// Usage (from the package root):
//   node test/moment/oracle/generate_oracle_data.js > test/moment/moment_oracle_data.dart
//   node test/moment/oracle/generate_oracle_data.js America/New_York > /tmp/ny.dart
if (process.argv[2]) process.env.TZ = process.argv[2];
const path = require('path');
const fs = require('fs');
const bundle = fs.readFileSync(path.join(__dirname, '..', '..', '..', 'referencias', 'chart.js', 'dist', 'Chart.bundle.js'), 'utf8');
const start = bundle.indexOf('//! moment.js');
const end = bundle.indexOf('},{}],7:[function(require,module,exports){', start);
const mod = { exports: {} };
new Function('module', 'exports', bundle.slice(start, end))(mod, mod.exports);
const moment = mod.exports;
if (moment.version !== '2.18.1') throw new Error('unexpected moment ' + moment.version);
moment.suppressDeprecationWarnings = true;
const OUT = 'YYYY-MM-DD HH:mm:ss.SSS';

function dart(v) {
  if (v === null || v === undefined) return 'null';
  if (typeof v === 'string') return "'" + v.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\$/g, '\\$').replace(/\n/g, '\\n') + "'";
  if (typeof v === 'number') return isNaN(v) ? 'double.nan' : (v === Infinity ? 'double.infinity' : String(v));
  if (typeof v === 'boolean') return String(v);
  if (Array.isArray(v)) return '<Object?>[' + v.map(dart).join(', ') + ']';
  throw new Error('bad ' + v);
}
const out = [];
function list(name, rows) {
  out.push('const List<List<Object?>> ' + name + ' = <List<Object?>>[');
  for (const r of rows) out.push('  ' + dart(r) + ',');
  out.push('];\n');
}

const dates = [
  [2015, 0, 1, 12, 0, 0, 0],
  [2016, 1, 29, 0, 5, 9, 7],
  [2017, 11, 31, 23, 59, 59, 999],
  [2005, 6, 4, 9, 30, 0, 123],
  [2021, 0, 3, 13, 1, 2, 30],
  [1999, 11, 27, 7, 8, 9, 10],
  [2010, 0, 1, 12, 0, 0, 0],
  [2008, 11, 29, 18, 45, 0, 500],
  [2026, 5, 15, 11, 59, 0, 0],
  [2015, 2, 22, 22, 0, 1, 2],
];
const tokens = ['M', 'Mo', 'MM', 'MMM', 'MMMM', 'Q', 'Qo', 'D', 'Do', 'DD', 'DDD', 'DDDo', 'DDDD', 'd', 'do', 'dd', 'ddd', 'dddd', 'e', 'E', 'w', 'wo', 'ww', 'W', 'Wo', 'WW', 'YY', 'YYYY', 'YYYYY', 'YYYYYY', 'Y', 'gg', 'gggg', 'ggggg', 'GG', 'GGGG', 'GGGGG', 'A', 'a', 'H', 'HH', 'h', 'hh', 'k', 'kk', 'm', 'mm', 's', 'ss', 'S', 'SS', 'SSS', 'SSSS', 'SSSSSS', 'SSSSSSSSS', 'hmm', 'hmmss', 'Hmm', 'Hmmss',
  'LT', 'LTS', 'L', 'LL', 'LLL', 'LLLL', 'l', 'll', 'lll', 'llll', '[Q]Q - YYYY', 'MMM D, hA', 'h:mm:ss.SSS a', 'h:mm:ss a', 'MMM YYYY', '[today is] dddd', '\\Y\\Y YYYY', '[[x]] YYYY', 'YYYY-MM-DDTHH:mm:ss', 'dddd, MMMM Do YYYY, h:mm:ss a', 'z zz', 'MMMM [L] LT', 'w|o'];
const formatCases = [];
for (const d of dates) for (const t of tokens) formatCases.push([d, false, t, moment(d).format(t)]);
// UTC-only tokens
for (const d of dates) for (const t of ['Z', 'ZZ', 'X', 'x', 'YYYY-MM-DDTHH:mm:ssZ', 'z', 'zz', '']) formatCases.push([d, true, t, moment.utc(d).format(t || undefined)]);
list('formatCases', formatCases);

// parse cases: [input, format, strict, utc, valid, out, invalidAt]
const parseInputs = [
  ['2015-01-01T12:00:00'], ['2015-01-02T21:00:00'], ['2015-01-07T03:00'], ['2015-01-10T12:00'], ['2016-05-27'], ['2005-07-04'], ['2017-01-20'],
  ['2015-01-11'], ['2014-12-29T04:00:00'], ['2015-01-05T06:00:00'], ['2015-01-01T24:00'], ['2015-01-01 13:14:15.678'], ['2015-01-01T13:14:15,678'],
  ['20150101'], ['20150101T101112'], ['2015-W01'], ['2015-W01-3'], ['2015W013'], ['2015-032'], ['2015032'], ['2015-02'], ['+002015-01-01'],
  ['2015-13-01'], ['2015-02-30'], ['2015-01-01T25:00'], ['2015-W01T10:00'], ['2015-01-01T12:00:00.123456'], ['  2015-01-01'], ['2015-01-01T12'],
  ['2015-01-01T12:00:00Z', null, null, true], ['2015-01-01T12:00:00+01:00', null, null, true], ['2015-01-01T12:00:00-0330', null, null, true], ['2015-01-01 12:00 +05', null, null, true],
  ['Mon, 05 Jan 2015 10:00:00 GMT', null, null, true], ['05 Jan 15 10:00 EST', null, null, true], ['Tue, 05 Jan 2015 10:00:00 GMT', null, null, true], ['5 Jan 2015 10:00:00 Z', null, null, true],
  ['/Date(1420113600000)/', null, null, true],
  ['01/01/2015 12:00', 'DD/MM/YYYY HH:mm'], ['01/02/2015 12:00', 'DD/MM/YYYY HH:mm'], ['12-25-1995', 'MM-DD-YYYY'], ['1995-12-25', 'YYYY-MM-DD'], ['25 Dec 1995', 'DD MMM YYYY'],
  ['December 25th, 1995 3:04 pm', 'MMMM Do, YYYY h:mm a'], ['Dec 25 95', 'MMM DD YY'], ['25 12 68', 'DD MM YY'], ['25 12 69', 'DD MM YY'], ['2015 3', 'YYYY Q'],
  ['2015 W5 3', 'GGGG [W]W E'], ['2015 5 2', 'gggg w e'], ['2015 5 Tue', 'gggg w ddd'], ['2015 060', 'YYYY DDDD'], ['2015 366', 'YYYY DDDD'],
  ['1420113600', 'X', null, true], ['1420113600123', 'x', null, true], ['1420113600.5', 'X', null, true], ['12:30:45.1', 'HH:mm:ss.S'], ['12:30:45.12', 'HH:mm:ss.SS'], ['12:30:45.123', 'HH:mm:ss.SSS'], ['12:30:45.1234', 'HH:mm:ss.SSSS'],
  ['24:00', 'k:mm'], ['12 am', 'h a'], ['12 pm', 'h a'], ['7 PM', 'h A'], ['13 pm', 'h a'], ['930', 'hmm'], ['93015', 'Hmmss'], ['1230', 'Hmm'],
  ['2015-01-01 junk', 'YYYY-MM-DD'], ['junk 2015-01-01', 'YYYY-MM-DD'], ['2015/01/01', 'YYYY-MM-DD'], ['foo', 'YYYY-MM-DD'], ['2015-01-01', 'YYYY-MM-DD HH:mm'],
  ['2015-01-01', 'YYYY-MM-DD', true], ['2015-1-1', 'YYYY-MM-DD', true], ['2015-01-01 x', 'YYYY-MM-DD', true], ['2015-01-01', 'YYYY-MM-DD HH:mm', true], ['13 pm', 'hh a', true], ['05 Jan 2015', 'DD MMM YYYY', true], ['05 January 2015', 'DD MMM YYYY', true],
  ['Funday 05 Jan 2015', 'dddd DD MMM YYYY'], ['Smarch 05 2015', 'MMMM DD YYYY'], ['Sat Jan 03 2015', 'ddd MMM DD YYYY'],
  ['2015-01-01 12:00 +0100', 'YYYY-MM-DD HH:mm ZZ', null, true], ['2015-01-01 12:00 -05:30', 'YYYY-MM-DD HH:mm Z', null, true],
  ['2015-01-01T12:00:00', false], ['2015-01-01T12:00:00', ''],
  ['2015-01-01', ['MM-DD-YYYY', 'YYYY-MM-DD']], ['12-25-1995', ['YYYY-MM-DD', 'MM-DD-YYYY']], ['12-25-1995 10:00', ['MM-DD-YYYY', 'MM-DD-YYYY HH:mm']], ['abc', ['YYYY', 'MM']],
  ['2015-01-01T12:00:00', '__ISO__'], ['01/01/2015', '__ISO__'], ['Mon, 05 Jan 2015 10:00:00 GMT', '__RFC__', null, true],
  ['1st 2nd 2015', 'Do M YYYY'], ['22 1 2015', 'Do M YYYY'], ['Y2015', '[Y]YYYY'], ['2015', 'Y'], ['-0001', 'YYYYY'],
  ['2015-01-01', 'YYYY-MM-DD', 'en'], ['2015-01-01', 'YYYY-MM-DD', 'en', true],
];
const parseCases = [];
for (const row of parseInputs) {
  const [input, fmt, strict, utc] = row;
  let f = fmt;
  if (fmt === '__ISO__') f = moment.ISO_8601; else if (fmt === '__RFC__') f = moment.RFC_2822;
  let m;
  if (row.length === 4 && typeof strict === 'string') {
    m = moment(input, f, strict, row[3]);
  } else if (utc) {
    m = strict === null || strict === undefined ? moment.utc(input, f) : moment.utc(input, f, strict);
  } else {
    m = strict === null || strict === undefined ? moment(input, f) : moment(input, f, strict);
  }
  const outFmt = (typeof fmt === 'string' && /^[HhkmsSaA :.]+$/.test(fmt)) ? 'HH:mm:ss.SSS' : OUT;
  parseCases.push([input, fmt === undefined ? null : fmt, strict === undefined ? null : strict, (typeof strict === 'string') ? (row[3] === undefined ? null : row[3]) : !!utc, m.isValid(), m.format(outFmt), m.invalidAt()]);
}
list('parseCases', parseCases);

// startOf / endOf
const units = ['year', 'years', 'y', 'quarter', 'Q', 'month', 'M', 'months', 'week', 'w', 'isoWeek', 'W', 'day', 'd', 'date', 'D', 'hour', 'h', 'minute', 'm', 'second', 's', 'millisecond', 'ms', 'foo'];
const startEnd = [];
for (const d of dates) for (const u of units) for (const op of ['startOf', 'endOf']) startEnd.push([d, op, u, moment(d)[op](u).format(OUT)]);
list('startEndCases', startEnd);

// add / subtract
const addSpecs = [[1, 'M'], [1, 'months'], [-1, 'M'], [13, 'M'], [1, 'y'], [-1, 'years'], [1, 'Q'], [2, 'quarters'], [1, 'w'], [-3, 'weeks'], [1, 'd'], [40, 'days'], [-1, 'd'], [1.5, 'd'], [2.5, 'd'], [-1.5, 'd'], [1, 'h'], [25, 'hours'], [90, 'm'], [3600, 's'], [1500, 'ms'], [1.5, 'ms'],
  [1, 'isoWeek'], [1, 'date'], [1, 'D'], [1, 'foo'], [0.5, 'M'], [1.5, 'M'], [1, null], ['2', 'd'], [NaN, 'd']];
const addCases = [];
for (const d of dates) for (const [n, u] of addSpecs) for (const op of ['add', 'subtract']) addCases.push([d, op, n, u, moment(d)[op](n, u === null ? undefined : u).format(OUT)]);
// month-end overflow
for (const d of [[2015, 0, 31], [2016, 0, 31], [2015, 2, 31], [2016, 1, 29], [2015, 4, 31, 10, 0, 0, 0]]) for (const [n, u] of [[1, 'M'], [1, 'y'], [-1, 'M'], [4, 'y'], [1, 'Q']]) for (const op of ['add', 'subtract']) addCases.push([d, op, n, u, moment(d)[op](n, u).format(OUT)]);
list('addCases', addCases);

// diff: [a, b, utc, unit, precise, expected]
const diffPairs = [
  [[2015, 0, 1], [2015, 1, 1]], [[2015, 0, 31], [2015, 1, 28]], [[2015, 1, 28], [2015, 0, 31]], [[2015, 0, 1, 12], [2016, 6, 1, 6]], [[2016, 1, 29], [2017, 1, 28]], [[2015, 0, 15], [2015, 0, 1]],
  [[2005, 6, 4], [2017, 0, 20]], [[2015, 0, 1, 10, 30], [2015, 0, 1, 12, 45, 30, 500]], [[2015, 0, 1], [2015, 0, 1]], [[2014, 11, 31, 23, 59, 59, 999], [2015, 0, 1]],
];
const diffUnits = [undefined, 'ms', 'second', 's', 'minute', 'm', 'hour', 'h', 'day', 'd', 'week', 'w', 'month', 'M', 'quarter', 'Q', 'year', 'y', 'date', 'foo'];
const diffCases = [];
for (const [a, b] of diffPairs) for (const u of diffUnits) for (const precise of [false, true]) {
  // calendar units in local time are TZ independent; absolute units use UTC moments.
  const abs = ['ms', 'second', 's', 'minute', 'm', 'hour', 'h', undefined, 'date', 'foo'].includes(u) || (precise && ['month', 'M', 'quarter', 'Q', 'year', 'y'].includes(u));
  const ma = abs ? moment.utc(a) : moment(a); const mb = abs ? moment.utc(b) : moment(b);
  diffCases.push([a, b, abs, u === undefined ? null : u, precise, ma.diff(mb, u, precise)]);
  diffCases.push([b, a, abs, u === undefined ? null : u, precise, mb.diff(ma, u, precise)]);
}
list('diffCases', diffCases);

// getters / setters: [date, method, arg, expected]  (setters -> formatted)
const methods = ['year', 'month', 'date', 'day', 'weekday', 'isoWeekday', 'dayOfYear', 'hour', 'minute', 'second', 'millisecond', 'week', 'isoWeek', 'quarter', 'weekYear', 'isoWeekYear'];
const getSet = [];
for (const d of dates) {
  for (const meth of methods) getSet.push([d, meth, null, moment(d)[meth]()]);
  for (const [meth, args] of [['isoWeekday', [1, 3, 7, 0, 8, 'Monday', 'Sunday']], ['day', [0, 3, 6, 7, -1, 'Sunday', 'Wed', '5']], ['weekday', [0, 6, 7]], ['month', [0, 1, 11, 12, 'March', 'feb', '5']], ['date', [1, 31, 0]], ['year', [2016, 1999]], ['quarter', [1, 4]], ['week', [1, 52]], ['isoWeek', [1, 53]], ['dayOfYear', [1, 366]], ['hour', [0, 23, 24]], ['weekYear', [2016]], ['isoWeekYear', [2016]]])
    for (const a of args) getSet.push([d, meth, a, moment(d)[meth](a).format(OUT)]);
}
list('getSetCases', getSet);

// misc per date: [date, daysInMonth, isLeapYear, weeksInYear, isoWeeksInYear, toArray]
const misc = [];
for (const d of dates) { const m = moment(d); misc.push([d, m.daysInMonth(), m.isLeapYear(), m.weeksInYear(), m.isoWeeksInYear(), m.toArray()]); }
list('miscCases', misc);

// comparisons: [a, b, method, unit, expected]
const cmp = [];
for (const [a, b] of diffPairs) for (const meth of ['isBefore', 'isAfter', 'isSame', 'isSameOrBefore', 'isSameOrAfter']) for (const u of [undefined, 'year', 'month', 'day', 'hour']) {
  cmp.push([a, b, meth, u === undefined ? null : u, moment(a)[meth](moment(b), u)]);
}
list('compareCases', cmp);

// utc mode: [date(utc array), expression, expected]
const utcCases = [];
for (const d of dates) {
  const m = moment.utc(d);
  utcCases.push([d, 'valueOf', m.valueOf()]);
  utcCases.push([d, 'unix', m.unix()]);
  utcCases.push([d, 'toISOString', m.toISOString()]);
  utcCases.push([d, 'toString', m.toString()]);
  utcCases.push([d, 'format', m.format()]);
  utcCases.push([d, 'utcOffset(120)', moment.utc(d).utcOffset(120).format()]);
  utcCases.push([d, 'utcOffset(-3)', moment.utc(d).utcOffset(-3).format()]);
  utcCases.push([d, "utcOffset('+05:30')", moment.utc(d).utcOffset('+05:30').format()]);
  utcCases.push([d, "utcOffset(60).startOf('day')", moment.utc(d).utcOffset(60).startOf('day').format()]);
  utcCases.push([d, "startOf('isoWeek')", moment.utc(d).startOf('isoWeek').format()]);
  utcCases.push([d, "add(1,'M')", moment.utc(d).add(1, 'M').format()]);
  utcCases.push([d, 'toObject.months', m.toObject().months]);
}
utcCases.push([[275760, 8, 13], 'valueOf', moment.utc([275760, 8, 13]).valueOf()]);
utcCases.push([[-1, 0, 1], 'toISOString', moment.utc([-1, 0, 1]).toISOString()]);
utcCases.push([[10000, 0, 1], 'toISOString', moment.utc([10000, 0, 1]).toISOString()]);
utcCases.push([[50, 0, 1], 'format', moment.utc([50, 0, 1]).format()]);
list('utcCases', utcCases);

console.log('// GENERATED by the moment 2.18.1 oracle (embedded in');
console.log('// referencias/chart.js/dist/Chart.bundle.js) - do not edit by hand.');
console.log('// Only timezone independent cases (local calendar arithmetic or UTC moments).');
console.log('// ignore_for_file: prefer_single_quotes, lines_longer_than_80_chars\n');
console.log(out.join('\n'));
