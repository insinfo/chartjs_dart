// CPU profile of a benchmark page through the Chrome DevTools Protocol
// (Node 22+, built-in WebSocket). Prints the functions with the most self time.
//
//   node benchmark/profile.js <chrome.exe> <page url> [top]
'use strict';
var childProcess = require('child_process');

var chrome = process.argv[2];
var url = process.argv[3];
var top = Number(process.argv[4] || 30);
var port = 9333;

var proc = childProcess.spawn(chrome, [
  '--headless=new', '--disable-gpu', '--no-first-run', '--remote-debugging-port=' + port,
  '--user-data-dir=' + require('os').tmpdir() + '/chartjs-bench-profile', 'about:blank'
], {stdio: 'ignore'});

function sleep(ms) {
  return new Promise(function(r) {
    setTimeout(r, ms);
  });
}

async function main() {
  var targets;
  for (var i = 0; i < 50; i++) {
    try {
      targets = await (await fetch('http://127.0.0.1:' + port + '/json')).json();
      if (targets.some(function(t) {
        return t.type === 'page';
      })) {
        break;
      }
    } catch (e) { /* not ready */ }
    await sleep(200);
  }
  var page = targets.find(function(t) {
    return t.type === 'page';
  });
  var ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise(function(r) {
    ws.onopen = r;
  });
  var id = 0;
  var pending = {};
  var events = [];
  ws.onmessage = function(m) {
    var msg = JSON.parse(m.data);
    if (msg.id && pending[msg.id]) {
      pending[msg.id](msg.result);
      delete pending[msg.id];
    } else if (msg.method) {
      events.push(msg);
    }
  };
  function send(method, params) {
    return new Promise(function(r) {
      pending[++id] = r;
      ws.send(JSON.stringify({id: id, method: method, params: params || {}}));
    });
  }

  await send('Page.enable');
  await send('Runtime.enable');
  await send('Profiler.enable');
  await send('Profiler.setSamplingInterval', {interval: 100});
  await send('Profiler.start');
  await send('Page.navigate', {url: url});
  for (var j = 0; j < 600; j++) {
    var res = await send('Runtime.evaluate', {expression: '!!document.getElementById("results")', returnByValue: true});
    if (res && res.result && res.result.value) {
      break;
    }
    await sleep(100);
  }
  var profile = (await send('Profiler.stop')).profile;

  var selfTime = {};
  var nodes = {};
  profile.nodes.forEach(function(n) {
    nodes[n.id] = n;
  });
  var dt = profile.timeDeltas;
  for (var k = 0; k < profile.samples.length; k++) {
    var node = nodes[profile.samples[k]];
    var f = node.callFrame;
    var key = (f.functionName || '(anonymous)') + ' ' + f.url.split('/').pop() + ':' + f.lineNumber;
    selfTime[key] = (selfTime[key] || 0) + (dt[k] || 0);
  }
  var total = Object.values(selfTime).reduce(function(a, b) {
    return a + b;
  }, 0);
  function print(title, table) {
    console.log('== ' + title);
    Object.entries(table).sort(function(a, b) {
      return b[1] - a[1];
    }).slice(0, top).forEach(function(e) {
      console.log((e[1] / 1000).toFixed(1).padStart(8) + ' ms ' + (100 * e[1] / total).toFixed(1).padStart(5) + '%  ' + e[0]);
    });
  }
  print('self time', selfTime);

  if (process.env.INCLUSIVE) {
    var parent = {};
    profile.nodes.forEach(function(n) {
      (n.children || []).forEach(function(c) {
        parent[c] = n.id;
      });
    });
    var inclusive = {};
    for (var s = 0; s < profile.samples.length; s++) {
      var seen = {};
      for (var nid = profile.samples[s]; nid !== undefined; nid = parent[nid]) {
        var cf = nodes[nid].callFrame;
        var name = (cf.functionName || '(anonymous)') + ' ' + cf.url.split('/').pop() + ':' + cf.lineNumber;
        if (!seen[name]) {
          seen[name] = true;
          inclusive[name] = (inclusive[name] || 0) + (dt[s] || 0);
        }
      }
    }
    print('inclusive time', inclusive);
  }
  ws.close();
  proc.kill();
}

main().catch(function(e) {
  console.error(e);
  proc.kill();
  process.exit(1);
});
