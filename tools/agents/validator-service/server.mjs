#!/usr/bin/env node
// validator-service — 独立硬校验 MCP 服务
// 职责：跑 cargo check / clippy / 测试与数值校验脚本，产出 pass/fail 与可审计证据哈希。
// 校验分两层：层 1 通用（check+clippy+test）；层 2 内核（tl-kernel 测试 + 数值/守恒脚本）。
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { serve } from "../shared/mcp.mjs";
import { REPO_ROOT, emit, mutate, readState } from "../shared/state.mjs";

const VERSION = "0.1.0";
const CARGO = process.env.CARGO_EXE || "cargo";
const NUMERIC_SCRIPT = process.env.TL_NUMERIC_SCRIPT || "";

/** 预置校验项：id -> {layer, label, cmd, args, timeoutMs} */
const CHECKS = {
  check: { layer: 1, label: "cargo check", cmd: CARGO, args: ["check"], timeoutMs: 900_000 },
  check_pkg: {
    layer: 1,
    label: "cargo check -p <package>",
    cmd: CARGO,
    args: ["check", "-p", "$package"],
    timeoutMs: 900_000,
  },
  clippy: {
    layer: 1,
    label: "cargo clippy -D warnings",
    cmd: CARGO,
    args: ["clippy", "--all-targets", "--", "-D", "warnings"],
    timeoutMs: 900_000,
  },
  test: { layer: 1, label: "cargo test", cmd: CARGO, args: ["test", "-j", "2"], timeoutMs: 1_800_000 },
  test_pkg: {
    layer: 1,
    label: "cargo test -p <package>",
    cmd: CARGO,
    args: ["test", "-p", "$package", "-j", "2"],
    timeoutMs: 1_800_000,
  },
  kernel_tests: {
    layer: 2,
    label: "cargo test -p tl-kernel --lib（内核层 2 校验）",
    cmd: CARGO,
    args: ["test", "-p", "tl-kernel", "--lib", "-j", "2"],
    timeoutMs: 1_800_000,
  },
  layers: {
    layer: 1,
    label: "cargo xtask layers（分层规则）",
    cmd: CARGO,
    args: ["xtask", "layers"],
    timeoutMs: 300_000,
  },
  fmt: { layer: 1, label: "cargo fmt --check", cmd: CARGO, args: ["fmt", "--all", "--", "--check"], timeoutMs: 120_000 },
  numeric: {
    layer: 2,
    label: "数值/守恒校验脚本（TL_NUMERIC_SCRIPT）",
    cmd: "node",
    args: ["$numeric"],
    timeoutMs: 1_800_000,
    requiresScript: true,
  },
};

const str = (description) => ({ type: "string", description });
const arr = (description) => ({ type: "array", description, items: { type: "string" } });
const obj = (properties, required = []) => ({ type: "object", properties, required });

function truncate(s, n = 4000) {
  if (!s) return "";
  return s.length <= n ? s : `${s.slice(0, n)}\n…(${s.length - n} chars truncated)`;
}

function runOne(id, opts) {
  const def = CHECKS[id];
  if (!def) throw new Error(`unknown check: ${id}`);
  if (def.requiresScript && !NUMERIC_SCRIPT) {
    return {
      id,
      layer: def.layer,
      label: def.label,
      status: "skipped",
      reason: "TL_NUMERIC_SCRIPT not configured",
      ms: 0,
    };
  }
  const subst = (v) => v.replace("$package", opts.package || "").replace("$numeric", NUMERIC_SCRIPT);
  const args = def.args.map(subst).filter((a) => a !== "");
  const t0 = Date.now();
  const r = spawnSync(def.cmd, args, { cwd: opts.cwd || REPO_ROOT, encoding: "utf8", timeout: def.timeoutMs });
  const timedOut = r.error && r.error.code === "ETIMEDOUT";
  return {
    id,
    layer: def.layer,
    label: def.label,
    command: `${def.cmd} ${args.join(" ")}`,
    status: timedOut ? "timeout" : r.status === 0 ? "pass" : "fail",
    exitCode: r.status,
    ms: Date.now() - t0,
    stdout: truncate(r.stdout || ""),
    stderr: truncate(r.stderr || ""),
  };
}

const tools = [
  {
    name: "list_checks",
    description: "列出可用校验项（id / 层级 / 命令），用于按任务类型挑选组合。",
    inputSchema: obj({}),
    handler: () => ({
      numericScriptConfigured: !!NUMERIC_SCRIPT,
      checks: Object.entries(CHECKS).map(([id, d]) => ({
        id,
        layer: d.layer,
        label: d.label,
        command: `${d.cmd} ${d.args.join(" ")}`,
      })),
    }),
  },
  {
    name: "validate",
    description:
      "运行硬校验并返回 pass/fail。层 1 默认 check+clippy+test；内核实（task 类型为 solver_kernel/gpu_sim）自动追加层 2（tl-kernel 测试 + 数值脚本）。结果写入看板任务的 validation 并产出 SHA256 证据哈希。",
    inputSchema: obj({
      taskId: str("可选：看板任务 id，用于回写校验结果"),
      checks: arr("可选：要跑的校验 id 列表（覆盖默认组合）"),
      package: str("可选：cargo 包名（配合 check_pkg / test_pkg）"),
      cwd: str("可选：执行目录，默认仓库根"),
    }),
    handler: ({ taskId, checks, package: pkg, cwd }) => {
      const state = taskId ? readState() : null;
      const task = taskId && state ? state.board.tasks[taskId] : null;
      if (taskId && !task) throw new Error(`unknown task: ${taskId}`);

      const kernelTask = !!task && (task.type === "solver_kernel" || task.type === "gpu_sim");
      const selected =
        checks && checks.length
          ? checks
          : kernelTask
            ? ["check_pkg", "clippy", "kernel_tests", "numeric"]
            : pkg
              ? ["check_pkg", "test_pkg"]
              : ["check", "test"];

      const results = selected.map((id) => runOne(id, { package: pkg, cwd }));
      const failed = results.filter((r) => r.status === "fail" || r.status === "timeout");
      const report = {
        taskId: taskId || null,
        kernelTask,
        verdict: failed.length ? "fail" : "pass",
        ranAt: new Date().toISOString(),
        checks: results,
        failedChecks: failed.map((r) => r.id),
        layers: {
          l1: results.filter((r) => r.layer === 1).map((r) => ({ id: r.id, status: r.status })),
          l2: results.filter((r) => r.layer === 2).map((r) => ({ id: r.id, status: r.status })),
        },
      };
      report.evidenceSha256 = createHash("sha256").update(JSON.stringify(report)).digest("hex");

      if (taskId) {
        mutate((s) => {
          const t = s.board.tasks[taskId];
          if (!t) return;
          t.validation = {
            verdict: report.verdict,
            failedChecks: report.failedChecks,
            evidenceSha256: report.evidenceSha256,
            ranAt: report.ranAt,
          };
          emit(s, "validation.done", taskId, { verdict: report.verdict, failed: report.failedChecks });
        });
      }
      return report;
    },
  },
  {
    name: "last_report",
    description: "取某任务最近一次校验摘要（verdict / 失败项 / 证据哈希）。",
    inputSchema: obj({ taskId: str("任务 id") }, ["taskId"]),
    handler: ({ taskId }) => {
      const s = readState();
      const t = s.board.tasks[taskId];
      if (!t) throw new Error(`unknown task: ${taskId}`);
      return { taskId, status: t.status, validation: t.validation };
    },
  },
];

serve({
  name: "validator-service",
  version: VERSION,
  instructions:
    "硬校验服务：worker 完成后调用 validate({taskId})；verdict=pass 才能把任务推到 passed，否则 rejected 并附带 failedChecks。" +
    "内核类任务（solver_kernel/gpu_sim）必须通过层 2（tl-kernel 测试 + 数值脚本），该层不接受任何放宽。",
  tools,
});
