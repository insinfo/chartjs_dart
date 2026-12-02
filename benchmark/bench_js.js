// Benchmark of the upstream Chart.js 2.6.0 (official build). Mirrors
// bench.dart scenario by scenario; see benchmark/README.md.
(function() {
  'use strict';

  // Deterministic pseudo-random numbers in [0, 1), identical to bench.dart.
  var k = 0;
  function rand() {
    var v = Math.sin(++k * 12.9898) * 43758.5453;
    return v - Math.floor(v);
  }
  var COLORS = ['#ff6384', '#36a2eb', '#ffcd56', '#4bc0c0', '#9966ff'];

  function values(n) {
    var out = [];
    for (var i = 0; i < n; i++) {
      out.push(Math.round((rand() * 200 - 100) * 100) / 100);
    }
    return out;
  }

  function labels(n) {
    var out = [];
    for (var i = 0; i < n; i++) {
      out.push('L' + i);
    }
    return out;
  }

  function baseOptions() {
    return {
      animation: false,
      responsive: false,
      hover: {animationDuration: 0, mode: 'index', intersect: false},
      tooltips: {mode: 'index', intersect: false}
    };
  }

  function lineConfig(points, datasets) {
    var ds = [];
    for (var d = 0; d < datasets; d++) {
      ds.push({label: 'D' + d, data: values(points), borderColor: COLORS[d], backgroundColor: COLORS[d], fill: false});
    }
    return {type: 'line', data: {labels: labels(points), datasets: ds}, options: baseOptions()};
  }

  function barConfig(points, datasets) {
    var ds = [];
    for (var d = 0; d < datasets; d++) {
      ds.push({label: 'D' + d, data: values(points), backgroundColor: COLORS[d]});
    }
    return {type: 'bar', data: {labels: labels(points), datasets: ds}, options: baseOptions()};
  }

  function pieConfig(points) {
    var data = values(points).map(Math.abs);
    var bg = data.map(function(_, i) {
      return COLORS[i % COLORS.length];
    });
    var options = baseOptions();
    options.legend = {display: false};
    return {type: 'pie', data: {labels: labels(points), datasets: [{data: data, backgroundColor: bg}]}, options: options};
  }

  function timeConfig(points) {
    var start = Date.UTC(2017, 0, 1);
    var data = values(points).map(function(v, i) {
      return {x: start + i * 3600 * 1000, y: v};
    });
    var options = baseOptions();
    options.scales = {xAxes: [{type: 'time'}]};
    return {type: 'line', data: {datasets: [{label: 'T', data: data, borderColor: COLORS[0], fill: false}]}, options: options};
  }

  function radarConfig(points, datasets) {
    var ds = [];
    for (var d = 0; d < datasets; d++) {
      ds.push({label: 'D' + d, data: values(points).map(Math.abs), borderColor: COLORS[d], backgroundColor: COLORS[d]});
    }
    return {type: 'radar', data: {labels: labels(points), datasets: ds}, options: baseOptions()};
  }

  var canvas = document.createElement('canvas');
  canvas.width = 800;
  canvas.height = 400;
  canvas.style.width = '800px';
  canvas.style.height = '400px';
  document.body.appendChild(canvas);
  var ctx = canvas.getContext('2d');

  function measure(name, warmup, iterations, setup, run, teardown) {
    var state = setup ? setup() : null;
    var i;
    for (i = 0; i < warmup; i++) {
      run(state, i);
    }
    var times = [];
    for (i = 0; i < iterations; i++) {
      var t0 = performance.now();
      run(state, i);
      times.push(performance.now() - t0);
    }
    if (teardown) {
      teardown(state);
    }
    times.sort(function(a, b) {
      return a - b;
    });
    var sum = times.reduce(function(a, b) {
      return a + b;
    }, 0);
    return {name: name, median: times[Math.floor(times.length / 2)], mean: sum / times.length, min: times[0]};
  }

  function createScenario(name, iterations, makeConfig) {
    return measure(name, 3, iterations, null, function() {
      var chart = new Chart(ctx, makeConfig());
      chart.destroy();
    });
  }

  function hoverEvent(x, y) {
    var rect = canvas.getBoundingClientRect();
    return new MouseEvent('mousemove', {clientX: rect.left + x, clientY: rect.top + y, bubbles: true});
  }

  var results = [];
  results.push(createScenario('create line 3x1000', 20, function() {
    return lineConfig(1000, 3);
  }));
  results.push(createScenario('create bar 3x200', 20, function() {
    return barConfig(200, 3);
  }));
  results.push(createScenario('create pie 100', 30, function() {
    return pieConfig(100);
  }));
  results.push(createScenario('create radar 3x50', 30, function() {
    return radarConfig(50, 3);
  }));
  results.push(createScenario('create time 500', 20, function() {
    return timeConfig(500);
  }));
  results.push(measure('update line 3x1000', 3, 30, function() {
    return new Chart(ctx, lineConfig(1000, 3));
  }, function(chart) {
    chart.data.datasets.forEach(function(ds) {
      ds.data = values(ds.data.length);
    });
    chart.update();
  }, function(chart) {
    chart.destroy();
  }));
  results.push(measure('draw line 3x1000', 3, 50, function() {
    return new Chart(ctx, lineConfig(1000, 3));
  }, function(chart) {
    chart.draw();
  }, function(chart) {
    chart.destroy();
  }));
  results.push(measure('hover bar 3x200 (tooltip)', 3, 100, function() {
    return new Chart(ctx, barConfig(200, 3));
  }, function(chart, i) {
    canvas.dispatchEvent(hoverEvent(60 + (i * 37) % 700, 100 + (i * 13) % 200));
  }, function(chart) {
    chart.destroy();
  }));

  var pre = document.createElement('pre');
  pre.id = 'results';
  pre.textContent = JSON.stringify(results);
  document.body.appendChild(pre);
})();
