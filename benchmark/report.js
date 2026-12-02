// Aggregates benchmark/build/results.jsonl (written by run.sh) into a
// Markdown table: median over runs of each scenario's median time.
'use strict';
var fs = require('fs');

var lines = fs.readFileSync(process.argv[2], 'utf8').split('\n').filter(Boolean);
var byImpl = {};
var scenarios = [];
lines.forEach(function(line) {
  var entry = JSON.parse(line);
  byImpl[entry.impl] = byImpl[entry.impl] || {};
  entry.results.forEach(function(r) {
    if (scenarios.indexOf(r.name) < 0) {
      scenarios.push(r.name);
    }
    (byImpl[entry.impl][r.name] = byImpl[entry.impl][r.name] || []).push(r.median);
  });
});

function median(values) {
  var sorted = values.slice().sort(function(a, b) {
    return a - b;
  });
  return sorted[Math.floor(sorted.length / 2)];
}

var impls = Object.keys(byImpl);
var base = impls[0];
var header = '| Scenario | ' + impls.join(' | ') + ' |';
var rows = [header, '|---|' + impls.map(function() {
  return '---:';
}).join('|') + '|'];
scenarios.forEach(function(name) {
  var baseValue = median(byImpl[base][name]);
  rows.push('| ' + name + ' | ' + impls.map(function(impl) {
    var value = median(byImpl[impl][name]);
    var text = value.toFixed(2) + ' ms';
    if (impl !== base) {
      text += ' (' + (value / baseValue).toFixed(2) + 'x)';
    }
    return text;
  }).join(' | ') + ' |');
});
console.log(rows.join('\n'));
