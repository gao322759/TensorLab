#!/usr/bin/env node
// 按模块预热沙箱：共同库（依赖）先编译一次，之后各模块只做增量编译，模块之间互不影响。
//
// 用法：
//   node tools/agents/warm.mjs --list                # 列出可预热的模块
//   node tools/agents/warm.mjs --module tl-linalg    # 预热单个模块（可重复 --module）
//   node tools/agents/warm.mjs --all                 # 预热全部 crate/app 模块
//
// 与派发的关系：spawn_worker 会把同一模块的沙箱固定为 <TL_SANDBOX_DIR>/mod-<slug>，
// 本脚本做的事就是「提前把那个沙箱建好 + 把依赖编译产物准备好」，这样首个 worker 的
// 校验阶段不会付冷编译代价。toolbox/<分类> 是纯 m 文件（解释执行），只需快照、不需编译。
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..", "..");
const SANDBOX_ROOT = process.env.TL_SANDBOX_DIR || join(REPO_ROOT, ".agents", "worktrees");
const CARGO = process.env.CARGO_EXE || "cargo";
const EXCLUDE = [".git", ".agents", ".tmp", ".screenshots", "target", "node_modules", "dist"];

const args = process.argv.slice(2);
const flag = (n) => args.includes(n);
const values = (n) => args.reduce((acc, a, i) => (a === n && args[i + 1] ? [...acc, args[i + 1]] : acc), []);

/** 与 hermes-kanban 的 moduleSlugOf 保持一致：模块名 → 目录安全 slug */
const slugOf = (name) =>
  String(name)
    .trim()
    .replace(/[^A-Za-z0-9._-]+/g, "-")
    .replace(/^[-.]+|[-.]+$/g, "");

function listModules() {
  const out = [];
  for (const [dir, isCrate] of [
    ["crates", true],
    ["apps", true],
    ["toolbox", false],
  ]) {
    const root = join(REPO_ROOT, dir);
    if (!existsSync(root)) continue;
    for (const e of readdirSync(root, { withFileTypes: true })) {
      if (!e.isDirectory() || e.name.startsWith(".") || e.name.startsWith("+")) continue;
      const name = dir === "apps" ? `apps/${e.name}` : e.name;
      out.push({ module: name, slug: slugOf(name), crate: isCrate ? e.name : null });
    }
  }
  return out;
}

function prepare(m) {
  const sandbox = join(SANDBOX_ROOT, `mod-${m.slug}`);
  const t0 = Date.now();
  if (!existsSync(sandbox)) {
    mkdirSync(SANDBOX_ROOT, { recursive: true });
    const r = spawnSync(
      "robocopy",
      [REPO_ROOT, sandbox, "/E", "/R:2", "/W:1", "/MT:8", "/NFL", "/NDL", "/NJH", "/NJS", "/NP", "/XD", ...EXCLUDE.map((d) => join(REPO_ROOT, d))],
      { encoding: "utf8", timeout: 1_800_000 },
    );
    if ((r.status ?? 0) >= 8) throw new Error(`robocopy failed (exit ${r.status})`);
    console.log(`  快照完成（${((Date.now() - t0) / 1000).toFixed(0)}s）→ ${sandbox}`);
  } else {
    console.log(`  复用已有沙箱 → ${sandbox}`);
  }
  // cargo 配置：隔离编译（TL_ISOLATED_BUILD=1）时用沙箱自己的 target，否则复用主仓库热 target
  const isolated = process.env.TL_ISOLATED_BUILD === "1";
  const target = isolated ? join(sandbox, "target") : process.env.TL_WORKER_CARGO_TARGET;
  if (target) {
    mkdirSync(join(sandbox, ".cargo"), { recursive: true });
    writeFileSync(
      join(sandbox, ".cargo", "config.toml"),
      `[build]\ntarget-dir = "${target.replace(/\\/g, "/")}"\n`,
      "utf8",
    );
  }
  if (!m.crate) {
    console.log("  跳过编译（toolbox 是纯 m 文件，解释执行）");
    return;
  }
  console.log(`  cargo build -p ${m.crate} --tests（target=${target || "默认"}）`);
  const r = spawnSync(CARGO, ["build", "-p", m.crate, "--tests"], {
    cwd: sandbox,
    stdio: "inherit",
    timeout: 3_600_000,
  });
  if ((r.status ?? 1) !== 0) throw new Error(`cargo build -p ${m.crate} 失败（exit ${r.status}）`);
  console.log(`  预热完成（${((Date.now() - t0) / 1000).toFixed(0)}s）`);
}

const all = listModules();
if (flag("--list")) {
  for (const m of all) console.log(`${m.module}${m.crate ? "" : "（m 文件，只快照）"}`);
  process.exit(0);
}
const wanted = values("--module");
const selected = flag("--all") ? all.filter((m) => m.crate) : all.filter((m) => wanted.includes(m.module) || wanted.includes(m.slug));
if (!selected.length) {
  console.error("没有选中模块：用 --list 查看，或 --module <name> / --all");
  process.exit(1);
}
console.log(`沙箱根：${SANDBOX_ROOT}；隔离编译：${process.env.TL_ISOLATED_BUILD === "1" ? "开" : "关（复用主仓库热 target）"}`);
for (const m of selected) {
  console.log(`> ${m.module}`);
  try {
    prepare(m);
  } catch (e) {
    console.error(`  失败：${e.message}`);
    process.exitCode = 1;
  }
}
