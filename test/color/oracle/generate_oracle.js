// Generates test/color/color_oracle_data.dart by running the ORIGINAL JS
// sources in referencias/deps (chartjs-color 2.1 + deps) under node.
//
//   node test/color/oracle/generate_oracle.js
//
// The cases are a tiny DSL that test/color/color_oracle_test.dart replays on
// the Dart port and compares against the JS results.
'use strict';
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..', '..', '..');
const deps = path.join(root, 'referencias', 'deps');
const files = {
  2: 'chartjs-color-string.js',
  4: 'color-convert-conversions.js',
  5: 'color-convert-index.js',
  6: 'color-name.js',
  main: 'chartjs-color.js',
};
const cache = {};
function load(id) {
  if (cache[id]) return cache[id].exports;
  const module = { exports: {} };
  cache[id] = module;
  const src = fs.readFileSync(path.join(deps, files[id]), 'utf8');
  new Function('module', 'exports', 'require', src)(module, module.exports, load);
  return module.exports;
}
const Color = load('main');
const colorString = load(2);
const conversions = load(4);
const convert = load(5);

// ---- encoding ---------------------------------------------------------
function enc(v) {
  if (v === undefined) return { $undef: true };
  if (v instanceof Color) return { $color: snapshot(v) };
  if (typeof v === 'number') {
    if (!isFinite(v)) return { $num: String(v) };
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

function safe(fn) {
  try {
    return enc(fn());
  } catch (e) {
    return { $throws: true };
  }
}

function snapshot(c) {
  return {
    valid: c.valid,
    values: enc(c.values),
    rgbString: safe(() => c.rgbString()),
    rgbaString: safe(() => c.rgbaString()),
    hexString: safe(() => c.hexString()),
    hslString: safe(() => c.hslString()),
    hslaString: safe(() => c.hslaString()),
    hwbString: safe(() => c.hwbString()),
    percentString: safe(() => c.percentString()),
    keyword: safe(() => c.keyword()),
    rgbNumber: safe(() => c.rgbNumber()),
    luminosity: safe(() => c.luminosity()),
    dark: safe(() => c.dark()),
    rgb: safe(() => c.rgb()),
    hsl: safe(() => c.hsl()),
    hsv: safe(() => c.hsv()),
    hwb: safe(() => c.hwb()),
    cmyk: safe(() => c.cmyk()),
  };
}

function decodeArg(a) {
  if (a && typeof a === 'object' && !Array.isArray(a) && '$color' in a) {
    return Color(a.$color);
  }
  return a;
}

// ---- Color cases ------------------------------------------------------
const inputs = [
  '#f00', '#FF0000', '#abc', '#aBcDeF', '#ab', '#12345', 'rgb(255, 0, 0)',
  'rgba(255,0,0,0.5)', 'rgb(300, -20, 10)', 'rgba(10, 20, 30, 1.5)',
  'rgba(10,20,30,0)', 'rgb(+10, 20, 30)', 'rgb(10%, 20%, 30%)',
  'rgba(10.5%, 50%, 100%, 0.25)', 'rgb(110%, 0%, 0%)', 'rgb(33.3%, 66.7%, 50.5%)',
  'hsl(120, 50%, 50%)', 'hsla(240, 100%, 50%, 0.3)', 'hsl(400deg, 50%, 50%)',
  'hsl(-30, 50%, 50%)', 'hsl(210, 33.5%, 47.25%)', 'hwb(60, 20%, 30%)',
  'hwb(0, 60%, 60%, 0.5)', 'hwb(200deg, 10%, 5%)', 'red', 'Red', 'rebeccapurple',
  'transparent', 'notacolor', '', '  blue  ', 'rgb(1,2)', 'foo bar',
  'rgba(0, 0, 0, .1)', 'rgba(1,2,3,1.2.3)', 'hsla(10, 20%, 30%)',
  'hsl(0, 0%, 0%)', 'cyan', 'magenta', 'grey', 'gray', 'aqua', 'white',
  'rgba(54, 162, 235, 0.2)', 'rgba(255, 99, 132, 1)', 'rgba(0,0,0,0.1)',
  { r: 10, g: 20, b: 30 }, { r: 10, g: 20, b: 30, a: 0.4 },
  { red: 1, green: 2, blue: 3, alpha: 0.2 }, { h: 200, s: 50, l: 40 },
  { hue: 20, saturation: 60, lightness: 70 }, { h: 100, s: 30, v: 80 },
  { h: 50, w: 20, b: 10 }, { c: 10, m: 20, y: 30, k: 40 },
  { cyan: 0, magenta: 100, yellow: 50, black: 10 }, { r: '12', g: 20, b: 30 },
  { g: 10 }, { r: 300, g: -1, b: 2.5 }, { r: 10, g: 20 }, { h: 359.6, s: 99.5, l: 0.4 },
  { c: 0, m: 0, y: 0, k: 100 }, { h: 0, w: 70, b: 70 },
];

const bases = ['rgba(255, 99, 132, 0.6)', '#36a2eb', 'hsl(30, 80%, 40%)', 'black', 'white',
  'rgba(75, 192, 192, 0.2)'];

const ops = [
  ['lighten', 0.2], ['lighten', 1.5], ['darken', 0.1], ['darken', 0.5], ['saturate', 0.5],
  ['desaturate', 0.5], ['whiten', 0.5], ['blacken', 0.5], ['greyscale'], ['clearer', 0.5],
  ['opaquer', 0.5], ['negate'], ['rotate', 180], ['rotate', -90], ['rotate', 725],
  ['mix', { $color: '#00f' }], ['mix', { $color: 'rgba(0,0,255,0.2)' }, 0.3],
  ['mix', { $color: 'rgba(255,255,255,0.5)' }, 0.75], ['mix', { $color: '#123456' }, 0],
  ['mix', { $color: '#123456' }, 1],
  ['alpha', 0.5], ['alpha', 2], ['alpha', -1], ['alpha', 0], ['alpha', '0.25'],
  ['red', 100], ['green', 300], ['blue', 12.6], ['red', '77'],
  ['hue', 400], ['hue', -30], ['hue', 0], ['hue', 359.5], ['saturation', 20], ['lightness', 80],
  ['saturationv', 40], ['whiteness', 30], ['blackness', 30], ['value', 50],
  ['cyan', 50], ['magenta', 50], ['yellow', 50], ['black', 50],
  ['rgb', 10, 20, 30], ['rgb', 10, 20, 30, 0.5], ['rgb', [10, 20, 30, 0.5]], ['rgb', { r: 1, g: 2, b: 3 }],
  ['rgb', { red: 7, green: 8, blue: 9, alpha: 0.1 }], ['rgb', [10]], ['rgb', []],
  ['hsl', 10, 20, 30], ['hsl', { h: 300, s: 40, l: 60, a: 0.9 }], ['hsv', [10, 20, 30]],
  ['hsv', 360, 100, 100], ['hwb', 10, 20, 30, 0.4], ['hwb', 0, 80, 50],
  ['cmyk', 10, 20, 30, 40, 0.7], ['cmyk', { c: 5, m: 6, y: 7, k: 8 }],
  ['clone'],
  ['red'], ['green'], ['blue'], ['hue'], ['saturation'], ['lightness'], ['saturationv'],
  ['whiteness'], ['blackness'], ['value'], ['cyan'], ['magenta'], ['yellow'], ['black'],
  ['alpha'], ['rgb'], ['hsl'], ['hsv'], ['hwb'], ['cmyk'], ['rgbArray'], ['hslArray'],
  ['hsvArray'], ['hwbArray'], ['cmykArray'], ['rgbaArray'], ['hslaArray'],
  ['contrast', { $color: 'white' }], ['contrast', { $color: '#333' }],
  ['level', { $color: 'white' }], ['level', { $color: '#777' }], ['level', { $color: 'black' }],
  ['light'], ['dark'], ['toJSON'], ['isValid'], ['getValues', 'hsl'], ['getValues', 'cmyk'],
];

const chains = [
  // Chart.js usage patterns
  { init: 'rgba(255, 99, 132, 0.2)', ops: [['saturate', 0.5], ['darken', 0.1]] },
  { init: 'rgba(54, 162, 235, 0.2)', ops: [['saturate', 0.5], ['darken', 0.1]] },
  { init: '#ff6384', ops: [['alpha', 0.35]] },
  { init: 'rgba(0,0,0,0.1)', ops: [['mix', { $color: 'rgba(255,255,255,0.8)' }, 0.37]] },
  { init: 'red', ops: [['mix', { $color: 'blue' }, 0.123456]] },
  { init: 'hsl(10, 90%, 45%)', ops: [['lighten', 0.3], ['rotate', 33], ['desaturate', 0.2], ['clearer', 0.3]] },
  { init: '#808080', ops: [['negate'], ['blacken', 0.3], ['whiten', 0.2], ['opaquer', 0.1]] },
  { init: { c: 30, m: 40, y: 50, k: 10 }, ops: [['greyscale'], ['hue', 120], ['saturation', 50]] },
];

const colorCases = [];
for (const input of inputs) colorCases.push({ init: input, ops: [] });
for (const base of bases) for (const op of ops) colorCases.push({ init: base, ops: [op] });
for (const ch of chains) colorCases.push(ch);

for (const cs of colorCases) {
  const c = Color(cs.init);
  let ret;
  let threw = false;
  try {
    for (const op of cs.ops) {
      const args = op.slice(1).map(decodeArg);
      ret = c[op[0]].apply(c, args);
    }
  } catch (e) {
    threw = true;
  }
  cs.threw = threw;
  cs.ret = ret === c ? '$this' : enc(ret);
  cs.result = snapshot(c);
}

// ---- color-string functions ------------------------------------------
const stringCases = [];
for (const input of inputs.filter((x) => typeof x === 'string')) {
  for (const fn of ['getRgba', 'getHsla', 'getHwb', 'getRgb', 'getHsl', 'getAlpha']) {
    stringCases.push({ fn, args: [input], result: safe(() => colorString[fn](input)) });
  }
}
const genCalls = [
  ['hexString', [255, 0, 10]], ['hexString', [10.5, 0.1, 255.75]], ['hexString', [-5, 16, 300]],
  ['hexString', [0.3333333333333333, 1e-7, 4096.0625]],
  ['rgbString', [1, 2, 3]], ['rgbString', [1, 2, 3, 0.5]], ['rgbString', [1, 2, 3], 0.3],
  ['rgbString', [1.5, 2.25, 3], 1], ['rgbString', [1, 2, 3, 0]],
  ['rgbaString', [1, 2, 3]], ['rgbaString', [1, 2, 3, 0.25]], ['rgbaString', [1, 2, 3], 0],
  ['percentString', [255, 128, 0]], ['percentString', [255, 128, 0], 0.5],
  ['percentaString', [255, 128, 0], 0], ['percentaString', [255, 128, 0, 0.4]],
  ['percentaString', [12, 34, 56]],
  ['hslString', [1, 2, 3]], ['hslString', [1, 2, 3, 0.5]], ['hslaString', [1, 2, 3, 0.2]],
  ['hslaString', [1, 2, 3]], ['hwbString', [1, 2, 3]], ['hwbString', [1, 2, 3], 0.5],
  ['hwbString', [1, 2, 3, 1]], ['hwbString', [1, 2, 3, 0.7]],
  ['keyword', [255, 0, 0]], ['keyword', [0, 255, 255]], ['keyword', [255, 0, 255, 0.5]],
  ['keyword', [128, 128, 128]], ['keyword', [1, 2, 3]],
];
for (const call of genCalls) {
  const fn = call[0];
  const args = call.slice(1);
  stringCases.push({ fn, args, result: safe(() => colorString[fn].apply(null, args)) });
}

// ---- conversions / convert -------------------------------------------
const spaceInputs = {
  rgb: [[255, 0, 0], [12, 200, 77], [128, 128, 128], [0, 0, 0], [255, 255, 255], [10.5, 20.25, 30],
    [0, 255, 255], [70, 130, 180]],
  hsl: [[0, 100, 50], [210, 40, 60], [359, 10, 90], [120, 0, 30], [400, 50, 50], [45, 100, 100],
    [300, 75.5, 33.3], [0, 0, 0]],
  hsv: [[0, 100, 100], [210, 40, 60], [359, 10, 90], [120, 0, 30], [360, 50, 50], [45.5, 66.6, 12.3],
    [0, 0, 0]],
  hwb: [[0, 60, 60], [90, 20, 30], [180, 0, 0], [359, 10, 10], [360, 30, 30], [250.5, 12.5, 40]],
  cmyk: [[0, 100, 100, 0], [10, 20, 30, 40], [0, 0, 0, 100], [0, 0, 0, 0], [55.5, 12, 99, 3]],
  keyword: ['red', 'rebeccapurple', 'cyan', 'white', 'grey'],
  xyz: [[41.24, 21.26, 1.93], [50, 50, 50], [0, 0, 0], [95.047, 100, 108.883], [0.5, 0.2, 0.1]],
  lab: [[53.2, 80.1, 67.2], [5, 10, -10], [100, 0, 0], [0, 0, 0], [70, -40, 30]],
  lch: [[53, 104, 40], [5, 20, 300], [100, 0, 0], [60, 50, 150]],
};
const convCases = [];
for (const func of Object.keys(conversions)) {
  const from = /(\w+)2(\w+)/.exec(func)[1];
  for (const input of spaceInputs[from]) {
    convCases.push({ func, raw: true, input, result: safe(() => convert[func + 'Raw'](input)) });
    convCases.push({ func, raw: false, input, result: safe(() => convert[func](input)) });
  }
}

const data = { colorCases, stringCases, convCases };
const json = JSON.stringify(data);
const out = "// GENERATED by test/color/oracle/generate_oracle.js from the original JS\n" +
  "// sources in referencias/deps. Do not edit by hand.\n\n" +
  "const String oracleJson = r'''" + json + "''';\n";
fs.writeFileSync(path.join(root, 'test', 'color', 'color_oracle_data.dart'), out);
console.log('colorCases', colorCases.length, 'stringCases', stringCases.length, 'convCases', convCases.length);
