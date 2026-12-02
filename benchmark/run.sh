#!/usr/bin/env bash
# Runs the benchmark: upstream Chart.js 2.6.0 vs chartjs_dart (dart2js -O2 and
# -O4), each page RUNS times in headless Chrome (alternating), and prints the
# median of the per-run medians. See README.md.
set -euo pipefail
cd "$(dirname "$0")/.."

CHROME="${CHROME:-/c/Program Files/Google/Chrome/Application/chrome.exe}"
RUNS="${RUNS:-5}"
OUT=benchmark/build
mkdir -p "$OUT"

if [ ! -f referencias/upstream-dist/package/dist/Chart.bundle.min.js ]; then
  mkdir -p referencias/upstream-dist
  (cd referencias/upstream-dist && npm pack chart.js@2.6.0 >/dev/null && tar -xzf chart.js-2.6.0.tgz)
fi

dart compile js -O2 benchmark/bench.dart -o "$OUT/bench.dart.js" >/dev/null
dart compile js -O4 benchmark/bench.dart -o "$OUT/bench_o4.dart.js" >/dev/null
sed 's#build/bench.dart.js#bench_o4.dart.js#' benchmark/dart.html > "$OUT/dart_o4.html"

page_url() { echo "file:///$(cd "$(dirname "$1")" && pwd -W)/$(basename "$1")"; }

run_page() {
  "$CHROME" --headless=new --disable-gpu --no-first-run --disable-extensions \
    --window-size=1000,800 --dump-dom "$(page_url "$1")" 2>/dev/null |
    sed -n 's#.*<pre id="results">\(.*\)</pre>.*#\1#p'
}

: > "$OUT/results.jsonl"
for i in $(seq 1 "$RUNS"); do
  echo "{\"impl\":\"Chart.js 2.6.0 (JS)\",\"run\":$i,\"results\":$(run_page benchmark/js.html)}" >> "$OUT/results.jsonl"
  echo "{\"impl\":\"chartjs_dart -O2\",\"run\":$i,\"results\":$(run_page benchmark/dart.html)}" >> "$OUT/results.jsonl"
  echo "{\"impl\":\"chartjs_dart -O4\",\"run\":$i,\"results\":$(run_page "$OUT/dart_o4.html")}" >> "$OUT/results.jsonl"
  echo "run $i/$RUNS done" >&2
done

node benchmark/report.js "$OUT/results.jsonl"
