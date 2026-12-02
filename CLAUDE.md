# CLAUDE.md

Instruções permanentes para assistentes de IA neste repositório.

## Projeto
- `chartjs_dart`: port em Dart puro (web) do Chart.js 2.6.0 (`referencias/chart.js/src`, tag `v2.6.0`).
- Fonte usada em produção (rava): `referencias/Chart-2.6.0-bundle-rava.js` (= `dist/Chart.js` 2.6.0 + 1 patch local
  canvas2svg em `getConstraintDimension`). Dependências embutidas no bundle extraídas em `referencias/deps/`
  (chartjs-color, chartjs-color-string, color-convert, color-name). `moment` NÃO vem no bundle: port mínimo em `lib/src/moment/`.
- Única dependência de runtime: `web: ^1.1.1` (`package:web` + `dart:js_interop`). Nada de `dart:html`.
- Convenções de port OBRIGATÓRIAS: ver `doc/PORTING_GUIDE.md`.

## Autoria de commits — REGRA PERMANENTE
- **NUNCA** adicione trailers de coautoria de IA (`Co-Authored-By: Claude ...`,
  `🤖 Generated with ...`) em commits ou descrições de PR.
