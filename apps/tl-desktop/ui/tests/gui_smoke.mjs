#!/usr/bin/env node
// TensorLab desktop GUI smoke test (zero npm dependencies).
//
// Loads the real apps/tl-desktop/ui/index.html in headless Edge/Chrome/Chromium, injects
// a Tauri IPC shim, and drives the UI through the Chrome DevTools Protocol:
//   - initial render (editor + syntax highlight + console banner + version)
//   - Run button -> console output, workspace table, FigureScene -> SVG
//   - About dialog (version / kernel / license, F1 and Escape)
//   - console REPL command + history
//   - Command Window context menu (Copy / Clear) and Ctrl+L clear
//   - error rendering and clearConsole handling
//
// Usage: node apps/tl-desktop/ui/tests/gui_smoke.mjs [--browser <path>] [--expected-version <v>]
//        版本单源：--expected-version 或环境变量 TL_EXPECTED_VERSION，由 Rust 测试从
//        `env!("CARGO_PKG_VERSION")` 传入；本文件禁止写死版本号。
// Exit code 0 = all assertions passed.

import http from "node:http";
import { spawn } from "node:child_process";
import { readFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const indexHtml = readFileSync(join(here, "..", "index.html"), "utf8");
// 真实导出形态的 FigureScene 快照（外层 schemaVersion/kind + figure.schemaVersion），
// 由 backend `export_figure_scene` → tl-kernel 剥离 `*_source` 后的 IPC 载荷形态。
const figureScene = JSON.parse(
  readFileSync(join(here, "fixtures", "figure_scene.json"), "utf8"),
);
if (figureScene.kind !== "figure-scene" || figureScene.schemaVersion !== 1 ||
    !figureScene.figure || figureScene.figure.schemaVersion !== 4) {
  console.error("FAIL: fixtures/figure_scene.json is not in the real exported envelope shape");
  process.exit(1);
}
// 第二种真实导出形态：error_bar（serde snake_case tag）+ 直方图（bar + histogram_bin_edges）
// + surface（3D，渲染器应显式降级而非静默丢弃）。
const figureSceneErrHist = JSON.parse(
  readFileSync(join(here, "fixtures", "figure_scene_errorbar_hist.json"), "utf8"),
);
if (figureSceneErrHist.kind !== "figure-scene" || figureSceneErrHist.schemaVersion !== 1 ||
    !figureSceneErrHist.figure || figureSceneErrHist.figure.schemaVersion !== 4) {
  console.error("FAIL: fixtures/figure_scene_errorbar_hist.json is not in the real exported envelope shape");
  process.exit(1);
}
// 内核真机导出的原样快照（target/debug/tl-mcp-server.exe 的 `plot` 工具，2026-12-06 采集）：
// 三张 figure：bar+histogram_bin_edges / error_bar / surface，字段与 export_figure_scene 完全一致。
const mcpRealScenes = JSON.parse(
  readFileSync(join(here, "fixtures", "figure_scene_mcp_real.json"), "utf8"),
);
if (!Array.isArray(mcpRealScenes) || mcpRealScenes.length !== 3 ||
    mcpRealScenes.some((s) => s.kind !== "figure-scene" || s.schemaVersion !== 1 ||
      !s.figure || s.figure.schemaVersion !== 4)) {
  console.error("FAIL: fixtures/figure_scene_mcp_real.json is not an array of real exported scenes");
  process.exit(1);
}

// 版本单源（P1-4b）：期望版本由 Rust 测试从 `env!("CARGO_PKG_VERSION")` 传入。
// 本文件**不得**写死版本号——写死会让断言退化为同义反复（只证明 UI 显示了自己写死的串，
// 版本错了也照样绿）。缺失即失败：不做静默默认值。
const argVersionIdx = process.argv.indexOf("--expected-version");
const expectedVersion =
  (argVersionIdx > 0 ? process.argv[argVersionIdx + 1] : null) ||
  process.env.TL_EXPECTED_VERSION ||
  "";
if (!expectedVersion) {
  console.error(
    "FAIL: expected version not provided. Pass `--expected-version <v>` or set " +
      "TL_EXPECTED_VERSION (single source: CARGO_PKG_VERSION of the Tauri crate).",
  );
  process.exit(1);
}

const argBrowser = process.argv.indexOf("--browser");
const candidates = [
  argBrowser > 0 ? process.argv[argBrowser + 1] : null,
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "/usr/bin/google-chrome",
  "/usr/bin/chromium",
  "/usr/bin/chromium-browser",
].filter(Boolean);

function findBrowser() {
  for (const p of candidates) {
    try {
      readFileSync(p);
      return p;
    } catch {
      /* keep looking */
    }
  }
  throw new Error("no Edge/Chrome/Chromium binary found; pass --browser <path>");
}

// 无浏览器时必须显式失败（退出码非 0），不得静默通过或假装已跑。
let browserPath;
try {
  browserPath = findBrowser();
} catch (e) {
  console.error(`GUI SMOKE SKIPPED (treated as failure): ${e.message}`);
  process.exit(1);
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ---------------------------------------------------------------- static server
const server = http.createServer((req, res) => {
  if (req.url === "/" || req.url.startsWith("/index.html")) {
    res.writeHead(200, { "content-type": "text/html; charset=utf-8" });
    res.end(indexHtml);
  } else {
    res.writeHead(404);
    res.end("not found");
  }
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const pageUrl = `http://127.0.0.1:${server.address().port}/index.html`;

// ---------------------------------------------------------------- browser + CDP
const profile = mkdtempSync(join(tmpdir(), "tl-gui-"));
const port = 9333 + Math.floor(Math.random() * 300);
const browser = spawn(browserPath, [
  "--headless=new",
  "--disable-gpu",
  "--no-first-run",
  "--no-default-browser-check",
  `--remote-debugging-port=${port}`,
  `--user-data-dir=${profile}`,
  "about:blank",
], { stdio: "ignore" });

async function browserWs() {
  for (let i = 0; i < 100; i++) {
    try {
      const r = await fetch(`http://127.0.0.1:${port}/json/version`);
      if (r.ok) return (await r.json()).webSocketDebuggerUrl;
    } catch {
      /* not ready */
    }
    await sleep(100);
  }
  throw new Error("DevTools endpoint did not come up");
}

const bws = new WebSocket(await browserWs());
await new Promise((res, rej) => {
  bws.onopen = res;
  bws.onerror = rej;
});
let bmsgId = 0;
const bpending = new Map();
bws.onmessage = (ev) => {
  const msg = JSON.parse(ev.data);
  if (msg.id && bpending.has(msg.id)) {
    const { resolve, reject } = bpending.get(msg.id);
    bpending.delete(msg.id);
    msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result);
  }
};
function bsend(method, params = {}) {
  const id = ++bmsgId;
  bws.send(JSON.stringify({ id, method, params }));
  return new Promise((resolve, reject) => bpending.set(id, { resolve, reject }));
}

const { targetId } = await bsend("Target.createTarget", { url: "about:blank" });
const { sessionId } = await bsend("Target.attachToTarget", { targetId, flatten: true });
const send = (method, params = {}) =>
  bsend(method, params).catch(async (e) => {
    throw e;
  });

// Flattened sessions: attach commands need sessionId; wrap it.
function ssend(method, params = {}) {
  const id = ++bmsgId;
  bws.send(JSON.stringify({ id, method, params, sessionId }));
  return new Promise((resolve, reject) => bpending.set(id, { resolve, reject }));
}

await ssend("Page.enable");
await ssend("Runtime.enable");

// Tauri shim: record every invoke and return canned RunReports.
const shim = `
window.__TL_CALLS__ = [];
window.__TL_LISTENERS__ = {};
window.__TL_PAUSED__ = null;
window.__TAURI_INTERNALS__ = {
  invoke: async (cmd, args) => {
    window.__TL_CALLS__.push({ cmd, args });
    if (cmd === "app_info") {
      return { version: "${expectedVersion}", kernel: "RunMat 0.6.2", compat: "MATLAB R2026a", license: "MIT" };
    }
    if (cmd === "debug_state") return window.__TL_PAUSED__;
    if (cmd === "plugin:event|listen") {
      window.__TL_LISTENERS__[args.event] = window["_" + args.handler];
      return null;
    }
    if (cmd !== "run") return null;
    const src = (args && args.source) || "";
    const vars = [
      { name: "x", className: "double", shape: [1, 5], bytes: 40, preview: "[1 2 3 4 5]", isGpu: false },
      { name: "A", className: "double", shape: [2, 2], bytes: 32, preview: "[1 2; 3 4]", isGpu: false },
    ];
    if (src.indexOf("boom") >= 0) {
      return { events: [], resultText: null, error: { identifier: "test:boom", message: "boom!", line: 1, callstack: [], severity: "error" }, warnings: [], variables: vars, figures: [], durationMs: 1.5, usedJit: false };
    }
    if (src === "clear") {
      return { events: [{ kind: "clearConsole", text: "" }], resultText: null, error: null, warnings: [], variables: [], figures: [], durationMs: 0.5, usedJit: false };
    }
    if (src === "vars") {
      return { events: [{ kind: "output", text: "x =  1  2  3\\n\\nA =\\n\\n     1     2\\n     3     4\\n\\n" }], resultText: null, error: null, warnings: [], variables: vars, figures: [], durationMs: 0.7, usedJit: false };
    }
    if (src.indexOf("mcpreal") >= 0) {
      // 内核真机导出快照（3 张 figure 原样回放）
      const scenes = ${JSON.stringify(mcpRealScenes)};
      return { events: [{ kind: "output", text: "mcpreal\\n" }], resultText: null, error: null, warnings: [], variables: vars, figures: scenes.map((s, i) => ({ handle: i + 1, sceneJson: s })), durationMs: 2.5, usedJit: true };
    }
    if (src.indexOf("errhist") >= 0) {
      // error_bar（真实 tag）+ 直方图（bar + histogram_bin_edges）+ surface（3D 降级）
      const scene = ${JSON.stringify(figureSceneErrHist)};
      window.__TL_FIGURE_SCENE__ = scene;
      return { events: [{ kind: "output", text: "errhist\\n" }], resultText: null, error: null, warnings: [], variables: vars, figures: [{ handle: 2, sceneJson: scene }], durationMs: 1.5, usedJit: true };
    }
    if (src.indexOf("figure") >= 0) {
      // 真实导出形态（fixtures/figure_scene.json，含外层 schemaVersion/kind 与 figure.schemaVersion）
      const scene = ${JSON.stringify(figureScene)};
      window.__TL_FIGURE_SCENE__ = scene;
      return { events: [{ kind: "output", text: "plotting\\n" }], resultText: null, error: null, warnings: [], variables: vars, figures: [{ handle: 1, sceneJson: scene }], durationMs: 2.0, usedJit: true };
    }
    return { events: [{ kind: "output", text: "mock output\\n" }], resultText: "ans = 42", error: null, warnings: [], variables: vars, figures: [], durationMs: 1.0, usedJit: false };
  },
};
window.__TAURI_INTERNALS__.transformCallback = (cb) => {
  const id = "cb" + Math.random().toString(36).slice(2);
  window["_" + id] = cb;
  return id;
};
window.__TL_EMIT__ = (event, payload) => {
  const cb = window.__TL_LISTENERS__[event];
  if (cb) cb({ event, payload });
};
`;

await ssend("Page.addScriptToEvaluateOnNewDocument", { source: shim });
await ssend("Page.navigate", { url: pageUrl });
for (let i = 0; i < 100; i++) {
  const { result } = await ssend("Runtime.evaluate", { expression: "document.readyState", returnByValue: true });
  if (result.value === "complete") break;
  await sleep(50);
}
await sleep(100);

async function evalJs(expression) {
  const { result, exceptionDetails } = await ssend("Runtime.evaluate", {
    expression,
    returnByValue: true,
    awaitPromise: true,
  });
  if (exceptionDetails) {
    const detail = exceptionDetails.exception && exceptionDetails.exception.description
      ? `: ${exceptionDetails.exception.description.split("\n")[0]}`
      : "";
    throw new Error((exceptionDetails.text || "JS exception") + detail);
  }
  return result.value;
}

async function waitFor(expression, label, timeoutMs = 4000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (await evalJs(expression)) return;
    await sleep(50);
  }
  throw new Error(`timeout waiting for: ${label}`);
}

let passed = 0;
const failures = [];
async function check(name, fn) {
  try {
    await fn();
    passed++;
    console.log(`ok   ${name}`);
  } catch (e) {
    failures.push(`${name}: ${e.message}`);
    console.log(`FAIL ${name}: ${e.message}`);
  }
}

// ---------------------------------------------------------------- assertions
// 防漂移：UI 静态兜底（HTML 首帧 / IPC 不可用时的显示值）必须与 crate 版本一致。
// 这里不写死版本号，期望值只来自 TL_EXPECTED_VERSION（CARGO_PKG_VERSION）。
await check("shipped UI fallback version matches crate version", async () => {
  // 正则失配必须 fail（不能静默跳过）：这是判据，不是尽力而为的提取。
  const dd = indexHtml.match(/id="about-version">([^<]+)</);
  const fb = indexHtml.match(/let appInfo = \{ version: "([^"]+)"/);
  if (!dd) {
    throw new Error("guard regex did not match #about-version in index.html; update the extractor (failing, not skipping)");
  }
  if (!fb) {
    throw new Error("guard regex did not match `let appInfo = { version: ...` in index.html; update the extractor (failing, not skipping)");
  }
  const staticVersion = dd[1].trim();
  const fallbackVersion = fb[1];
  if (staticVersion !== expectedVersion) {
    throw new Error(`static <dd id="about-version"> is ${staticVersion}, crate is ${expectedVersion}`);
  }
  if (fallbackVersion !== expectedVersion) {
    throw new Error(`appInfo fallback version is ${fallbackVersion}, crate is ${expectedVersion}`);
  }
});

await check("editor is populated and syntax highlighted", async () => {
  const len = await evalJs("document.getElementById('src').value.length");
  if (!(len > 50)) throw new Error(`editor too short: ${len}`);
  const highlighted = await evalJs("document.querySelectorAll('#highlight .tok-keyword, #highlight .tok-function').length");
  if (!(highlighted > 3)) throw new Error(`no syntax tokens: ${highlighted}`);
});

await check("console shows the startup banner", async () => {
  const text = await evalJs("document.getElementById('console').textContent");
  if (!text.includes("TensorLab desktop")) throw new Error(text);
});

await check("About dialog shows version, kernel and license", async () => {
  await waitFor(`document.getElementById('app-version').textContent === 'v${expectedVersion}'`, "header version");
  await evalJs("document.getElementById('about-btn').click()");
  await waitFor("document.getElementById('about-overlay').hidden === false", "about open");
  const version = await evalJs("document.getElementById('about-version').textContent");
  if (version !== expectedVersion) throw new Error(`version: ${version}, expected (crate): ${expectedVersion}`);
  const text = await evalJs("document.getElementById('about-dialog').textContent");
  for (const want of ["TensorLab", "Version", "RunMat 0.6.2", "MATLAB R2026a", "MIT"]) {
    if (!text.includes(want)) throw new Error(`missing "${want}": ${text}`);
  }
  // 版本值必须与下方 RunMat 版本值左对齐（同一 grid 值列）
  const aligned = await evalJs(`(() => {
    const a = document.getElementById('about-version').getBoundingClientRect().left;
    const b = document.getElementById('about-kernel').getBoundingClientRect().left;
    return Math.abs(a - b) < 0.5;
  })()`);
  if (!aligned) throw new Error("version value is not left-aligned with kernel value");
  await evalJs("document.getElementById('about-close').click()");
  await waitFor("document.getElementById('about-overlay').hidden === true", "about closed");
  await evalJs("document.dispatchEvent(new KeyboardEvent('keydown', { key: 'F1', bubbles: true }))");
  await waitFor("document.getElementById('about-overlay').hidden === false", "F1 opens about");
  await evalJs("document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }))");
  await waitFor("document.getElementById('about-overlay').hidden === true", "Escape closes about");
});

await check("Run renders console output, workspace table and SVG figure", async () => {
  await evalJs("document.getElementById('run-btn').click()");
  await waitFor("document.querySelectorAll('#vars table tr').length >= 3", "vars rows");
  await waitFor("document.querySelector('#figures svg polyline') !== null", "figure polyline");
  const out = await evalJs("document.getElementById('console').textContent");
  if (!out.includes("plotting")) throw new Error(`missing output: ${out}`);
  const rows = await evalJs("document.querySelectorAll('#vars table tr').length");
  if (rows !== 3) throw new Error(`expected header + 2 vars, got ${rows}`);
  const ticks = await evalJs("document.querySelectorAll('#figures svg text').length");
  if (ticks < 5) throw new Error(`figure has too few labels: ${ticks}`);
  const status = await evalJs("document.getElementById('status').textContent");
  if (!status.includes("JIT")) throw new Error(`status: ${status}`);
});

// 结构级断言：fixture 是真实导出形态的 FigureScene（fixtures/figure_scene.json），
// 因此这里校验的是「渲染器对真实 IPC 载荷」而非手写假 scene。
await check("figure payload keeps the real exported envelope", async () => {
  const scene = await evalJs(
    "(() => { const s = window.__TL_FIGURE_SCENE__; return s ? {kind: s.kind, schemaVersion: s.schemaVersion, innerSchema: s.figure && s.figure.schemaVersion, rows: s.figure.layout.axesRows, cols: s.figure.layout.axesCols, kinds: s.figure.plots.map(p => p.kind), plots: s.figure.plots.length} : null; })()",
  );
  if (!scene) throw new Error("UI did not receive __TL_FIGURE_SCENE__");
  if (scene.kind !== "figure-scene") throw new Error(`envelope kind: ${scene.kind}`);
  if (scene.schemaVersion !== 1) throw new Error(`outer schemaVersion: ${scene.schemaVersion}`);
  if (scene.innerSchema !== 4) throw new Error(`figure.schemaVersion: ${scene.innerSchema}`);
  if (scene.rows !== 2 || scene.cols !== 3) throw new Error(`layout: ${scene.rows}x${scene.cols}`);
  if (scene.plots !== 6) throw new Error(`plots: ${scene.plots}`);
  const want = ["line", "stairs", "scatter", "bar", "stem", "area"];
  if (JSON.stringify(scene.kinds) !== JSON.stringify(want)) {
    throw new Error(`kinds: ${JSON.stringify(scene.kinds)}`);
  }
});

await check("figure SVG renders line/stairs/scatter/bar/stem/area from that scene", async () => {
  const f = await evalJs(`(() => {
    const num = (s) => Number(s);
    const svg = document.querySelector('#figures svg');
    const gs = [...document.querySelectorAll('#figures svg > g')];
    const barRects = [...gs[3].querySelectorAll('rect')].slice(1).map((r) => num(r.getAttribute('height')));
    const stairsD = gs[1].querySelector('path') ? gs[1].querySelector('path').getAttribute('d') : "";
    const areaPath = gs[5].querySelector('path');
    return {
      viewBox: svg.getAttribute('viewBox'),
      groups: gs.length,
      titles: [...svg.querySelectorAll('text')].map((t) => t.textContent),
      textCount: svg.querySelectorAll('text').length,
      linePolylines: gs[0].querySelectorAll('polyline').length,
      linePoints: gs[0].querySelector('polyline') ? gs[0].querySelector('polyline').getAttribute('points').trim().split(/\\s+/).length : 0,
      stairsPath: gs[1].querySelectorAll('path').length,
      stairsL: (stairsD.match(/L/g) || []).length,
      scatterDots: gs[2].querySelectorAll('circle').length,
      barRects: barRects.length,
      barHeights: barRects,
      stemLines: gs[4].querySelectorAll('line').length,
      stemDots: gs[4].querySelectorAll('circle').length,
      areaPath: gs[5].querySelectorAll('path').length,
      areaFillOpacity: areaPath ? areaPath.getAttribute('fill-opacity') : null,
      areaPolyline: gs[5].querySelectorAll('polyline').length,
    };
  })()`);

  // 布局：2 行 × 3 列，每格 400×250 + GAP 10 → W=3*400+4*10, H=2*250+3*10
  if (f.viewBox !== "0 0 1240 530") throw new Error(`viewBox: ${f.viewBox}`);
  if (f.groups !== 6) throw new Error(`expected 6 axes groups, got ${f.groups}`);
  for (const label of ["line", "stairs", "scatter", "bar", "stem", "area"]) {
    if (!f.titles.includes(label)) throw new Error(`missing axes title: ${label}`);
  }
  if (f.textCount < 80) throw new Error(`too few SVG text nodes: ${f.textCount}`);

  // line：5 点折线
  if (f.linePolylines !== 1) throw new Error(`line polylines: ${f.linePolylines}`);
  if (f.linePoints !== 5) throw new Error(`line points: ${f.linePoints}`);
  // stairs：4 点阶梯 → 3 段 × 2 个 L = 6 个 L 指令
  if (f.stairsPath !== 1) throw new Error(`stairs path: ${f.stairsPath}`);
  if (f.stairsL !== 6) throw new Error(`stairs L commands: ${f.stairsL}`);
  // scatter：4 个圆点
  if (f.scatterDots !== 4) throw new Error(`scatter dots: ${f.scatterDots}`);
  // bar：4 根柱（外加 1 个坐标区背景 rect），且柱高与 values=[3,5,2,7] 同序
  if (f.barRects !== 4) throw new Error(`bar rects: ${f.barRects}`);
  if (!(f.barHeights[3] > f.barHeights[1] && f.barHeights[1] > f.barHeights[0] && f.barHeights[0] > f.barHeights[2])) {
    throw new Error(`bar heights not ordered by values: ${f.barHeights.join(",")}`);
  }
  // stem：4 条杆 + 4 个点
  if (f.stemLines !== 4) throw new Error(`stem lines: ${f.stemLines}`);
  if (f.stemDots !== 4) throw new Error(`stem dots: ${f.stemDots}`);
  // area：1 个填充多边形 + 1 条轮廓
  if (f.areaPath !== 1 || f.areaPolyline !== 1) throw new Error(`area path/polyline: ${f.areaPath}/${f.areaPolyline}`);
  if (f.areaFillOpacity !== "0.35") throw new Error(`area fill-opacity: ${f.areaFillOpacity}`);
});

// 结构级断言（可视化诚实性收口，2026-12-06）：error_bar 必须画真实误差棒，
// 不能退化为普通折线；断言到 SVG 图元（线段数、端点、caps）而非「截图看着对」。
await check("figure renders real error bars from the kernel error_bar payload", async () => {
  await evalJs(`(() => { document.getElementById('src').value = 'errhist()'; return true; })()`);
  await evalJs("document.getElementById('run-btn').click()");
  await waitFor("document.querySelector('#figures svg') !== null", "errhist figure svg");
  const e = await evalJs(`(() => {
    const svg = document.querySelector('#figures svg');
    const g = svg.querySelectorAll('g')[0];
    // 只统计误差棒自身的线段（mcp_plot 真实导出默认 gridEnabled=true，网格线也在同组内）
    const lines = [...g.querySelectorAll('line')]
      .filter((l) => l.getAttribute('stroke') === 'rgba(0,102,204,1)')
      .map((l) => ({
        x1: +l.getAttribute('x1'), x2: +l.getAttribute('x2'),
        y1: +l.getAttribute('y1'), y2: +l.getAttribute('y2'),
      }));
    return {
      viewBox: svg.getAttribute('viewBox'),
      groups: svg.querySelectorAll('g').length,
      title: [...g.querySelectorAll('text')].some((t) => t.textContent === 'Error Bars'),
      groupText: g.textContent,
      lines,
      circles: g.querySelectorAll('circle').length,
    };
  })()`);
  if (e.viewBox !== "0 0 1240 270") throw new Error(`viewBox: ${e.viewBox}`);
  if (e.groups !== 3) throw new Error(`expected 3 axes groups, got ${e.groups}`);
  if (!e.title) throw new Error(`errorbar axes title missing (group text: ${JSON.stringify(e.groupText)})`);
  if (e.circles !== 0) throw new Error(`unexpected markers (payload has marker_style=null): ${e.circles}`);
  const vertical = e.lines.filter((l) => Math.abs(l.x1 - l.x2) < 0.01);
  const caps = e.lines.filter((l) => Math.abs(l.y1 - l.y2) < 0.01);
  // 4 个点 × （1 条竖线 + 2 条 cap）= 12 条线段；误差棒不是普通折线（普通折线是 polyline，不是 line）
  if (e.lines.length !== 12) throw new Error(`expected 12 error-bar segments (4 points x 3), got ${e.lines.length}`);
  if (vertical.length !== 4) throw new Error(`expected 4 vertical stems, got ${vertical.length}`);
  if (caps.length !== 8) throw new Error(`expected 8 caps, got ${caps.length}`);
  // 竖线按 x 升序 = 数据点 i=0..3；y 像素越小越靠上。
  vertical.sort((a, b) => a.x1 - b.x1);
  // 每根竖线的上端/下端必须与 caps 的 y 重合（cap 画在 y±err 两端，不能悬空）
  const capYs = caps.map((c) => c.y1.toFixed(2));
  for (const v of vertical) {
    for (const y of [v.y1, v.y2]) {
      if (!capYs.includes(y.toFixed(2))) {
        throw new Error(`cap missing at stem endpoint y=${y} (caps at ${capYs.join(",")})`);
      }
    }
  }
  // 不对称误差方向必须生效：err_low 全 0.5 → i=0 的下界最低（像素 y 最大）；
  // err_high 最大 1.0 且 y=5 → i=3 的上界最高（像素 y 最小）。
  const lowest = vertical.reduce((a, b) => (Math.max(a.y1, a.y2) > Math.max(b.y1, b.y2) ? a : b));
  const highest = vertical.reduce((a, b) => (Math.min(a.y1, a.y2) < Math.min(b.y1, b.y2) ? a : b));
  if (Math.abs(lowest.x1 - vertical[0].x1) > 0.01) throw new Error(`err_low not applied: lowest stem at x=${lowest.x1}`);
  if (Math.abs(highest.x1 - vertical[3].x1) > 0.01) throw new Error(`err_high not applied: highest stem at x=${highest.x1}`);
  // caps 是真线段（有长度），不是零长度点
  if (caps.some((c) => Math.abs(c.x1 - c.x2) < 0.5)) throw new Error("cap width collapsed to zero");
});

// 结构级断言（可视化诚实性收口，2026-12-06）：直方图必须按 bin 边界定位/定宽，
// x 刻度必须是 bin 边界值；3D（surface）必须显式降级文案而不是静默丢弃。
await check("histogram follows bin edges and 3D kinds degrade explicitly", async () => {
  const h = await evalJs(`(() => {
    const svg = document.querySelector('#figures svg');
    const gs = svg.querySelectorAll('g');
    const histG = gs[1], surfG = gs[2];
    const rects = [...histG.querySelectorAll('rect')].slice(1).map((r) => ({
      x: +r.getAttribute('x'), w: +r.getAttribute('width'), h: +r.getAttribute('height'),
    }));
    const xTicks = [...histG.querySelectorAll('text')]
      .filter((t) => t.getAttribute('y') === '232')
      .map((t) => t.textContent);
    return {
      barCount: rects.length,
      rects,
      xTicks,
      surfText: surfG.textContent,
    };
  })()`);
  // 4 个 bin（edges=0,1,3,4,5 → 4 个 bin，counts=[1,5,1,1]）
  if (h.barCount !== 4) throw new Error(`expected 4 histogram bars, got ${h.barCount}`);
  // x 刻度 = bin 边界 0,1,3,4,5（按索引画柱时这里会是 0,0.6,1.2,… 的等距数值）
  if (JSON.stringify(h.xTicks) !== JSON.stringify(["0", "1", "3", "4", "5"])) {
    throw new Error(`x ticks are not bin edges: ${JSON.stringify(h.xTicks)}`);
  }
  // 柱宽 ∝ bin 宽：edges 宽 [1,2,1,1] → 宽度比 [1,2,1,1]
  const w0 = h.rects[0].w;
  const wantW = [1, 2, 1, 1].map((k) => k * w0);
  h.rects.forEach((r, i) => {
    if (Math.abs(r.w - wantW[i]) > 0.05) {
      throw new Error(`bar ${i} width ${r.w} != bin width ratio (expected ${wantW[i]})`);
    }
  });
  // 柱高 ∝ counts：counts=[1,5,1,1]
  const h0 = h.rects[0].h;
  const wantH = [1, 5, 1, 1].map((k) => k * h0);
  h.rects.forEach((r, i) => {
    if (Math.abs(r.h - wantH[i]) > 0.5) {
      throw new Error(`bar ${i} height ${r.h} != count ratio (expected ${wantH[i]}); all heights=${h.rects.map((x) => x.h).join(",")}; widths=${h.rects.map((x) => x.w).join(",")}`);
    }
  });
  // 柱间距按 bin 中心：第一个柱中心应落在第一个 bin 中心，最后一个柱右缘贴近 xmax
  if (!(h.rects[0].x > 0)) throw new Error(`first bar starts outside axes: ${h.rects[0].x}`);
  if (!h.surfText.includes("not rendered") || !h.surfText.includes("surface")) {
    throw new Error(`3D/surface degradation text missing: ${JSON.stringify(h.surfText)}`);
  }
});

// 端到端证据：用内核真机导出的 original 载荷（tl-mcp-server `plot` 工具快照）回放，
// 断言渲染器吃的是真实 export_figure_scene 字段（含 legendEntries/axesStyle 等额外字段不应干扰）。
await check("kernel-exported error_bar / histogram / surface scenes render from the raw payload", async () => {
  await evalJs(`(() => { document.getElementById('src').value = 'mcpreal()'; return true; })()`);
  await evalJs("document.getElementById('run-btn').click()");
  await waitFor("document.querySelectorAll('#figures .fig-card svg').length === 3", "3 real figure cards");
  const cards = await evalJs(`(() => {
    return [...document.querySelectorAll('#figures .fig-card')].map((c) => {
      const svg = c.querySelector('svg');
      const g = svg.querySelector('g');
      const lines = [...g.querySelectorAll('line')].filter((l) => l.getAttribute('stroke') === 'rgba(0,102,204,1)').length;
      const rects = [...g.querySelectorAll('rect')].slice(1).map((x) => ({ w: +x.getAttribute('width'), h: +x.getAttribute('height') }));
      const xTicks = [...g.querySelectorAll('text')].filter((t) => t.getAttribute('y') === '232').map((t) => t.textContent);
      return { viewBox: svg.getAttribute('viewBox'), text: g.textContent, lines, rects, xTicks };
    });
  })()`);
  if (cards.length !== 3) throw new Error(`expected 3 figure cards, got ${cards.length}`);
  cards.forEach((c) => {
    if (c.viewBox !== "0 0 420 270") throw new Error(`1x1 figure viewBox: ${c.viewBox}`);
  });
  const eb = cards.find((c) => c.text.includes("Error Bars"));
  const hist = cards.find((c) => c.text.includes("Histogram"));
  const surf = cards.find((c) => c.text.includes("Surface Plot"));
  if (!eb || !hist || !surf) throw new Error(`missing titles: ${cards.map((c) => c.text.slice(0, 40)).join(" | ")}`);
  if (eb.lines !== 12) throw new Error(`kernel error_bar payload should yield 12 stroke segments, got ${eb.lines}`);
  if (JSON.stringify(hist.xTicks) !== JSON.stringify(["0", "1", "3", "4", "5"])) {
    throw new Error(`kernel histogram ticks: ${JSON.stringify(hist.xTicks)}`);
  }
  if (hist.rects.length !== 4) throw new Error(`kernel histogram bars: ${hist.rects.length}`);
  const hw0 = hist.rects[0].w, hh0 = hist.rects[0].h;
  hist.rects.forEach((r, i) => {
    const wantW = [1, 2, 1, 1][i] * hw0;
    const wantH = [1, 5, 1, 1][i] * hh0;
    if (Math.abs(r.w - wantW) > 0.05) throw new Error(`kernel hist bar ${i} width ${r.w} != ${wantW}`);
    if (Math.abs(r.h - wantH) > 0.5) throw new Error(`kernel hist bar ${i} height ${r.h} != ${wantH}`);
  });
  if (!surf.text.includes("not rendered") || !surf.text.includes("surface")) {
    throw new Error(`kernel surface must degrade explicitly: ${JSON.stringify(surf.text)}`);
  }
});

await check("console REPL submits a host command and refreshes variables", async () => {
  const before = await evalJs("window.__TL_CALLS__.length");
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'vars';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor(`window.__TL_CALLS__.length > ${before}`, "invoke call");
  const last = await evalJs("JSON.stringify(window.__TL_CALLS__[window.__TL_CALLS__.length - 1])");
  if (!last.includes('"source":"vars"')) throw new Error(last);
  const out = await evalJs("document.getElementById('console').textContent");
  if (!out.includes("A =")) throw new Error("vars output not rendered");
});

await check("console history recalls the previous command", async () => {
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowUp', bubbles: true }));
    return true;
  })()`);
  const v = await evalJs("document.getElementById('console-input').value");
  if (v !== "vars") throw new Error(`history value: ${v}`);
});

await check("runtime errors are rendered with the error style", async () => {
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'boom';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor("document.querySelector('#console .err') !== null", "error line");
  const text = await evalJs("document.querySelector('#console .err').textContent");
  if (!text.includes("boom!")) throw new Error(text);
});

// Command Window 右键菜单：复制选中行（对齐 MATLAB Command Window）
await check("console context menu copies the selected text", async () => {
  const prepared = await evalJs(`(() => {
    const host = document.getElementById('console');
    const first = host.querySelector('div');
    if (!first) return false;
    window.__COPY_TARGET__ = first.textContent;
    window.__COPIED__ = null;
    const range = document.createRange();
    range.selectNodeContents(first);
    const sel = window.getSelection();
    sel.removeAllRanges();
    sel.addRange(range);
    try {
      Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: async (t) => { window.__COPIED__ = t; } } });
    } catch (e) { /* 老浏览器走 execCommand 兜底 */ }
    document.execCommand = (cmd) => {
      if (cmd !== 'copy') return false;
      const a = document.activeElement;
      window.__COPIED__ = a && 'value' in a ? a.value : window.getSelection().toString();
      return true;
    };
    host.dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, clientX: 140, clientY: 160 }));
    return true;
  })()`);
  if (!prepared) throw new Error("console has no text to select");

  const state = await evalJs(`(() => {
    const menu = document.getElementById('console-menu');
    return {
      hidden: menu.hidden,
      copyDisabled: menu.querySelector('[data-action=copy]').disabled,
      items: menu.querySelectorAll('button[data-action]').length,
    };
  })()`);
  if (state.hidden) throw new Error("context menu did not open");
  if (state.items !== 4) throw new Error(`expected 4 menu items, got ${state.items}`);
  if (state.copyDisabled) throw new Error("Copy is disabled despite a selection");

  await evalJs(`document.querySelector('#console-menu [data-action=copy]').click()`);
  await waitFor("window.__COPIED__ !== null", "clipboard write");
  const copied = await evalJs("window.__COPIED__");
  const expected = await evalJs("window.__COPY_TARGET__");
  if (copied !== expected) throw new Error(`copied ${JSON.stringify(copied)} != ${JSON.stringify(expected)}`);
  const hidden = await evalJs("document.getElementById('console-menu').hidden");
  if (!hidden) throw new Error("menu did not close after Copy");
});

await check("Ctrl+L clears the Command Window", async () => {
  const before = await evalJs("document.getElementById('console').children.length");
  if (before === 0) throw new Error("console is already empty");
  await evalJs("document.dispatchEvent(new KeyboardEvent('keydown', { key: 'l', ctrlKey: true, bubbles: true }))");
  await waitFor("document.getElementById('console').children.length === 0", "Ctrl+L clear");
});

await check("clearConsole event empties the console", async () => {
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'vars';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor("document.getElementById('console').children.length > 0", "console seeded");
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'clear';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor("document.getElementById('console').children.length === 0", "console cleared");
});

// MATLAB R2026a-paradigm shell: 4 ribbon tabs, light default, theme + docking.
await check("ribbon exposes four tabs with HOME active and light theme", async () => {
  const tabs = await evalJs("Array.from(document.querySelectorAll('#ribbonTabs .rtab')).map(t => t.textContent)");
  if (tabs.join(",") !== "HOME,EDITOR,VIEW,HELP") throw new Error(`tabs: ${tabs.join(",")}`);
  const active = await evalJs("document.querySelector('#ribbonTabs .rtab.active').textContent");
  if (active !== "HOME") throw new Error(`active tab: ${active}`);
  const theme = await evalJs("document.documentElement.getAttribute('data-theme')");
  if (theme !== "light") throw new Error(`default theme: ${theme}`);
  const groups = await evalJs("document.querySelectorAll('#ribbonBody .rgroup').length");
  if (groups !== 4) throw new Error(`HOME groups: ${groups}`);
});

await check("ribbon tab switch re-renders groups and keeps Run wired", async () => {
  await evalJs(`Array.from(document.querySelectorAll('#ribbonTabs .rtab')).find(t => t.textContent === 'VIEW').click()`);
  const labels = await evalJs("Array.from(document.querySelectorAll('#ribbonBody .rgroup-label')).map(n => n.textContent)");
  if (labels.join(",") !== "PANELS,APPEARANCE,LAYOUT") throw new Error(`VIEW groups: ${labels.join(",")}`);
  await evalJs("document.querySelector('#ribbonBody [data-act=themeDark]').click()");
  if (await evalJs("document.documentElement.getAttribute('data-theme')") !== "dark") throw new Error("dark theme not applied");
  await evalJs(`Array.from(document.querySelectorAll('#ribbonTabs .rtab')).find(t => t.textContent === 'HOME').click()`);
  await evalJs("document.querySelector('#ribbonBody [data-act=themeLight]').click()");
  if (await evalJs("document.documentElement.getAttribute('data-theme')") !== "light") throw new Error("light theme not restored");
  const run = await evalJs("document.getElementById('run-btn') !== null && !document.getElementById('run-btn').disabled");
  if (!run) throw new Error("Run button is missing or disabled after tab switch");
});

await check("preferences dialog applies the theme and lists settings pages", async () => {
  await evalJs("document.dispatchEvent(new KeyboardEvent('keydown', { key: ',', ctrlKey: true, bubbles: true }))");
  await waitFor("document.getElementById('pref-overlay').hidden === false", "preferences open");
  const pages = await evalJs("Array.from(document.querySelectorAll('#pref-nav button')).map(b => b.textContent)");
  if (pages.join(",") !== "Appearance,Editor,Workspace,About TensorLab") throw new Error(`pages: ${pages.join(",")}`);
  await evalJs(`(() => {
    const r = document.querySelector('input[name=pref-theme][value=dark]');
    r.checked = true;
    r.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  })()`);
  if (await evalJs("document.documentElement.getAttribute('data-theme')") !== "dark") throw new Error("preferences did not switch theme");
  await evalJs(`(() => {
    const r = document.querySelector('input[name=pref-theme][value=light]');
    r.checked = true;
    r.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  })()`);
  await evalJs("document.getElementById('pref-done').click()");
  await waitFor("document.getElementById('pref-overlay').hidden === true", "preferences closed");
});

await check("panel collapse and layout reset work", async () => {
  await evalJs("document.querySelector('#panelVars .panel-head').dispatchEvent(new MouseEvent('dblclick', { bubbles: true }))");
  const collapsed = await evalJs("document.getElementById('panelVars').classList.contains('collapsed')");
  if (!collapsed) throw new Error("double-click did not collapse the Workspace panel");
  await evalJs(`document.dispatchEvent(new KeyboardEvent('keydown', { key: ',', ctrlKey: true, bubbles: true }))`);
  await waitFor("document.getElementById('pref-overlay').hidden === false", "preferences open");
  await evalJs(`Array.from(document.querySelectorAll('#pref-nav button')).find(b => b.textContent === 'Workspace').click()`);
  await evalJs("document.getElementById('pref-reset-layout').click()");
  const expanded = await evalJs("!document.getElementById('panelVars').classList.contains('collapsed')");
  if (!expanded) throw new Error("reset layout did not expand the Workspace panel");
  const order = await evalJs("Array.from(document.getElementById('colCenter').children).map(n => n.id).join(',')");
  if (order !== "panelEditor,hsplit,panelConsole") throw new Error(`center order: ${order}`);
  await evalJs("document.getElementById('pref-done').click()");
});

// ---- debugger: breakpoints / pause event / resume / db* commands ----
await check("gutter click toggles a breakpoint and syncs to the backend", async () => {
  await evalJs(`(() => {
    const src = document.getElementById('src');
    if (src.value.split("\\n").length < 4) {
      src.value = "a = 1;\\nb = 2;\\nc = 3;\\nd = a + b + c;";
      src.dispatchEvent(new Event('input', { bubbles: true }));
    }
    return true;
  })()`);
  await evalJs(`(() => {
    const d = document.getElementById('gutter-inner').children[2];
    const r = d.getBoundingClientRect();
    document.getElementById('gutter').dispatchEvent(new MouseEvent('click', { clientX: r.left + 5, clientY: r.top + 10, bubbles: true }));
    return true;
  })()`);
  const marked = await evalJs("document.getElementById('gutter-inner').children[2].classList.contains('bp')");
  if (!marked) throw new Error("gutter line 3 has no breakpoint dot");
  const last = await evalJs(`(() => {
    const calls = window.__TL_CALLS__.filter(c => c.cmd === 'debug_set_breakpoints');
    return JSON.stringify(calls[calls.length - 1].args.lines);
  })()`);
  if (last !== "[3]") throw new Error(`debug_set_breakpoints payload: ${last}`);
  await evalJs(`(() => {
    const d = document.getElementById('gutter-inner').children[2];
    const r = d.getBoundingClientRect();
    document.getElementById('gutter').dispatchEvent(new MouseEvent('click', { clientX: r.left + 5, clientY: r.top + 10, bubbles: true }));
    return true;
  })()`);
  const removed = await evalJs("!document.getElementById('gutter-inner').children[2].classList.contains('bp')");
  if (!removed) throw new Error("second gutter click did not clear the breakpoint");
});

await check("debug-paused event highlights the line and enables debug controls", async () => {
  await evalJs("window.__TL_EMIT__('debug-paused', 3)");
  const hl = await evalJs(`(() => {
    const el = document.getElementById('dbg-line-hl');
    return el.style.display !== 'none' && el.style.top !== '';
  })()`);
  if (!hl) throw new Error("debug line highlight not shown");
  const cur = await evalJs("document.getElementById('gutter-inner').children[2].classList.contains('cur')");
  if (!cur) throw new Error("gutter has no current-line arrow");
  const btns = await evalJs(`(() => {
    const c = document.getElementById('continue-btn'), s = document.getElementById('step-btn'), r = document.getElementById('run-btn');
    return !c.disabled && !s.disabled && r.disabled;
  })()`);
  if (!btns) throw new Error("pause state did not enable Continue/Step and disable Run");
  const status = await evalJs("document.getElementById('status').textContent");
  if (!status.includes("paused")) throw new Error(`status: ${status}`);
});

// 调试 UI 的兜底通道：轮询 debug_state 必须能发现暂停（事件通道失败时不至于"死机"），
// Stop 必须无条件走后端 stop（后端负责在暂停时转 dbquit）。
await check("debug state polling surfaces a pause and Stop recovers it", async () => {
  await evalJs("setDebugLine(null); setPausedUi(false); window.__TL_PAUSED__ = null;");
  await evalJs("startDebugPoll()");
  await evalJs("window.__TL_PAUSED__ = 4");
  await waitFor("document.getElementById('dbg-line-hl').style.display !== 'none'", "poll detects pause");
  await waitFor("!document.getElementById('step-btn').disabled", "poll enables Step");
  const cur = await evalJs("document.getElementById('gutter-inner').children[3].classList.contains('cur')");
  if (!cur) throw new Error("poll did not mark the current line in the gutter");
  await evalJs("document.getElementById('step-btn').click()");
  await waitFor(
    "(() => { const c = window.__TL_CALLS__.filter(x => x.cmd === 'debug_resume'); return c.length > 0 && c[c.length - 1].args.mode === 'step'; })()",
    "step resume call",
  );
  await evalJs("window.__TL_PAUSED__ = null; stop()");
  await waitFor(`window.__TL_CALLS__.some(c => c.cmd === 'stop')`, "stop command sent");
  await waitFor("document.getElementById('dbg-line-hl').style.display === 'none'", "highlight cleared on stop");
  const btns = await evalJs(`(() => {
    const c = document.getElementById('continue-btn'), s = document.getElementById('step-btn');
    return c.disabled && s.disabled;
  })()`);
  if (!btns) throw new Error("Continue/Step still enabled after stop");
  await evalJs("stopDebugPoll()");
});

await check("console db commands manage breakpoints without touching the engine", async () => {
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'dbstop 2';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor("document.getElementById('gutter-inner').children[1].classList.contains('bp')", "dbstop 2 marks gutter");
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'dbcont';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor(`window.__TL_CALLS__.some(c => c.cmd === 'run' && c.args.source === 'dbcont') === false`, "dbcont must not run as m-code");
  const warned = await evalJs(`Array.from(document.querySelectorAll('#console .warn')).some(n => n.textContent.includes('not paused'))`);
  if (!warned) throw new Error("dbcont while not paused should warn");
  await evalJs(`(() => {
    const el = document.getElementById('console-input');
    el.value = 'dbclear all';
    el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    return true;
  })()`);
  await waitFor("!document.getElementById('gutter-inner').children[1].classList.contains('bp')", "dbclear all removes breakpoints");
});

// ---------------------------------------------------------------- teardown
browser.kill();
server.close();
try {
  rmSync(profile, { recursive: true, force: true });
} catch {
  /* Windows may still hold the profile briefly */
}

console.log(`\n${passed} passed, ${failures.length} failed`);
if (failures.length) {
  for (const f of failures) console.log(`  - ${f}`);
  process.exit(1);
}
process.exit(0);
