// Generates test/ticks/ticks_oracle_data.dart: a JS program that loads the
// ORIGINAL Chart.js 2.6.0 sources (src/core/core.helpers.js +
// src/core/core.ticks.js), runs the test cases and returns the results as a
// JSON string.
//
//   node test/ticks/oracle/generate_oracle.js
//
// test/core_ticks_test.dart evaluates this program IN THE TEST BROWSER (so
// that the oracle uses the same JS engine, e.g. the same `Math.pow`, as the
// dart2js build of the port) and compares the Dart results with it.
'use strict';
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..', '..', '..');
const src = path.join(root, 'referencias', 'chart.js', 'src', 'core');
const helpersSrc = fs.readFileSync(path.join(src, 'core.helpers.js'), 'utf8');
const ticksSrc = fs.readFileSync(path.join(src, 'core.ticks.js'), 'utf8');

function enc(v) {
  if (v === undefined) return { $undef: true };
  if (typeof v === 'number') {
    if (!isFinite(v)) return { $num: String(v) };
    if (Object.is(v, -0)) return { $num: '-0' };
    return v;
  }
  if (Array.isArray(v)) return v.map(enc);
  if (v && typeof v === 'object') {
    const o = {};
    for (const k of Object.keys(v)) o[k] = enc(v[k]);
    return o;
  }
  return v;
}

function run(Ticks) {
  const linearCases = [];
  const logCases = [];
  const valuesCases = [];

  function runLinear(opts, range) {
    const ticks = Ticks.generators.linear(opts, range);
    const labels = ticks.map(Ticks.formatters.linear);
    const reversed = ticks.slice().reverse();
    const labelsReversed = reversed.map(Ticks.formatters.linear);
    linearCases.push({ opts, range, ticks, labels, labelsReversed });
  }

  const ranges = [
    [0, 1], [0, 10], [0, 100], [-1, 1], [-10, 10], [1, 2], [0.1, 0.9], [-0.5, 0.25],
    [0, 0.001], [0.0001, 0.0009], [3, 7], [-73, 154], [10, 90], [0, 7.5], [1e6, 5e6],
    [-1e-5, 1e-5], [0, 1234567], [2.5, 47.5], [-100, -20], [0, 33], [1.1, 1.9],
    [20, 80], [0, 150], [-3.3, 8.8], [99, 101], [0, 0.3], [1, 1e9], [0, 12], [5, 5.05],
  ];
  const maxTicksList = [2, 5, 7, 11];
  for (const [min, max] of ranges) {
    for (const maxTicks of maxTicksList) {
      runLinear({ maxTicks }, { min, max });
    }
  }
  // stepSize / min / max options
  runLinear({ maxTicks: 11, stepSize: 0.5 }, { min: 0, max: 3 });
  runLinear({ maxTicks: 11, stepSize: 3 }, { min: 0, max: 10 });
  runLinear({ maxTicks: 11, stepSize: 0.1 }, { min: 0, max: 1 });
  runLinear({ maxTicks: 11, stepSize: 10, min: 0, max: 100 }, { min: 0, max: 100 });
  runLinear({ maxTicks: 11, stepSize: 7, min: 1, max: 50 }, { min: 1, max: 50 });
  runLinear({ maxTicks: 11, stepSize: 2, min: 1, max: 10 }, { min: 1, max: 10 });
  runLinear({ maxTicks: 11, min: -7, max: 23 }, { min: -7, max: 23 });
  runLinear({ maxTicks: 6, min: 0.15, max: 0.85 }, { min: 0.15, max: 0.85 });
  runLinear({ maxTicks: 11, stepSize: -1 }, { min: 0, max: 5 });
  runLinear({ maxTicks: 11, stepSize: 0.25, min: 0.5, max: 2.5 }, { min: 0.5, max: 2.5 });

  function runLog(opts, range) {
    const ticks = Ticks.generators.logarithmic(opts, range);
    const labels = ticks.map(Ticks.formatters.logarithmic);
    const reversed = ticks.slice().reverse();
    const labelsReversed = reversed.map(Ticks.formatters.logarithmic);
    logCases.push({ opts, range, ticks, labels, labelsReversed });
  }

  const logRanges = [
    [1, 10], [1, 1000], [0.1, 10], [2, 87], [0.003, 4.5], [5, 5000000], [1, 1e10],
    [0.25, 0.75], [15, 95], [100, 100000], [7, 8], [0.00012, 0.0345], [3, 3000],
  ];
  for (const [min, max] of logRanges) {
    runLog({}, { min, max, minNotZero: min });
  }
  runLog({}, { min: 0, max: 100, minNotZero: 2 });
  runLog({}, { min: 0, max: 1000, minNotZero: 0.5 });
  runLog({ min: 0 }, { min: 0, max: 50, minNotZero: 3 });
  runLog({ min: 5, max: 700 }, { min: 5, max: 700, minNotZero: 5 });
  runLog({ min: 1, max: 20 }, { min: 1, max: 20, minNotZero: 1 });

  for (const v of [0, 1, -1, 1.5, 0.1, 1e21, 1e-7, 123456789, 'abc', '', true, false, null, undefined, NaN, Infinity, ['a', 'b']]) {
    valuesCases.push({ input: v, output: Ticks.formatters.values(v) });
  }

  const linearFormatCases = [];
  const linearFormatInputs = [
    [0.1, 0, [0, 0.1, 0.2]],
    [2.5, 1, [0, 2.5, 5, 7.5, 10]],
    [12.5, 1, [10, 12.5, 15]],
    [7, 0, [7]],
    [1e-20, 0, [0, 1e-20, 2e-20]],
    [1e-25, 0, [0, 1e-25, 2e-25]],
    [-0.30000000000000004, 0, [-0.30000000000000004, -0.2, -0.1]],
    [1234.5678, 2, [1000, 1100, 1200, 1300]],
    [NaN, 0, [NaN, 1, 2]],
    [3, 0, [3, 3]],
  ];
  for (const [v, i, t] of linearFormatInputs) {
    linearFormatCases.push({ value: v, index: i, ticks: t, output: Ticks.formatters.linear(v, i, t) });
  }
  const logFormatCases = [];
  const logFormatInputs = [
    [1, 0, [1, 2, 3]], [20, 1, [10, 20, 30, 40]], [30, 1, [10, 20, 30, 40]], [0.05, 1, [0.01, 0.05, 0.1, 1]],
    [0.07, 1, [0.01, 0.07, 0.1, 1]], [0, 0, [0, 1]], [123, 2, [1, 2, 123]], [5e-7, 1, [1, 5e-7, 3]],
    [2e21, 1, [1, 2e21, 3]], [0.3, 2, [0.1, 0.2, 0.3, 0.4]], [3e-7, 1, [0, 3e-7, 4e-7]],
  ];
  for (const [v, i, t] of logFormatInputs) {
    logFormatCases.push({ value: v, index: i, ticks: t, output: Ticks.formatters.logarithmic(v, i, t) });
  }

  return { linearCases, logCases, valuesCases, linearFormatCases, logFormatCases };
}

const program = '(function() {\n' +
  '  function load(code, Chart) {\n' +
  '    var module = {exports: {}};\n' +
  '    // core.helpers.js requires chartjs-color (not used by the functions under test).\n' +
  "    (new Function('module', 'exports', 'require', code))(module, module.exports, function() { return function() {}; });\n" +
  '    module.exports(Chart);\n' +
  '  }\n' +
  '  var Chart = {defaults: {global: {}}};\n' +
  '  load(' + JSON.stringify(helpersSrc) + ', Chart);\n' +
  '  load(' + JSON.stringify(ticksSrc) + ', Chart);\n' +
  '  ' + enc.toString() + '\n' +
  '  ' + run.toString() + '\n' +
  '  return JSON.stringify(enc(run(Chart.Ticks)));\n' +
  '})()';

// Sanity check under node.
const result = JSON.parse((0, eval)(program));
if (program.includes("'''")) throw new Error("program contains '''");

const out = '// GENERATED by test/ticks/oracle/generate_oracle.js from the original\n' +
  '// Chart.js 2.6.0 sources (referencias/chart.js/src). Do not edit by hand.\n\n' +
  '/// JS program returning the oracle results as a JSON string.\n' +
  "const String ticksOracleJs = r'''\n" + program + "\n''';\n";
fs.writeFileSync(path.join(root, 'test', 'ticks', 'ticks_oracle_data.dart'), out);
console.log('linear', result.linearCases.length, 'log', result.logCases.length, 'values', result.valuesCases.length);
