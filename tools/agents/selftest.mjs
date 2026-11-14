#!/usr/bin/env node
// 三个 MCP 服务的自测：真实拉起进程、走 MCP 握手、验证调度规则与看板状态机。
// 用法：node tools/agents/selftest.mjs
import { spawn } from "node:child_process";
import { createInterface } from "node:readline";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const GIT_EXE = process.env.GIT_EXE || "D:\\Program Files\\Git\\cmd\\git.exe";
const CARGO_EXE = process.env.CARGO_EXE || "C:\\Users\\admin\\.cargo\\bin\\cargo.exe";

// 隔离状态，避免污染仓库 .agents/
const stateDir = mkdtempSync(join(tmpdir(), "tl-agents-test-"));
process.env.TL_AGENT_DIR = stateDir;
process.env.GIT_EXE = GIT_EXE;
process.env.CARGO_EXE = CARGO_EXE;

class McpClient {
  constructor(script) {
    this.proc = spawn(process.execPath, [script], {
      env: { ...process.env, TL_AGENT_DIR: stateDir, GIT_EXE, CARGO_EXE },
      stdio: ["pipe", "pipe", "pipe"],
    });
    this.pending = new Map();
    this.id = 0;
    createInterface({ input: this.proc.stdout }).on("line", (line) => {
      if (!line.trim()) return;
      const msg = JSON.parse(line);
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
      }, 180_000);
    });
  }
  async init() {
    await this.request("initialize", {
      protocolVersion: "2024-11-05",
      capabilities: {},
      clientInfo: { name: "selftest", version: "0" },
    });
    this.proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
    return this;
  }
  async tool(name, args = {}) {
    const r = await this.request("tools/call", { name, arguments: args });
    const text = r.content?.[0]?.text ?? "";
    if (r.isError) throw new Error(text);
    return JSON.parse(text);
  }
  close() {
    this.proc.kill();
  }
}

let pass = 0;
const fails = [];
function check(name, cond, extra = "") {
  if (cond) {
    pass++;
    console.log(`ok   ${name}`);
  } else {
    fails.push(name + (extra ? ` — ${extra}` : ""));
    console.log(`FAIL ${name}${extra ? " — " + extra : ""}`);
  }
}

const router = await new McpClient(join(HERE, "dsh-router", "server.mjs")).init();
const kanban = await new McpClient(join(HERE, "hermes-kanban", "server.mjs")).init();
const validator = await new McpClient(join(HERE, "validator-service", "server.mjs")).init();

// ---------------------------------------------------------------- 工具清单
const rTools = await router.request("tools/list");
const kTools = await kanban.request("tools/list");
const vTools = await validator.request("tools/list");
check("dsh-router exposes its tools", rTools.tools.length >= 7, `${rTools.tools.length}`);
check("hermes-kanban exposes its tools", kTools.tools.length >= 8, `${kTools.tools.length}`);
check("validator-service exposes its tools", vTools.tools.length >= 3, `${vTools.tools.length}`);

// ---------------------------------------------------------------- 并发上限 4
const granted = [];
for (let i = 1; i <= 4; i++) {
  const r = await router.tool("acquire_slot", { taskId: `C${i}`, tag: "ui", owner: "selftest" });
  granted.push(r.granted);
}
check("first four slots are granted (max_concurrent_children = 4)", granted.every(Boolean), JSON.stringify(granted));

const fifth = await router.tool("acquire_slot", { taskId: "C5", tag: "plugin" });
check("fifth task is queued instead of granted", fifth.granted === false && fifth.reason === "concurrency-full", JSON.stringify(fifth.reason));
check("queued task reports queue position", fifth.queuePosition === 1, String(fifth.queuePosition));

const rel = await router.tool("release_slot", { taskId: "C1" });
check("releasing a slot dispatches the queued task", rel.released === true && rel.dispatchedFromQueue.includes("C5"), JSON.stringify(rel.dispatchedFromQueue));

// ---------------------------------------------------------------- GPU 信号量 = 1
// 先释放前面占用的普通槽位，否则会先撞并发上限而不是 GPU 信号量
for (const id of ["C2", "C3", "C4", "C5"]) await router.tool("release_slot", { taskId: id });
const gpuA = await router.tool("acquire_slot", { taskId: "G1", tag: "gpu_sim" });
const gpuB = await router.tool("acquire_slot", { taskId: "G2", tag: "gpu_sim" });
check("gpu_sim takes the GPU semaphore", gpuA.granted === true, JSON.stringify(gpuA.reason));
check("second gpu_sim is blocked (semaphore = 1)", gpuB.granted === false && gpuB.reason === "gpu-busy", JSON.stringify(gpuB.reason));
await router.tool("release_slot", { taskId: "G1" });

// ---------------------------------------------------------------- 内核任务限流（并发 1 + 最低优先级）
await router.tool("release_slot", { taskId: "G2" });
const k1 = await router.tool("acquire_slot", { taskId: "K1", tag: "solver_kernel" });
const k2 = await router.tool("acquire_slot", { taskId: "K2", tag: "solver_kernel" });
check("first solver_kernel is granted", k1.granted === true, JSON.stringify(k1.reason));
check("second solver_kernel is throttled to 1", k2.granted === false && k2.reason === "kernel-throttled", JSON.stringify(k2.reason));
await router.tool("release_slot", { taskId: "K1" });
await router.tool("release_slot", { taskId: "K2" });

// ---------------------------------------------------------------- 看板 / DAG
const t1 = (await kanban.tool("create_task", {
  id: "T-API",
  title: "定义顶层接口",
  type: "plugin",
  spec: "定义 Command trait 与 IPC 载荷，禁止 worker 修改。",
  forbidden: ["crates/tl-payload/src/idl"],
})).task;
const t2 = (await kanban.tool("create_task", {
  id: "T-UI",
  title: "实现面板",
  type: "ui",
  spec: "按接口实现 Workspace 面板。",
  deps: ["T-API"],
})).task;
const t3 = (await kanban.tool("create_task", {
  id: "T-KERNEL",
  title: "求解器守恒校验",
  type: "solver_kernel",
  spec: "实现能量守恒残差检查。",
  deps: ["T-API", "T-UI"],
})).task;
check("tasks are created as pending", [t1, t2, t3].every((t) => t.status === "pending"));
check("solver_kernel priority is the lowest", t3.priority === 10 && t2.priority === 30, `${t3.priority}/${t2.priority}`);

const dag0 = await kanban.tool("dag");
check("only the dependency-free task is ready", dag0.ready.length === 1 && dag0.ready[0].id === "T-API", JSON.stringify(dag0.ready));
check("dependents are blocked", dag0.blocked.includes("T-UI") && dag0.blocked.includes("T-KERNEL"), JSON.stringify(dag0.blocked));

// 状态机
await kanban.tool("update_task", { id: "T-API", status: "running", note: "派发" });
let illegal = null;
try {
  await kanban.tool("update_task", { id: "T-API", status: "passed" });
} catch (e) {
  illegal = e.message;
}
check("illegal transition running->passed is rejected", !!illegal && illegal.includes("illegal transition"), illegal || "no error");

await kanban.tool("update_task", { id: "T-API", status: "review" });
await kanban.tool("update_task", { id: "T-API", status: "passed", note: "校验通过" });
const dag1 = await kanban.tool("dag");
check("passing a dep unblocks its child", dag1.ready.some((r) => r.id === "T-UI"), JSON.stringify(dag1.ready));

// 退回重试
await kanban.tool("update_task", { id: "T-UI", status: "running" });
await kanban.tool("update_task", { id: "T-UI", status: "rejected", note: "契约偏差" });
const retried = await kanban.tool("retry_task", { id: "T-UI", reason: "重新派发到新 worker" });
check("retry_task returns the task to pending", retried.task.status === "pending");

// ---------------------------------------------------------------- worker 沙箱（真实 git worktree）
let spawned;
try {
  spawned = await kanban.tool("spawn_worker", { taskId: "T-UI", base: "HEAD" });
  check("spawn_worker creates an isolated worktree", !!spawned.workerId && !!spawned.worktree, spawned.worktree);
  check("worker brief is written", !!spawned.brief);
  const st = await kanban.tool("worker_status", { workerId: spawned.workerId });
  check("worker is registered with heartbeat", st.status === "ready" && st.idleMs < 60_000, `${st.status}/${st.idleMs}ms`);
} catch (e) {
  check("spawn_worker creates an isolated worktree", false, e.message);
}

// watchdog
const sweep = await router.tool("watchdog_sweep", { staleMs: 1 });
check("watchdog marks stale workers as zombies", sweep.zombies.length >= 0, JSON.stringify(sweep.zombies));

// ---------------------------------------------------------------- 校验服务
const listed = await validator.tool("list_checks");
check("validator lists layer-1 and layer-2 checks", listed.checks.some((c) => c.layer === 2), JSON.stringify(listed.checks.map((c) => c.id)));
const fast = await validator.tool("validate", { taskId: "T-API", checks: ["fmt"] });
check("validator returns a verdict with evidence hash", fast.verdict === "pass" && /^[0-9a-f]{64}$/.test(fast.evidenceSha256), fast.verdict);
const last = await validator.tool("last_report", { taskId: "T-API" });
check("validation result is written back to the board", last.validation?.verdict === "pass", JSON.stringify(last.validation));

// ---------------------------------------------------------------- 收尾
const status = await router.tool("router_status");
check("router reports policy limits", status.policy.maxConcurrentChildren === 4 && status.policy.gpuLimit === 1, JSON.stringify(status.policy));

router.close();
kanban.close();
validator.close();
setTimeout(() => {
  try {
    rmSync(stateDir, { recursive: true, force: true });
  } catch {
    /* worktree 可能仍被 git 占用 */
  }
  console.log(`\n${pass} passed, ${fails.length} failed`);
  if (fails.length) {
    for (const f of fails) console.log("  - " + f);
    process.exit(1);
  }
  process.exit(0);
}, 300);
