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

For profiling, `dart.html?only=<text>&repeat=<n>` runs only the scenarios
whose name contains `<text>`, with `n` times the iterations.

## Results

Measured with Chrome headless on Windows 11 and Dart 3.6.2 (2026-12-02), as
the median of 7 runs:

| Scenario | Chart.js 2.6.0 (JS) | chartjs_dart -O2 | chartjs_dart -O4 |
|---|---:|---:|---:|
| create line 3x1000 | 13.40 ms | 54.20 ms (4.04x) | 42.40 ms (3.16x) |
| create bar 3x200 | 4.20 ms | 16.20 ms (3.86x) | 12.00 ms (2.86x) |
| create pie 100 | 0.70 ms | 2.70 ms (3.86x) | 1.60 ms (2.29x) |
| create radar 3x50 | 1.80 ms | 5.90 ms (3.28x) | 4.50 ms (2.50x) |
| create time 500 | 4.00 ms | 11.50 ms (2.88x) | 9.60 ms (2.40x) |
| update line 3x1000 | 5.70 ms | 25.00 ms (4.39x) | 15.70 ms (2.75x) |
| draw line 3x1000 | 2.20 ms | 6.10 ms (2.77x) | 4.30 ms (1.95x) |
| hover bar 3x200 (tooltip) | 1.10 ms | 3.30 ms (3.00x) | 2.90 ms (2.64x) |

Absolute times vary by 10–20% between sessions, for JS too, so compare the
ratios.

Code size, for a page that uses every chart type (gzip -9):

| | minified | gzip |
|---|---:|---:|
| Chart.js 2.6.0 `Chart.bundle.min.js` (with moment) | 197 KB | 59 KB |
| chartjs_dart, dart2js `-O2` (benchmark page) | 398 KB | 123 KB |
| chartjs_dart, dart2js `-O4` (benchmark page) | 378 KB | 118 KB |

In absolute terms the port stays interactive: a 3000-point line chart updates
in about 15–25 ms, and a tooltip hover takes about 3 ms. Relative to the JS
original it is 2–4.5× slower with `-O2`. The gap is widest when a chart is
created or updated with many points.

## Element models as classes

Chart.js keeps the state of each data element (`_model`, `_view`, `_start`) in
small object literals, recreated for every point on every update. V8 gives
them a hidden class, so they are cheap. Ported as `Map<String, dynamic>`, they
took about 40% of the time. dart2js keeps the hash tables of `LinkedHashMap`
in dictionary mode, so each literal paid one hash insertion per key and each
read paid a hash lookup.

The models of points, bars and arcs are now `ElementModel`s
(`lib/src/core/core_model.dart`). An `ElementModel` is still a
`Map<String, dynamic>`, so code that reads or writes models by key keeps
working, unknown keys included. The keys of its shape live in a fixed-size
array:

- the controllers fill the slots by index;
- `Element.transition` interpolates slot by slot;
- the elements read their view by slot when drawing;
- a read by key finds the slot with a `switch` on the key, so it never hashes.

The table compares the code before and after this change, both with `-O2`.
Runs alternated in the same session, with 4× the iterations
(`dart.html?repeat=4`):

| Scenario | before | after |
|---|---:|---:|
| create line 3x1000 | 69.20 ms | 49.80 ms (-28%) |
| create bar 3x200 | 15.50 ms | 13.60 ms (-12%) |
| create pie 100 | 2.50 ms | 2.20 ms (-12%) |
| create radar 3x50 | 6.00 ms | 5.60 ms (-7%) |
| create time 500 | 13.90 ms | 10.90 ms (-22%) |
| update line 3x1000 | 26.70 ms | 20.20 ms (-24%) |
| draw line 3x1000 | 5.80 ms | 4.90 ms (-16%) |
| hover bar 3x200 (tooltip) | 3.10 ms | 3.10 ms (same) |

With the default iteration counts (3 warm-up iterations), draw and hover come
out 20–25% slower instead. The new code is more polymorphic: a model can be an
`ElementModel` or a plain map. So V8 needs a few more iterations to optimize
it.

## Where the time goes now

- **Options and config are `Map`s.** For every point, the controllers read the
  dataset, the options and `custom`, as the JS does. The JS reads object
  properties, while the port does hash lookups.
- **Type checks.** The `as`/`is` checks on `dynamic` values take about 10% of
  the time. `-O4` removes part of them, which is why it is 20–35% faster.
- **Canvas calls with more than 4 arguments.** dart2js compiles these as
  `ctx[name].apply(ctx, [args])`, which allocates an array. Examples are `arc`
  for every point and `bezierCurveTo` for every curve segment. They take about
  7% of a draw.

Other optimizations:
- The arity of callbacks is cached per function. `jsCall` and `helpers.each`
  used to run function type tests on every call.
- The line controller writes the Bézier control points straight into the
  model (`helpers.splineCurveInto`), with no intermediate maps per point.
