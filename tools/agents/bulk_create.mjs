#!/usr/bin/env node
// 按 docs/parity-base-matlab.md 的未实现清单批量建任务（幂等）。
//
// 用法：
//   node tools/agents/bulk_create.mjs --phase p0          # 只建 p0 批次
//   node tools/agents/bulk_create.mjs --phase p1 --dry    # 只打印将建的任务
//
// 设计：
// - 批次定义在 tools/agents/plans/parity-batches.json（group → 函数清单）；
// - 每个 group 按 chunk 切成 p<phase>-<group>-<k>，一个 group 对应一个模块目录
//   toolbox/ml-<group>/（模块内串行、跨模块并行）；
// - 只建任务、不派发：派发由 runtime 的「看板驱动」完成（依赖满足即自动投递）。
import { spawn } from "node:child_process";
import { readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { createInterface } from "node:readline";

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(HERE, "..", "..");
const PLAN = join(HERE, "plans", "parity-batches.json");

const args = process.argv.slice(2);
const getArg = (n, d = null) => {
  const i = args.indexOf(n);
  return i >= 0 ? args[i + 1] : d;
};
const phase = getArg("--phase", "p0");
const dry = args.includes("--dry");

const plan = JSON.parse(readFileSync(PLAN, "utf8"));
const chunkSize = Number(plan.chunk || 12);
const groups = plan[phase];
if (!groups) {
  console.error(`未知阶段：${phase}（可选：${Object.keys(plan).filter((k) => Array.isArray(plan[k])).join(" / ")}）`);
  process.exit(1);
}

/** 拆批：一个 group 的函数按 chunk 切分 */
const batches = [];
for (const g of groups) {
  for (let i = 0; i < g.functions.length; i += chunkSize) {
    const fns = g.functions.slice(i, i + chunkSize);
    batches.push({
      id: `${phase}-${g.group}-${i / chunkSize + 1}`,
      group: g.group,
      module: `toolbox/ml-${g.group}`,
      functions: fns,
    });
  }
}

if (dry) {
  for (const b of batches) console.log(`${b.id}\t${b.functions.length}\t${b.functions.join(",")}`);
  console.log(`total batches=${batches.length} functions=${batches.reduce((n, b) => n + b.functions.length, 0)}`);
  process.exit(0);
}

class Client {
  constructor(script) {
    this.proc = spawn(process.execPath, [script], { stdio: ["pipe", "pipe", "pipe"], env: process.env });
    this.pending = new Map();
    this.id = 0;
    createInterface({ input: this.proc.stdout }).on("line", (line) => {
      if (!line.trim()) return;
      let msg;
      try {
        msg = JSON.parse(line);
      } catch {
        return;
      }
      const p = this.pending.get(msg.id);
      if (!p) return;
      this.pending.delete(msg.id);
      msg.error ? p.reject(new Error(msg.error.message)) : p.resolve(msg.result);
    });
    createInterface({ input: this.proc.stderr }).on("line", () => {});
  }
  request(method, params = {}) {
    const id = ++this.id;
    this.proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      setTimeout(() => {
        if (this.pending.delete(id)) reject(new Error(`timeout: ${method}`));
      }, 120_000);
    });
  }
  async init() {
    await this.request("initialize", {
      protocolVersion: "2024-11-05",
      capabilities: {},
      clientInfo: { name: "bulk-create", version: "0" },
    });
    this.proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
    return this;
  }
  async tool(name, a = {}) {
    const r = await this.request("tools/call", { name, arguments: a });
    const text = r.content?.[0]?.text ?? "";
    if (r.isError) throw new Error(text);
    return JSON.parse(text);
  }
}

/** 单个批次的完整独立规格（冻结，随任务下发） */
function specFor(b) {
  const list = b.functions.map((f) => `\`${f}\``).join("、");
  return [
    `# 任务 ${b.id}：实现 MATLAB 基础函数 ${b.functions.length} 个（${b.group}）`,
    "",
    "## 0. 唯一目标",
    `在本模块目录 \`${b.module}/\` 下实现下列基础 MATLAB 函数，使 TensorLab 与 MATLAB R2026a 语义一致：`,
    list,
    "",
    "这些函数在 `docs/parity-base-matlab.md` 中当前判定为「未实现」（该文档是唯一事实源，禁止改它的判定口径）。",
    "",
    "## 1. 交付物",
    `1. \`${b.module}/<fn>.m\`：每个函数一个文件；函数名 = 文件名（小写敏感，按清单原样）。`,
    `2. \`tests/toolbox_cases/${b.group}.json\`：白盒用例，**每个函数 3 正常 + 2 临界 + 2 异常**，格式严格照抄 \`tests/toolbox_cases/signal.json\`。`,
    "3. `RUN_REPORT.md`：改动文件 SHA-256、每个函数的算法出处（教科书/公开论文）、与 MATLAB 的对比数字、遗留问题。",
    "",
    "## 2. 实现要求",
    "- 语义对齐 MATLAB R2026a：1-based 索引、隐式广播、列主序、空输入/标量/行向量边界行为一致。",
    "- 错误必须走 MATLAB 风格英文消息 + 标识符（例：`error('fn:invalidSize', 'Size must be a positive integer')`），禁止 panic。",
    "- 禁止假实现：不得只抛 `not supported`、不得返回常量、不得只满足用例里的那几组输入。",
    "- 不得引入外部依赖（纯 m 文件）。可复用仓库已有函数（先 `find toolbox -name '*.m'` 查一遍，避免重复造）。",
    "- 禁止修改 RunMat 内核提供的内置函数（kernel 已实现的不要重写）。",
    "",
    "## 3. 目录与 K13/K14 红线（必须遵守）",
    "- 只在本模块目录内新增文件，**禁止**往 `toolbox/signal/`、`toolbox/stats/`、`toolbox/control/`、`toolbox/image/`、`toolbox/optimization/` 等已有目录加文件（K14：会污染同目录旧函数）。",
    "- 若发现同目录函数互相串味（兄弟函数报 `Not enough input arguments` 或静默错值），说明触发 K13（同目录语义函数 ≥3 会错位）：立即改为**每函数独立目录** `toolbox/ml_${b.group}_<fn>/<fn>.m`，并在 RUN_REPORT.md 记录实测证据。",
    "",
    "## 4. 自验（必须真跑并贴输出）",
    "沙箱根目录（PowerShell）：",
    "```",
    `$env:TL_TOOLBOX_DIR = (Get-Location).Path + '\\toolbox'`,
    `node tests\\toolbox_compare.mjs --category ${b.group} --tensorlab 'F:\\软件开发\\TensorLab\\target\\debug\\tensorlab.exe'`,
    "```",
    `要求：汇总行 FAIL = 0；本批 ${b.functions.length} 个函数全部有 PASS 用例；异常用例必须真的报错。`,
    "额外必须跑一遍内核 K13 canary（在沙箱内 cwd 跑，允许编译一次）：",
    "```",
    "cargo test -p tl-kernel --test k13_isolation_canary",
    "```",
    "",
    "## 5. 验收判据（编排层硬校验，非 LLM 判断）",
    "1. `--category <group>` FAIL = 0，且本批函数无 `MATLAB 未返回结果`；",
    "2. 新增 `.m` 文件数 = 本批函数数（或走 K13 回退后的等价目录结构）；",
    "3. 既有分类（signal/stats/control/image/optimization/numerics）零新增 FAIL；",
    "4. `cargo fmt --check` 与 `cargo xtask layers` 通过；",
    "5. RUN_REPORT.md 含 SHA-256 与算法出处。",
    "",
    "## 6. 禁止",
    "- 禁止修改 `crates/**`、`apps/**`、`Cargo.toml`、`tools/agents/**`、`.agents/**`；",
    "- 禁止修改其它分类的用例文件与 `tests/toolbox_compare.mjs`；",
    "- 禁止删除或弱化任何既有用例；",
    "- 禁止在沙箱内跑 `cargo build`（除 K13 canary 的那一次 `cargo test`）。",
    "",
    "若规格与 MATLAB 实测行为冲突，在 RUN_REPORT.md 顶部写 `## BLOCKED` + 实测证据并停止，不要猜。",
  ].join("\n");
}

const forbidden = [
  "crates/**（含 tl-toolbox 注册表）",
  "apps/**",
  "Cargo.toml / Cargo.lock",
  "toolbox/ 下除本模块目录以外的一切",
  "tests/toolbox_compare.mjs",
  "tests/toolbox_cases/ 下除本任务分类以外的用例文件",
  "docs/**、AGENTS.md、plan.md",
  "tools/agents/**、.agents/**",
];

const client = await new Client(join(HERE, "hermes-kanban", "server.mjs")).init();
const existing = new Set((await client.tool("list_tasks")).tasks.map((t) => t.id));
let created = 0;
let skipped = 0;
for (const b of batches) {
  if (existing.has(b.id)) {
    skipped += 1;
    continue;
  }
  await client.tool("create_task", {
    id: b.id,
    title: `实现 MATLAB 基础函数 ${b.group} #${b.id.split("-").pop()}（${b.functions.length} 个）`,
    type: "plugin",
    module: b.module,
    spec: specFor(b),
    forbidden,
    owner: "orchestrator",
  });
  created += 1;
  console.log(`created ${b.id}（${b.functions.length} 个函数）`);
}
console.log(`phase=${phase} batches=${batches.length} created=${created} skipped=${skipped}`);
client.proc.kill();
