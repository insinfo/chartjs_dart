# Guia de Port — Chart.js 2.6.0 (JavaScript) → `chartjs_dart` (Dart web puro)

Fonte de referência: `referencias/chart.js/src` (tag `v2.6.0`, idêntico ao `dist/Chart.js`
usado no rava: `referencias/Chart-2.6.0-bundle-rava.js`). Dependências que o bundle embute
estão em `referencias/deps/` (chartjs-color 2.1, chartjs-color-string, color-convert, color-name).
`moment` **não** vem no bundle (o Chart.js usa `window.moment`): portamos um subconjunto em
`lib/src/moment/moment.dart`.

Alvo: pacote `chartjs_dart` em `lib/`, **única dependência de runtime `web: ^1.1.1`**
(`package:web` + `dart:js_interop`). **Proibido `dart:html`**, `dart:js`, `package:js`.
SDK: Dart 3.6 (`environment: sdk ^3.6.0`). Compilador alvo: dart2js (DDC no `webdev serve`).

O port é **fiel**: mesma estrutura de arquivos, mesmos nomes de classes, métodos,
propriedades e chaves de opções, mesma lógica e mesma ordem de operações. Não “melhore”,
não simplifique algoritmos, não remova features (inclusive as marcadas `@deprecated`).
Preserve os comentários do original (em inglês). Onde algo for impossível/diferente em Dart,
escreva `// PORT NOTE: ...` explicando.

---

## 1. Mapeamento de arquivos (1 arquivo JS → 1 arquivo Dart)

`src/<pasta>/<a.b.c>.js` → `lib/src/<pasta>/<a_b_c>.dart` em snake_case
(`core.datasetController.js` → `core_dataset_controller.dart`,
`scale.radialLinear.js` → `scale_radial_linear.dart`, `Chart.PolarArea.js` → `chart_polar_area.dart`,
`src/chart.js` → `lib/src/chart.dart`). Tabela completa no §14.

Cada arquivo Dart é uma biblioteca própria que importa por caminho relativo o que usa.
Imports circulares são permitidos (e esperados: `Chart` ↔ controllers ↔ scales).

## 2. Imports padrão (sempre com prefixo quando indicado)

```dart
import 'dart:math' as math;                 // NUNCA sem prefixo
import 'dart:js_interop';
import 'package:web/web.dart' as web;       // NUNCA sem prefixo
import '../js_compat.dart';                 // sem prefixo (parseFloat, jsNumber, jsTruthy, jsCall...)
import '../core/core_helpers.dart' as helpers;           // Chart.helpers.x        → helpers.x
import '../core/core_canvas_helpers.dart' as canvasHelpers; // Chart.canvasHelpers.x → canvasHelpers.x
import '../core/core_layout_service.dart' as layoutService; // Chart.layoutService.x → layoutService.x
import '../core/core_scale_service.dart' as scaleService;   // Chart.scaleService.x  → scaleService.x
```

## 3. Namespaces do objeto global `Chart` → Dart

| JS | Dart |
|---|---|
| `Chart` (função construtora + `prototype`, core.js + core.controller.js) | `class Chart` em `core/core_controller.dart` |
| `Chart.defaults` / `Chart.defaults.global` / `Chart.defaults.bar` ... | `Chart.defaults` (`Map<String, dynamic>`, getter estático que garante a inicialização) → `Chart.defaults['global']['elements']['point']` |
| `Chart.helpers.x` | função top-level `x` em `core_helpers.dart`, usada como `helpers.x` |
| `Chart.canvasHelpers.x` / `Chart.helpers.canvas.x` | top-level em `core_canvas_helpers.dart` (`canvasHelpers.x`) |
| `Chart.layoutService.x` | top-level em `core_layout_service.dart` (`layoutService.x`); `layoutService.defaults` é `Map` top-level |
| `Chart.scaleService.x` | top-level em `core_scale_service.dart` (`scaleService.constructors`, `scaleService.defaults`, `scaleService.registerScaleType(...)`) |
| `Chart.plugins` / `Chart.pluginService` | `Chart.plugins` → instância `plugins` (classe `PluginService`) em `core_plugin.dart` |
| `Chart.animationService` | instância `animationService` (classe `AnimationService`) em `core_animation.dart` |
| `Chart.Animation` | `class Animation extends Element` |
| `Chart.Element` | `class Element` (`core_element.dart`) |
| `Chart.elements.Arc/Line/Point/Rectangle` | `class Arc/Line/Point/Rectangle extends Element` |
| `Chart.DatasetController` | `class DatasetController` |
| `Chart.controllers.bar = Chart.DatasetController.extend({...})` | `class BarController extends DatasetController` + registro `Chart.controllers['bar'] = BarController.new;` |
| `Chart.controllers.horizontalBar` | `HorizontalBarController extends BarController` |
| `Chart.controllers.bubble/doughnut/pie/line/polarArea/radar` | `BubbleController`, `DoughnutController` (`pie` registra o mesmo), `LineController`, `PolarAreaController`, `RadarController` |
| `Chart.Scale` | `class Scale extends Element implements LayoutItem` |
| `Chart.LinearScaleBase` | `class LinearScaleBase extends Scale` |
| scales registrados (`var LinearScale = ...extend`) | `CategoryScale`, `LinearScale`, `LogarithmicScale`, `RadialLinearScale`, `TimeScale` |
| `Chart.Ticks.generators.linear(...)` / `Chart.Ticks.formatters.linear(...)` | `Ticks.generators['linear']!(...)` / `Ticks.formatters.linear(...)` (`core_ticks.dart`; `generators` é `Map<String, Function>` porque scale.time adiciona `time`) |
| `Chart.Interaction.modes.x(...)` | `Interaction.modes['x']!(...)` (`Map<String, InteractionModeFn>` estático, chave `'x-axis'` incluída) |
| `Chart.Tooltip`, `Chart.Tooltip.positioners` | `class Tooltip extends Element`; `Tooltip.positioners` (`Map<String, Function>` estático) |
| `Chart.Legend`, `Chart.Title` | `class Legend extends Element implements LayoutItem`, `class Title extends ...` |
| `Chart.platform` | `Chart.platform` → instância `platform` (classe `Platform`, `platforms/platform.dart`); implementação DOM em `platform_dom.dart` |
| `Chart.instances`, `Chart.types`, `Chart.controllers` | estáticos de `Chart` (`Map<int, Chart>`, `Map<String, dynamic>`, `Map<String, DatasetControllerFactory>`) |
| `Chart.Bar(ctx, config)` ... (`src/charts/*`) | função top-level `chartBar(item, config)` em `charts/chart_bar.dart` + estático `Chart.Bar(item, config)` que delega (ver §11) |
| `Chart.PluginBase` (deprecated) | `class PluginBase extends ChartPlugin` |

Regra geral: **o que é namespace no JS vira biblioteca/top-level; o que é “classe” (`extend`)
vira classe Dart com herança real** (`X.prototype.m.call(me, ...)` → `super.m(...)`).
`helpers.inherits` / `Chart.Element.extend` não são portados (PORT NOTE: herança Dart).

## 4. Nomes

| JS | Dart |
|---|---|
| métodos/propriedades públicas | **mesmo nome** (`getDatasetMeta`, `isDatasetVisible`, `buildOrUpdateElements`, `getPixelForValue` ...) |
| membro com `_` (`_model`, `_view`, `_chart`, `_datasetIndex`, `_bufferedRender`, `_data`) | prefixo `$` (`$model`, `$view`, `$chart`, `$datasetIndex`, `$bufferedRender`, `$data`) — público para override entre bibliotecas |
| funções locais não exportadas de um módulo (`function interpolate(...)`) | top-level privado `_interpolate` |
| palavras reservadas como nome | sufixo `$` (`default$`, `in$`) |
| **chaves** de opções/model/dataset (strings) | **idênticas ao JS**, inclusive as com `_` (`model['_datasetIndex']`, `vm['_bodyAlign']`) |

## 5. Objetos literais → `Map<String, dynamic>` (REGRA CENTRAL)

Todo objeto literal JS (`{...}`), configs, opções, `_model`, `_view`, `_start`, datasets, `data`,
`chartArea`, `minSize`, `margins`, posições `{x, y}`, retornos como `{angle, distance}`,
`tooltipPosition()`, `getCenterPoint()`, itens de tooltip/legenda, descriptors... são
**`Map<String, dynamic>`**, com as **mesmas chaves**. Acesso `obj.foo` → `obj['foo']`.
Arrays → `List<dynamic>` (ou tipado quando o conteúdo é homogêneo e criado pelo port:
`List<Element>`, `List<Scale>`, `List<String>`).

Exceções (viram classes Dart, com campos de mesmo nome):
`Chart`, `ChartMeta` (o objeto de `getDatasetMeta`), `ChartEvent` (o `IEvent` de platform.dom),
`Element` e subclasses (`Animation`, `Arc`, `Line`, `Point`, `Rectangle`, `Scale`*, `Tooltip`, `Legend`, `Title`),
`DatasetController` e subclasses, plugins (`ChartPlugin`), `PluginService`, `AnimationService`,
`Platform`, `Color` (chartjs-color), `Moment`.

Exceção de desempenho: o `_model` dos pontos, barras e arcos é um `ElementModel`
(`src/core/core_model.dart`). É um `Map<String, dynamic>`, mas guarda as chaves da sua forma
(`pointShape`, `rectangleShape`, `arcShape`) num array de tamanho fixo. Os controllers criam o
modelo com `ElementModel(pointShape)..setSlot(PointSlots.x, x)...` em vez de um literal. Cada
chave do literal JS vira um `setSlot`, inclusive as de valor `null`, porque a chave fica presente
como no JS. Código quente lê a view com `modelValue(vm, pointShape, PointSlots.x)`, que também
aceita um mapa comum. Uma chave fora da forma continua funcionando: vai para um mapa extra.

Mapas criados pelo port: SEMPRE `<String, dynamic>{...}` (nunca deixe a inferência produzir
`Map<String, int>`/`Map<String, Object>`, que quebram em escritas de `null`/outros tipos).
`helpers.clone` gera `Map<String, dynamic>` e `List<dynamic>.of(...)`.

Leitura de números de mapas: o valor pode ser `int` ou `double` (o usuário escreve `radius: 3`).
Nunca faça `as double`; use `as num` / `(x as num).toDouble()` / helpers de `js_compat`
(`jsNumber`, `parseFloat`). Aritmética em `dynamic` é permitida quando simplifica, mas prefira
variáveis locais tipadas (`final double x = (vm['x'] as num).toDouble();`).

Dados do usuário (`config.data`, datasets) **não** são clonados (igual ao JS): podem ter tipo
de mapa mais estreito. O port só escreve em `data`/`dataset` o que o JS escreve, e
`dataset._meta` fica num `Expando` (ver `ChartMeta`) — PORT NOTE.

## 6. `undefined`/`null`, truthiness, números (semântica JS)

- Dart `null` representa **`undefined` e `null`**. `helpers.getValueOrDefault(v, d)` retorna `d` para `null`.
  Onde o JS diferencia (`x === null` vs `undefined`) e isso importar, use `map.containsKey(k)` e comente.
- Truthiness: `if (x)` com valor dinâmico → `if (jsTruthy(x))`; `a || b` → `jsTruthy(a) ? a : b`
  (0, NaN, '' e false são falsy!). Para `bool?` use `== true`.
- `+x` / `Number(x)` → `jsNumber(x)`; `parseFloat` → `parseFloat`; `parseInt(x, 10)` → `jsParseInt(x)`
  (retorna double, NaN se falhar); `isNaN(x)` → `jsIsNaN(x)`; `isFinite(x)` → `jsIsFinite(x)`.
- `Math.round` → `jsRound` (meio para +∞); `%` com negativos → `jsMod` (sinal do dividendo);
  `toFixed` → `jsToFixed`; número → string (`'' + n`, concatenação, `join`) → `jsToString(n)` / `jsNumToString`
  (`1.0` imprime `'1'` como no JS). **Toda** interpolação de número em string (fontes CSS `fontString`,
  `px`, labels, ticks) passa por `jsToString`.
- `Math.max/min` com NaN propagam NaN no JS; `math.max` do Dart também propaga NaN (ok).
  `Math.max()` sem args = -Infinity. `Math.max(a, undefined)` = NaN.
- Divisão inteira: `~/` não existe no JS; use `/` (double) e `floor()` explícito como no JS.
- `array[i]` fora do limite: JS devolve `undefined`, Dart lança → use `helpers.valueAt(list, i)` (null se fora).
- `typeof x === 'number'` → `x is num`; `'string'` → `String`; `'function'` → `Function`; `'object'` → `Map` (ou `List` conforme contexto).
- `Number.POSITIVE_INFINITY` → `double.infinity`; `Number.MAX_VALUE` → `double.maxFinite`.

## 7. Callbacks e `this`

JS chama callbacks com `fn.call(thisArg, a, b)` ignorando aridade. Em Dart use
**`jsCall(fn, [a, b], thisArg)`** (em `js_compat.dart`) ou `helpers.callback(fn, args, thisArg)`:
- passa só os argumentos que a função declara (como o JS ignora extras; completa com `null` se pedir mais);
- **o `this` do JS é passado como argumento posicional EXTRA no final** (o callback Dart que precisa
  de `this` declara mais um parâmetro, ex. legend `onClick: (e, legendItem, legend) {...}`,
  tooltip `label: (tooltipItem, data, tooltip) {...}`, `onClick: (event, activeElements, chart) {...}`).
- Valor `null`/não-função → nada é chamado (retorna `null`).
Defaults do Chart.js que usam `this` (ex. `legend.onClick` usa `this.chart`) viram closures que
recebem o `this` nesse parâmetro extra.

## 8. Inicialização (módulos com efeitos colaterais)

No JS cada módulo `module.exports = function(Chart) {...}` roda no `require` e escreve em
`Chart.defaults`, registra scales/controllers/plugins. Em Dart, cada arquivo com efeitos
colaterais expõe **`void init<NomeDoModuloEmCamel>()`** (`initCoreAnimation()`,
`initElementPoint()`, `initScaleLinear()`, `initControllerBar()`, `initChartBar()`...).
Plugins: `ChartPlugin initPluginLegend()` devolve o plugin (o JS devolve o objeto).
`lib/src/chart.dart` (port de `src/chart.js`) chama todos **na mesma ordem** dentro de
`ensureChartInitialized()` (idempotente). `Chart.defaults` (getter) e o construtor `Chart(...)`
chamam `ensureChartInitialized()`. Dentro de um `init*` use `Chart.defaults` normalmente.

## 9. Element e configuração dinâmica

`Chart.Element = function(configuration) { helpers.extend(this, configuration); this.initialize.apply(this, arguments); }`
→ `Element([Map<String, dynamic>? configuration])`: aplica cada chave via `setProperty(key, value)`
e chama `initialize(configuration)`. `Element` declara os campos comuns
(`$chart`, `$datasetIndex`, `$index`, `$model`, `$view`, `$start`, `$xScale`, `$yScale`, `$scale`,
`$children`, `$loop`, `hidden`, `custom`) e trata as chaves JS (`'_chart'`, `'_model'`...).
Subclasses com campos próprios vindos de `configuration` sobrescrevem
`setProperty`/`getProperty` com `switch` e terminam em `super`. Chaves desconhecidas vão para
`element.extra` (`Map<String, dynamic>`). `helpers.extend(obj, map)` funciona com `Map` e com
`PropertyBag` (interface implementada por `Element`).

## 10. Interop web (`package:web` 1.1)

- Estilos de canvas: `ctx.fillStyle = helpers.toCanvasStyle(value)` (aceita `String`, `CanvasGradient`,
  `CanvasPattern`, `Color`); `ctx.font = '...'`; `ctx.lineWidth = n`; `ctx.setLineDash(list.map((e) => e.toJS).toList().toJS)`.
- `ctx.strokeStyle` lido de volta (`color(ctx.strokeStyle)` em element.point) → use o valor que você atribuiu.
- `value instanceof CanvasPattern` → `helpers.isCanvasPattern(value)`; `CanvasGradient` → `helpers.isCanvasGradient(value)`.
- Listeners DOM: guarde o `JSFunction` para remover: `final JSFunction js = ((web.Event e) {...}).toJS;`.
- `requestAnimationFrame` → `helpers.requestAnimFrame(() {...})`.
- Propriedades “expando” em objetos DOM (`canvas._chartjs`, `node._chartjs`) → `Expando<...>` Dart.
- Estilo computado: `web.window.getComputedStyle(el).getPropertyValue('padding-left')`.

## 11. Atalhos `src/charts/*` (`Chart.Bar(context, config)`)

`Chart.Bar = function(context, config) { config.type = 'bar'; return new Chart(context, config); }`
→ métodos estáticos em `Chart` não podem ser criados por outro arquivo, então cada
`charts/chart_x.dart` expõe função top-level (`Chart chartBar(Object item, Map<String, dynamic> config)`)
e o arquivo também define os defaults do tipo (ex. `Chart.defaults['scatter']`, controller `scatter`).
`Chart` declara os estáticos `Chart.Bar`, `Chart.Line`, ... delegando a essas funções.

## 11b. Patch local do rava

O bundle do rava tem um patch em `getConstraintDimension` (core.helpers): se `domNode` não é um
`Element`, usa `parentNode.querySelector('canvas')` (compatibilidade canvas2svg). Portado com PORT NOTE.

## 12. Eventos

`platform.dom` converte eventos nativos em `ChartEvent {type, chart, native, x, y}`
(`native` = `web.Event`). `chart.options.events` (lista de nomes) decide quais escutar.
Hooks/callbacks de hover/click recebem `e.native` (como no JS).

## 13. Testes

Porte os specs relevantes de `referencias/chart.js/test/specs/*.tests.js` para
`test/<nome_snake>_test.dart` (`package:test`), rodando com `dart test -p chrome`.
Os helpers jasmine (`jasmine.utils.js`, `jasmine.matchers.js`: `acquireChart`, `releaseChart`,
`triggerMouseEvent`, `toBeCloseToPixel`, `toEqualOneOf`) ficam em `test/support/` (integrador).
Priorize: helpers, cores, ticks/escalas (valores numéricos), `_model` dos controllers após `update()`,
layout, plugins, tooltip/legend (modelos).

## 14. Tabela de mapeamento e áreas (ownership)

| JS (`src/`) | Dart (`lib/src/`) | Área |
|---|---|---|
| chart.js | chart.dart | integrador |
| core/core.js | core/core.dart | fundação |
| core/core.helpers.js | core/core_helpers.dart | fundação |
| core/core.element.js | core/core_element.dart | fundação |
| core/core.controller.js | core/core_controller.dart | fundação |
| core/core.datasetController.js | core/core_dataset_controller.dart | fundação |
| core/core.plugin.js | core/core_plugin.dart | fundação |
| core/core.animation.js | core/core_animation.dart | fundação |
| core/core.layoutService.js | core/core_layout_service.dart | fundação |
| core/core.scaleService.js | core/core_scale_service.dart | fundação |
| platforms/platform.js | platforms/platform.dart | fundação |
| platforms/platform.dom.js | platforms/platform_dom.dart | D |
| core/core.canvasHelpers.js | core/core_canvas_helpers.dart | D |
| core/core.interaction.js | core/core_interaction.dart | D |
| core/core.tooltip.js | core/core_tooltip.dart | D |
| elements/element.arc.js / line / point / rectangle | elements/element_arc.dart / element_line.dart / element_point.dart / element_rectangle.dart | D |
| core/core.ticks.js | core/core_ticks.dart | C |
| core/core.scale.js | core/core_scale.dart | C |
| scales/scale.linearbase.js | scales/scale_linearbase.dart | C |
| scales/scale.category.js | scales/scale_category.dart | C |
| scales/scale.linear.js | scales/scale_linear.dart | C |
| scales/scale.logarithmic.js | scales/scale_logarithmic.dart | C |
| scales/scale.radialLinear.js | scales/scale_radial_linear.dart | C |
| scales/scale.time.js | scales/scale_time.dart | C |
| controllers/controller.bar.js / bubble / doughnut / line / polarArea / radar | controllers/controller_bar.dart / controller_bubble.dart / controller_doughnut.dart / controller_line.dart / controller_polar_area.dart / controller_radar.dart | E |
| charts/Chart.Bar.js ... Chart.Scatter.js | charts/chart_bar.dart ... chart_scatter.dart | E |
| plugins/plugin.filler.js / legend / title | plugins/plugin_filler.dart / plugin_legend.dart / plugin_title.dart | F |
| (deps) chartjs-color, chartjs-color-string, color-convert, color-name | color/color.dart, color/color_string.dart, color/conversions.dart, color/color_convert.dart, color/color_name.dart | A |
| (moment, subconjunto) | moment/moment.dart | B |
| — | js_compat.dart | fundação |

## 15. Regras de trabalho para subagentes

1. Escreva **somente** nos arquivos da sua área (e nos testes correspondentes). Não crie stubs em áreas alheias.
2. Antes de usar algo de outra área: se o `.dart` já existe, leia-o e use a API real; senão leia o JS e use
   o nome/assinatura que resulta deste guia.
3. Valide com `dart analyze lib/src/<sua área>`; erros causados **apenas** por arquivos ainda inexistentes de
   outras áreas são esperados. Erros na sua área: corrija.
4. Não deixe `UnimplementedError`/TODO onde o JS tem lógica — porte tudo.
5. Porte os testes da sua área (§13).
6. Relatório final: arquivos criados, desvios do JS (PORT NOTEs), suposições sobre APIs de outras áreas, pendências.
