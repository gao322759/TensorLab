#!/usr/bin/env node
// 三个 MCP 服务的自测：真实拉起进程、走 MCP 握手、验证调度规则与看板状态机。
// 用法：node tools/agents/selftest.mjs
import { spawn, spawnSync } from "node:child_process";
import { createInterface } from "node:readline";
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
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
  constructor(script, envExtra = {}) {
    this.proc = spawn(process.execPath, [script], {
      env: { ...process.env, TL_AGENT_DIR: stateDir, GIT_EXE, CARGO_EXE, ...envExtra },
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

// stub hermes：窗口化拉起测试用假 worker（跑 8 秒后自然退出），避免自测真的调起 Hermes
const stubHermes = join(stateDir, "stub-hermes.cmd");
writeFileSync(stubHermes, "@echo off\r\necho stub-hermes running\r\nping -n 8 127.0.0.1 > nul\r\n", "utf8");
process.env.HERMES_EXE = stubHermes;

// 小夹具作为沙箱来源：真实仓库在本机外置 USB 硬盘上，复制一次要几分钟；
// 自测只需要验证「按排除规则复制目录」的机制，不需要整仓内容。
const fixtureDir = join(stateDir, "fixture");
mkdirSync(join(fixtureDir, "crates", "tl-types"), { recursive: true });
mkdirSync(join(fixtureDir, "target"), { recursive: true });
mkdirSync(join(fixtureDir, ".git"), { recursive: true });
writeFileSync(join(fixtureDir, "AGENTS.md"), "# fixture\n", "utf8");
writeFileSync(join(fixtureDir, "Cargo.toml"), "[workspace]\n", "utf8");
writeFileSync(join(fixtureDir, "crates", "tl-types", "lib.rs"), "// fixture\n", "utf8");
writeFileSync(join(fixtureDir, "target", "should-not-copy.txt"), "x", "utf8");
writeFileSync(join(fixtureDir, ".git", "should-not-copy.txt"), "x", "utf8");

// 自动巡检关闭（TL_WATCHDOG_MS=0）：保证断言确定性；自动巡检与手动 sweep 共用同一实现，逻辑覆盖不受损
const router = await new McpClient(join(HERE, "dsh-router", "server.mjs"), { TL_WATCHDOG_MS: "0" }).init();
const kanban = await new McpClient(join(HERE, "hermes-kanban", "server.mjs"), { TL_SANDBOX_SOURCE: fixtureDir }).init();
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
check("tasks default to the tensorlab_worker profile", t1.assignee === "tensorlab_worker", String(t1.assignee));
check(
  "every task carries the baseline forbidden entry (no writes outside the worktree)",
  t1.forbidden[0].includes("工作目录") && t1.forbidden[0].includes("之外") &&
    [t2, t3].every((t) => t.forbidden.some((f) => f.includes("工作目录"))),
  JSON.stringify(t1.forbidden),
);

const profiles = await kanban.tool("list_profiles");
const workerProfile = profiles.profiles.find((p) => p.name === "tensorlab_worker");
check(
  "tensorlab_worker profile is registered (SOUL.md present)",
  !!workerProfile && workerProfile.ready === true,
  profiles.hint || JSON.stringify(profiles.profiles.map((p) => p.name)),
);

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

// ---------------------------------------------------------------- worker 沙箱（仓库快照副本，无需 git/commit）
let spawned;
try {
  spawned = await kanban.tool("spawn_worker", { taskId: "T-UI", autostart: false });
  check("spawn_worker creates an isolated sandbox", !!spawned.workerId && !!spawned.worktree, spawned.worktree);
  check("worker brief is written", !!spawned.brief);
  check(
    "sandbox is a repo snapshot with build/version dirs excluded",
    existsSync(join(spawned.worktree, "AGENTS.md")) &&
      existsSync(join(spawned.worktree, "crates", "tl-types", "lib.rs")) &&
      !existsSync(join(spawned.worktree, "target")) &&
      !existsSync(join(spawned.worktree, ".git")),
    spawned.worktree,
  );
  const st = await kanban.tool("worker_status", { workerId: spawned.workerId });
  check("worker is registered with heartbeat", st.status === "ready" && st.idleMs < 60_000, `${st.status}/${st.idleMs}ms`);
  check(
    "worker carries its Hermes profile and launch command",
    spawned.profile?.name === "tensorlab_worker" && spawned.launchCommand.includes("-p tensorlab_worker"),
    `${spawned.profile?.name} / ${spawned.launchCommand}`,
  );
  check(
    "launch command is unattended (one-shot + yolo + log)",
    spawned.launchCommand.includes("-z ") && spawned.launchCommand.includes("--yolo") && spawned.launchCommand.includes(spawned.logPath),
    spawned.launchCommand,
  );
  check("manual takeover command is provided", spawned.interactiveCommand.includes("-p tensorlab_worker"), spawned.interactiveCommand);
  check("autostart=false does not spawn a process", spawned.autostarted === false && spawned.pid === null);
  check("spawn_worker books a DSH slot", spawned.granted === true && spawned.slotsUsed === 1, JSON.stringify({ granted: spawned.granted, used: spawned.slotsUsed }));
} catch (e) {
  check("spawn_worker creates an isolated worktree", false, e.message);
}

// 并发满时 spawn_worker 拒绝派发：不报错、不启动、不留悬空记账
await kanban.tool("create_task", { id: "T-FULL", title: "满载拒绝", type: "io", spec: "占位" });
for (let i = 6; i <= 8; i++) await router.tool("acquire_slot", { taskId: `C${i}`, tag: "ui" });
const refused = await kanban.tool("spawn_worker", { taskId: "T-FULL", autostart: true });
check("spawn_worker refuses to start when concurrency is full", refused.granted === false && refused.autostarted === false && refused.workerId === null, JSON.stringify({ granted: refused.granted, reason: refused.reason }));
const stFull = await router.tool("router_status");
check("refused spawn leaves no holder and no queue entry", stFull.slots.used === 4 && stFull.queue.length === 0, JSON.stringify({ used: stFull.slots.used, queue: stFull.queue.length }));
for (let i = 6; i <= 8; i++) await router.tool("release_slot", { taskId: `C${i}` });

// 模块制派发：一个独立模块同一时刻只允许一个 worker，沙箱路径按模块固定
await kanban.tool("create_task", { id: "T-MOD-A", title: "模块任务 A", type: "io", spec: "占位", module: "toolbox-signal" });
await kanban.tool("create_task", { id: "T-MOD-B", title: "模块任务 B", type: "io", spec: "占位", module: "toolbox-signal" });
const modA = await kanban.tool("spawn_worker", { taskId: "T-MOD-A", autostart: false });
const modB = await kanban.tool("spawn_worker", { taskId: "T-MOD-B", autostart: false });
check(
  "module task gets a module-scoped sandbox (one sandbox per module)",
  modA.granted === true && modA.worktree.endsWith("mod-toolbox-signal"),
  String(modA.worktree),
);
check(
  "second worker on the same module is refused (module-busy)",
  modB.granted === false && modB.reason === "module-busy",
  JSON.stringify({ granted: modB.granted, reason: modB.reason }),
);
await router.tool("release_slot", { taskId: "T-MOD-A" });

// 窗口化拉起：stub worker 在独立 PowerShell 窗口实时输出，pid 经 pidFile 自报（仅 Windows）
let winWorker = null;
if (process.platform === "win32") {
  await kanban.tool("create_task", { id: "T-WIN", title: "窗口化拉起", type: "io", spec: "占位" });
  const win = await kanban.tool("spawn_worker", { taskId: "T-WIN", autostart: true });
  winWorker = win.workerId;
  check(
    "windowed spawn opens a console and self-reports its pid",
    win.granted === true && win.windowed === true && win.windowCommand?.includes("powershell") && win.pid > 0,
    JSON.stringify({ windowed: win.windowed, pid: win.pid, cmd: win.windowCommand }),
  );
  check(
    "worker is launched via an elevated scheduled task (escapes the caller job object)",
    typeof win.scheduledTask === "string" && win.scheduledTask.startsWith("TL-W-"),
    String(win.scheduledTask),
  );
  const wst = await kanban.tool("worker_status", { workerId: win.workerId });
  check("windowed worker resolves alive pid via pidFile", wst.alive === true && wst.pidResolved > 0, JSON.stringify({ alive: wst.alive, pidResolved: wst.pidResolved }));
}

// watchdog：只有进程确实退出（alive === false）才判 exited；进程退出 ≠ 任务失败，回炉由编排层仲裁
await kanban.tool("create_task", { id: "T-ALIVE", title: "长任务（进程存活）", type: "io", spec: "占位" });
await kanban.tool("create_task", { id: "T-DEAD", title: "短任务（进程已退出）", type: "io", spec: "占位" });
const longRun = await kanban.tool("spawn_worker", { taskId: "T-ALIVE", command: "cmd /c ping -n 600 127.0.0.1", headless: true });
const shortRun = await kanban.tool("spawn_worker", { taskId: "T-DEAD", command: "cmd /c exit 0", headless: true });
check(
  "command-override spawns also book slots (each +1, adjacent calls)",
  longRun.granted === true && shortRun.granted === true && shortRun.slotsUsed === longRun.slotsUsed + 1,
  JSON.stringify({ long: longRun.slotsUsed, short: shortRun.slotsUsed }),
);
await new Promise((r) => setTimeout(r, 800));
const sweep = await router.tool("watchdog_sweep", { staleMs: 1 });
check(
  "live process with stale heartbeat is NOT recycled",
  !sweep.exited.includes(longRun.workerId) && sweep.keptAlive.includes(longRun.workerId),
  JSON.stringify({ exited: sweep.exited, keptAlive: sweep.keptAlive }),
);
check(
  "exited process is marked exited and its slot released",
  sweep.exited.includes(shortRun.workerId),
  JSON.stringify({ exited: sweep.exited }),
);

// 任务离开 running（review）→ 槽位自动归还（相邻两次查询的差值，时序无关）
const usedBeforeReview = (await router.tool("router_status")).slots.used;
await kanban.tool("update_task", { id: "T-ALIVE", status: "review", note: "worker 完成提交" });
const usedAfterReview = (await router.tool("router_status")).slots.used;
check("update_task to review releases the slot", usedAfterReview === usedBeforeReview - 1, `${usedBeforeReview} -> ${usedAfterReview}`);

// ---------------------------------------------------------------- 校验服务
const listed = await validator.tool("list_checks");
check("validator lists layer-1 and layer-2 checks", listed.checks.some((c) => c.layer === 2), JSON.stringify(listed.checks.map((c) => c.id)));
const fast = await validator.tool("validate", { taskId: "T-API", checks: ["fmt"] });
check("validator returns a verdict with evidence hash", fast.verdict === "pass" && /^[0-9a-f]{64}$/.test(fast.evidenceSha256), fast.verdict);
const last = await validator.tool("last_report", { taskId: "T-API" });
check("validation result is written back to the board", last.validation?.verdict === "pass", JSON.stringify(last.validation));

// ---------------------------------------------------------------- 收尾
// stub worker 自然退出后应被标 exited；慢 git 场景下它可能在更早的巡检中已被回收（status 已是 exited）
await new Promise((r) => setTimeout(r, 8000));
const sweep2 = await router.tool("watchdog_sweep", { staleMs: 1 });
const wstWin = winWorker ? await kanban.tool("worker_status", { workerId: winWorker }) : null;
check(
  "stub worker exit is detected and its slot released",
  (winWorker === null || wstWin.status === "exited" || sweep2.exited.includes(winWorker)) && sweep2.slotsUsed === 0,
  JSON.stringify({ exited: sweep2.exited, used: sweep2.slotsUsed, winStatus: wstWin?.status }),
);
const cleaned = await kanban.tool("retry_task", { id: "T-UI", reason: "selftest cleanup" });
check("retry_task returns the sandbox task to pending with no slot left", cleaned.task.status === "pending" && (await router.tool("router_status")).slots.used === 0, JSON.stringify({ used: (await router.tool("router_status")).slots.used }));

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
  // 清掉指向已删临时目录的 worktree 注册，避免污染主仓库 .git
  try {
    spawnSync(GIT_EXE, ["worktree", "prune"], { cwd: join(HERE, "..", ".."), encoding: "utf8" });
  } catch {
    /* ignore */
  }
  console.log(`\n${pass} passed, ${fails.length} failed`);
  if (fails.length) {
    for (const f of fails) console.log("  - " + f);
    process.exit(1);
  }
  process.exit(0);
}, 300);
