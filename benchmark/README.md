# Benchmark: chartjs_dart vs Chart.js 2.6.0

The same scenarios run against the official Chart.js 2.6.0 build
(`Chart.bundle.min.js` from npm) and against this port compiled with dart2js
(`-O2` and `-O4`):

- `bench_js.js` / `js.html`: the upstream build;
- `bench.dart` / `dart.html`: the port, scenario by scenario like the JS.

Both versions use the same deterministic data. A shared `sin`-based generator
gives identical numbers in JS and Dart. The canvas is 800×400, with animations
and responsiveness off. Each scenario has warm-up iterations, and the table
shows the median time of an iteration.

```
bash benchmark/run.sh             # RUNS=5 by default; downloads chart.js@2.6.0 with npm pack if needed
node benchmark/profile.js <chrome> <file:///.../benchmark/dart.html> 40   # CPU profile (INCLUSIVE=1 for inclusive time)
```

## Results

Measured with Chrome headless on Windows 11 and Dart 3.6.2 (2026-12-02), as
the median of 3 runs:

| Scenario | Chart.js 2.6.0 (JS) | chartjs_dart -O2 | chartjs_dart -O4 |
|---|---:|---:|---:|
| create line 3x1000 | 11.10 ms | 67.50 ms (6.08x) | 48.00 ms (4.32x) |
| create bar 3x200 | 3.80 ms | 15.30 ms (4.03x) | 11.00 ms (2.89x) |
| create pie 100 | 0.70 ms | 2.30 ms (3.29x) | 1.70 ms (2.43x) |
| create radar 3x50 | 1.50 ms | 5.90 ms (3.93x) | 4.30 ms (2.87x) |
| create time 500 | 3.40 ms | 13.40 ms (3.94x) | 10.10 ms (2.97x) |
| update line 3x1000 | 5.10 ms | 29.70 ms (5.82x) | 19.10 ms (3.75x) |
| draw line 3x1000 | 1.90 ms | 4.90 ms (2.58x) | 6.50 ms (3.42x) |
| hover bar 3x200 (tooltip) | 0.90 ms | 2.70 ms (3.00x) | 2.90 ms (3.22x) |

Code size, for a page that uses every chart type:

| | minified | gzip |
|---|---:|---:|
| Chart.js 2.6.0 `Chart.bundle.min.js` (with moment) | 197 KB | 59 KB |
| chartjs_dart, dart2js `-O2` (benchmark page) | 385 KB | 119 KB |
| chartjs_dart, dart2js `-O4` (benchmark page) | 365 KB | 115 KB |

In absolute terms the port stays interactive: a 3000-point line chart updates
in about 20–30 ms, and a tooltip hover takes about 3 ms. Relative to the JS
original it is 2.5–6× slower. The gap is largest when a chart is created or
updated with many points, and smallest when drawing, because both versions
spend that time in the same canvas calls.

## Where the time goes

The CPU profile (`profile.js`) of the `-O2` build shows two causes.

1. **The element models are `Map`s.** Chart.js creates a small object literal
   per point on every update (`_model`, about 12–16 keys) and copies it for
   `_view`/`_start`. V8 gives object literals a hidden class, so creating and
   reading them is cheap. The faithful port uses `Map<String, dynamic>`.
   dart2js implements it as a `LinkedHashMap`, whose hash tables are kept in
   dictionary mode, so every literal pays one hash insertion per key. Creating
   these maps (`LinkedHashMap._literal`, `fillLiteralMap`) and reading and
   writing them (`$index`, `$indexSet`, `_addHashTableEntry`) take about 40%
   of the time.
2. **Type checks.** The `as`/`is` checks on `dynamic` values that come out of
   the maps take about 10% of the time. `-O4` removes part of them, which is
   why it is 25–35% faster.

Already optimized:
- The arity of callbacks is cached per function: `jsCall` and `helpers.each`
  used to run function type tests on every call.
- The line controller writes the Bézier control points straight into the
  model (`helpers.splineCurveInto`), with no intermediate maps per point.

Together these gave about 10–15% on create and update.

The next step would be to replace the model `Map`s with classes that have
fields: `x`, `y`, `radius` and so on, plus a map for extra keys. They would
keep `operator []` for the code that reads them by key. That change reaches
every element and controller, so it was left out of the faithful port. It
should remove most of the gap in the create and update scenarios.
