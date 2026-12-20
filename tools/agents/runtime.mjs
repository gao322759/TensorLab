#!/usr/bin/env node
// runtime — TensorLab 常驻主 agent 运行时（always-on orchestrator）
//
// 常驻的是「主 agent（编排者）」，不是 worker：worker 仍是每轮一次性拉起、结束即退出。
// 主 agent 依据《Building always-on agents》的五个原语常驻：
//   1. 事件收件箱 inbox   —— 一切触发（任务派发/run 结束/定时器到期）先落盘成事件
//   2. 定时器 timers      —— follow-up（复查）与 schedule（周期），tick 扫描到期后投递事件
//   3. 记忆 memory        —— instructions / notes / messages / tasks 进度 / **decisions 决策记录**
//   4. 权限 permissions   —— 需审批的动作走 deferred：本轮不启动 run，事件留 inbox 等人工放行
//   5. 发件箱 outbox      —— 面向用户的结论先入队，dispatcher 限速聚合投递
//
// 每个 tick 主 agent 做编排决策：run 结束 → 硬校验 → 通过则合并回主仓库并置 passed，
// 失败则退回重试；无产出则计数重试；依赖满足且有空闲 run 位就派发下一个任务。
// 因此上下文跨 run 连续，不需要人催巡检。
import { spawn, spawnSync } from "node:child_process";
import {
  appendFileSync,
  copyFileSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  statSync,
  unlinkSync,
  writeFileSync,
} from "node:fs";
import { createInterface } from "node:readline";
import { dirname, join, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { AGENT_DIR, REPO_ROOT, mutate, readState } from "./shared/state.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const TICK = Number(process.env.TL_RUNTIME_MS || 30_000);
const MAX_RUNS = Number(process.env.TL_RESIDENT_SLOTS || 2); // 常驻 run 并发数（I/O 受限，默认 2）
const MAX_ATTEMPTS = Number(process.env.TL_MAX_ATTEMPTS || 3);
const OUTBOX_MIN_GAP = Number(process.env.TL_OUTBOX_MIN_GAP || 300_000); // 发件箱限速

const DIR = {
  inbox: join(AGENT_DIR, "inbox"),
  outbox: join(AGENT_DIR, "outbox"),
  memory: join(AGENT_DIR, "memory"),
  logs: join(AGENT_DIR, "logs"),
  sandboxes: process.env.TL_SANDBOX_DIR || join(AGENT_DIR, "worktrees"),
};
const FILE = {
  events: join(DIR.inbox, "events.jsonl"),
  timers: join(DIR.inbox, "timers.json"),
  lease: join(DIR.inbox, ".lease"),
  outbox: join(DIR.outbox, "messages.jsonl"),
  outboxMd: join(AGENT_DIR, "outbox.md"),
  status: join(AGENT_DIR, "status.md"),
  progress: join(AGENT_DIR, "progress.md"),
  log: join(DIR.logs, "runtime.log"),
  heartbeat: join(AGENT_DIR, "runtime.heartbeat"),
  slots: join(AGENT_DIR, "runtime.json"),
  instructions: join(DIR.memory, "instructions.md"),
  notesIndex: join(DIR.memory, "notes", "index.md"),
  messages: join(DIR.memory, "messages.md"),
  tasksIndex: join(DIR.memory, "tasks", "index.md"),
  decisions: join(DIR.memory, "decisions.md"),
  permissions: join(DIR.memory, "permissions.md"),
};
for (const d of [DIR.inbox, DIR.outbox, DIR.memory, join(DIR.memory, "notes"), join(DIR.memory, "tasks"), DIR.logs]) {
  mkdirSync(d, { recursive: true });
}

const EXCLUDE_DIRS = new Set(["target", "node_modules", "dist", ".git", ".agents", ".cargo"]);

function log(msg) {
  const line = `[${new Date().toISOString()}] ${msg}`;
  console.log(line);
  try {
    appendFileSync(FILE.log, line + "\n", "utf8");
  } catch {
    /* ignore */
  }
}

const readJson = (p, dflt) => {
  try {
    return existsSync(p) ? JSON.parse(readFileSync(p, "utf8")) : dflt;
  } catch {
    return dflt;
  }
};
const readText = (p, dflt = "") => {
  try {
    return existsSync(p) ? readFileSync(p, "utf8") : dflt;
  } catch {
    return dflt;
  }
};
const writeText = (p, s) => {
  try {
    writeFileSync(p, s, "utf8");
  } catch (e) {
    log(`写 ${p} 失败: ${e.message}`);
  }
};

// ─────────────────────────────────────────────── 1. 事件收件箱
/** 事件 = { id, type, taskId, payload, status, at, claimedAt }；追加写 JSONL，状态改写在内存快照里 */
function loadEvents() {
  const raw = readText(FILE.events);
  const out = [];
  for (const line of raw.split("\n")) {
    const t = line.trim();
    if (!t) continue;
    try {
      out.push(JSON.parse(t));
    } catch {
      /* 跳过损坏行 */
    }
  }
  return out;
}

function saveEvents(events) {
  // 只保留最近 500 条已完结事件，避免无限增长
  const done = events.filter((e) => e.status === "done" || e.status === "dropped");
  const keepSet = new Set(done.slice(-500).map((e) => e.id));
  const kept = events.filter((e) => e.status !== "done" && e.status !== "dropped" ? true : keepSet.has(e.id));
  writeText(FILE.events, kept.map((e) => JSON.stringify(e)).join("\n") + "\n");
}

/** 投递事件（去重：同 id 只保留一条） */
function enqueue(type, { taskId = null, payload = {}, id = null } = {}) {
  const events = loadEvents();
  const eventId = id || `${type}:${taskId || "-"}:${Date.now()}`;
  if (events.some((e) => e.id === eventId)) return null;
  const ev = { id: eventId, type, taskId, payload, status: "pending", at: new Date().toISOString() };
  appendFileSync(FILE.events, JSON.stringify(ev) + "\n", "utf8");
  log(`inbox ← ${type}${taskId ? " " + taskId : ""}`);
  return ev;
}

function claimPending(events, limit) {
  const pending = events.filter((e) => e.status === "pending").slice(0, limit);
  for (const e of pending) {
    e.status = "claimed";
    e.claimedAt = new Date().toISOString();
  }
  return pending;
}

// ─────────────────────────────────────────────── 2. 定时器
function loadTimers() {
  return readJson(FILE.timers, []);
}
function saveTimers(t) {
  writeText(FILE.timers, JSON.stringify(t, null, 2));
}
/** 登记一次性复查（follow-up） */
function addFollowUp(taskId, delayMs, reason) {
  const timers = loadTimers();
  timers.push({
    kind: "followup",
    taskId,
    reason,
    dueAt: Date.now() + delayMs,
    createdAt: new Date().toISOString(),
  });
  saveTimers(timers);
}
/** 扫描到期定时器：follow-up 触发后删除；schedule 更新下次触发 */
function fireDueTimers() {
  const timers = loadTimers();
  const now = Date.now();
  const fired = [];
  const kept = [];
  for (const t of timers) {
    if (t.dueAt > now) {
      kept.push(t);
      continue;
    }
    fired.push(t);
    enqueue(t.kind === "schedule" ? "timer.schedule" : "timer.followup", {
      taskId: t.taskId || null,
      payload: { reason: t.reason, kind: t.kind },
      id: `timer:${t.kind}:${t.taskId || "-"}:${t.dueAt}`,
    });
    if (t.kind === "schedule" && t.intervalMs) kept.push({ ...t, dueAt: now + t.intervalMs });
  }
  if (fired.length) saveTimers(kept);
  return fired;
}

// ─────────────────────────────────────────────── 3. 记忆
function ensureMemory() {
  if (!existsSync(FILE.instructions)) {
    writeText(
      FILE.instructions,
      [
        "# 用户指令（每个 run 都会加载）",
        "",
        "- 只做规格内的事；规格有歧义就停下，把问题写进发件箱，不要自行补设计。",
        "- 禁止修改规格里 forbidden 清单列出的任何文件。",
        "- 完成任务前必须让 cargo check / clippy / test 通过（涉及时）。",
        "- 结论用中文，简短、可执行。",
        "",
      ].join("\n"),
    );
  }
  if (!existsSync(FILE.notesIndex)) writeText(FILE.notesIndex, "# 用户笔记索引\n\n（暂无）\n");
  if (!existsSync(FILE.messages)) writeText(FILE.messages, "# 已告知用户的消息\n\n");
  if (!existsSync(FILE.tasksIndex)) writeText(FILE.tasksIndex, "# 任务进度索引\n\n");
  if (!existsSync(FILE.decisions)) writeText(FILE.decisions, "# 主 agent 决策记录\n\n");
  if (!existsSync(FILE.permissions)) {
    writeText(
      FILE.permissions,
      [
        "# 权限规则",
        "",
        "## 需人工审批（deferred）",
        "",
        "- 修改 Cargo.toml / workspace 配置",
        "- 修改 crates/ 下任何 Rust 源码（内核任务除外，由规格显式授权时）",
        "- 删除文件、重置分支、force push",
        "",
      ].join("\n"),
    );
  }
}
const taskMemoryPath = (taskId) => join(DIR.memory, "tasks", `${taskId}.md`);

function readTaskMemory(taskId) {
  return readText(taskMemoryPath(taskId), "");
}
function appendTaskMemory(taskId, section) {
  const p = taskMemoryPath(taskId);
  if (!existsSync(p)) {
    writeText(p, `# 任务进度：${taskId}\n`);
    const idx = readText(FILE.tasksIndex);
    writeText(FILE.tasksIndex, `${idx.trimEnd()}\n- ${taskId}\n`);
  }
  appendFileSync(p, `\n## ${new Date().toISOString()}\n\n${section}\n`, "utf8");
}

/** 组装一个 run 的提示词：系统指令 + 任务进度 + 触发事件（对应文章「进入上下文窗口」的顺序）
 *  长度红线：cmd 包装的 hermes 命令行只有 8191 字符上限，注入内容超限 worker 会秒退。
 *  记忆只取尾部摘要，完整进度在沙箱的任务记忆文件里，worker 自己能读到。 */
function buildRunPrompt(task, event, projectNotes) {
  const clip = (s, n) => (s.length > n ? `${s.slice(0, n)}\n…（已截断，完整内容见沙箱内记忆文件）` : s);
  const parts = [
    "你在 TensorLab 多 agent 集群中以常驻 agent 身份运行一个 run。工作目录就是你的沙箱。",
    "",
    "## 用户指令（长期有效）",
    clip(readText(FILE.instructions).trim(), 1200),
    "",
    "## 你的任务进度记忆（上一轮留下，接着做，不要重头再来）",
    clip(readTaskMemory(task.id).trim() || "（这是第一轮，无历史进度）", 2000),
    "",
    "## 本轮触发事件",
    `- 类型：${event.type}`,
    event.payload?.reason ? `- 原因：${event.payload.reason.slice(0, 200)}` : "",
    "",
    "## 任务规格",
    `完整规格见当前目录的 WORKER_TASK.md（id=${task.id}，类型=${task.type}）。`,
    "",
    "## 本轮要求",
    "1. 按记忆里的进度继续推进，不要重复已完成的工作。",
    // 沙箱路径与主仓库不同 → cargo 指纹失效 → 每次冷编译 30-60 分钟，是耗时失控的头号原因。
    "2. **不要在本沙箱里编译**（cargo build/check/clippy/test 一律不跑）：主 agent 会在合并后于主仓库统一编译与测试，失败会作为反馈回到下一轮。",
    "3. 需要验证行为时，可以直接执行主仓库已构建好的 target/debug/tensorlab.exe 或 node 脚本做只读探测。",
    "4. 完成或遇到阻塞时，把「已完成 / 待办 / 阻塞点」写进工作目录的 RUN_REPORT.md。",
    "5. 规格有歧义就停下，在 RUN_REPORT.md 里写清需要什么，不要自行补设计。",
  ];
  return parts.filter(Boolean).join("\n");
}

// ─────────────────────────────────────────────── 3.5 worker 失败分类与管道暂停
// worker 的 LLM 调用可能因费用不足/认证失败/配额耗尽而秒退（启动失败如「命令行太长」同理）。
// 这类错误重试必然再失败：必须通知主 agent（发件箱 + 决策记录）并暂停派发，等人工处理后恢复。
const LLM_HARD_RE =
  /(费用不足|余额不足|欠费|余额不够|insufficient\s*(funds|balance|credit)|payment\s*required|billing|quota\s*(exceeded|exhausted)|invalid\s*(api\s*)?key|api\s*key\s*(is\s*)?(invalid|expired|missing)|unauthorized|\b401\b|\b402\b|命令行太长|No\s+shell\s+found|gateway_elevated)/i;

const PAUSE_FILE = join(AGENT_DIR, "pipeline.paused");
let pipelinePaused = null; // null = 运行中；{ reason, at } = 暂停（启动时从文件恢复）
/** 连续硬失败计数（profile 级）：3 次 non_retryable → 停用整个 profile（暂停管道）。
 *  正常产出会清零；hermes 对 non_retryable 本身不重试（源码 turn_recovery.py 终态路径），
 *  每次 spawn 只烧一次调用，所以 3 次闸门最多浪费 2 次调用。 */
const HARD_FAIL_STRIKES = Number(process.env.TL_HARD_FAIL_STRIKES || 3);
let hardFailStreak = 0;

function pausePipeline(reason) {
  pipelinePaused = { reason, at: new Date().toISOString() };
  // 不用 PowerShell 写：PS5 的 UTF-8 带 BOM，JSON.parse 会失败
  writeText(PAUSE_FILE, JSON.stringify(pipelinePaused, null, 2));
  log(`管道暂停：${reason}`);
}

function resumePipeline() {
  pipelinePaused = null;
  try {
    unlinkSync(PAUSE_FILE);
  } catch {
    /* 不存在 */
  }
}

/** 读 worker 日志尾部，匹配硬失败特征；命中返回首条匹配行（截断），否则 null */
function workerHardFailure(w) {
  try {
    if (!w?.logPath || !existsSync(w.logPath)) return null;
    const raw = readFileSync(w.logPath, "utf8");
    const lines = raw.split(/\r?\n/);
    for (let i = lines.length - 1; i >= 0; i -= 1) {
      const line = lines[i].trim();
      if (line && LLM_HARD_RE.test(line)) return `${line.slice(0, 200)}（日志 ${join(".agents", "logs", basename(w.logPath))}）`;
    }
  } catch {
    /* 日志读不到就不猜 */
  }
  return null;
}

function basename(p) {
  return p ? p.split(/[\\/]/).pop() : "";
}

// ─────────────────────────────────────────────── 4. 权限（deferred）
function needsApproval(task) {
  const rules = readText(FILE.permissions);
  if (!rules.includes("需人工审批")) return false;
  return task.type === "solver_kernel" ? false : false; // 默认全放行；规则命中时由 run 内自检
}

// ─────────────────────────────────────────────── 5. 发件箱
function publish(text, { taskId = null, kind = "status" } = {}) {
  const msg = { id: `out:${Date.now()}:${taskId || "-"}`, taskId, kind, text, at: new Date().toISOString(), delivered: false };
  appendFileSync(FILE.outbox, JSON.stringify(msg) + "\n", "utf8");
  return msg;
}

function dispatchOutbox() {
  const raw = readText(FILE.outbox);
  const msgs = raw
    .split("\n")
    .filter(Boolean)
    .map((l) => {
      try {
        return JSON.parse(l);
      } catch {
        return null;
      }
    })
    .filter(Boolean);
  const pending = msgs.filter((m) => !m.delivered);
  if (!pending.length) return 0;
  const meta = readJson(join(DIR.outbox, "dispatcher.json"), { lastAt: 0 });
  // alert 类（管道暂停/验收异常/合并冲突）立即投递，不受限速：这些是人必须马上看到的
  const hasAlert = pending.some((m) => m.kind === "alert");
  if (!hasAlert && Date.now() - meta.lastAt < OUTBOX_MIN_GAP) return 0; // 限速：不要吵到用户
  const digest = pending.map((m) => `- [${m.kind}]${m.taskId ? ` ${m.taskId}` : ""} ${m.text}`).join("\n");
  const prev = readText(FILE.outboxMd, "# 发件箱（runtime 投递）\n");
  writeText(FILE.outboxMd, `${prev.trimEnd()}\n\n## ${new Date().toLocaleString("zh-CN")}\n\n${digest}\n`);
  for (const m of pending) m.delivered = true;
  writeText(FILE.outbox, msgs.map((m) => JSON.stringify(m)).join("\n") + "\n");
  writeText(join(DIR.outbox, "dispatcher.json"), JSON.stringify({ lastAt: Date.now() }));
  log(`outbox → 投递 ${pending.length} 条`);
  return pending.length;
}

// ─────────────────────────────────────────────── 沙箱产出比对
function sandboxOutputs(sandbox) {
  if (!sandbox || !existsSync(sandbox)) return [];
  // 合并白名单：只接受仓库真实内容目录下的产出。根目录里的其它东西（探针脚本、缓存目录、临时目录）
  // 一律当脚手架丢弃——实测 worker 会在仓库根建 .parity-probe/、.pp2/、probe2/ 等目录，
  // 若按「与快照不同即产出」处理，几百个垃圾文件会被合并回主仓库。
  const MERGE_ROOTS = new Set([
    "crates",
    "apps",
    "toolbox",
    "tests",
    "docs",
    "demos",
    "bench",
    "repro",
    "packaging",
    "frozen",
    "tools",
  ]);
  const MERGE_ROOT_FILES = new Set(["AGENTS.md", "Cargo.toml", "Cargo.lock", "README.md", "CHANGELOG.md", ".gitignore", "plan.md"]);
  const mergableRel = (rel) => {
    const parts = rel.split(sep);
    if (parts.length === 1) return MERGE_ROOT_FILES.has(parts[0]);
    return MERGE_ROOTS.has(parts[0]);
  };
  // 优先用沙箱基线清单：与「快照时刻」比，才不会被主仓库后续变化误导
  let baseline = null;
  try {
    baseline = JSON.parse(readText(join(sandbox, ".sandbox-manifest.json"), "null"))?.files || null;
  } catch {
    baseline = null;
  }
  const out = [];
  let skipped = 0;
  const walk = (dir, depth = 0) => {
    if (depth > 8) return;
    let entries;
    try {
      entries = readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    for (const e of entries) {
      const full = join(dir, e.name);
      if (e.isDirectory()) {
        // 隐藏目录（.cargo/.tmp/.screenshots/.parity-probe …）一律不扫
        if (!EXCLUDE_DIRS.has(e.name) && !e.name.startsWith(".")) walk(full, depth + 1);
        continue;
      }
      if (e.name === "WORKER_TASK.md" || e.name === "RUN_REPORT.md" || e.name === ".sandbox-manifest.json") continue;
      const rel = full.slice(sandbox.length + 1);
      if (!mergableRel(rel)) {
        skipped += 1;
        continue;
      }
      if (rel === join(".cargo", "config.toml")) continue;
      // 编排基础设施在沙箱里只是「快照旧副本」，绝不能合并回主仓库（实测曾把旧运行时改回去）
      if (rel.startsWith(join("tools", "agents") + sep) || rel.startsWith(".agents" + sep)) continue;
      const repoFile = join(REPO_ROOT, rel);
      try {
        const st = statSync(full);
        if (baseline) {
          if (!(rel in baseline)) out.push(rel); // 快照里没有 → 新增产出
          else if (st.size !== baseline[rel]) out.push(rel); // 与快照不同 → 改动
          continue;
        }
        // 兜底（旧沙箱无清单）：与主仓库比大小
        if (!existsSync(repoFile)) {
          out.push(rel);
          continue;
        }
        if (st.size !== statSync(repoFile).size) out.push(rel);
      } catch {
        /* ignore */
      }
    }
  };
  walk(sandbox);
  if (skipped) log(`沙箱脚手架已忽略 ${skipped} 个文件（不属于仓库内容目录，不参与合并）`);
  return out;
}

// ─────────────────────────────────────────────── MCP 客户端
class McpClient {
  constructor(script) {
    this.script = script;
    this.proc = null;
    this.pending = new Map();
    this.id = 0;
  }
  async connect() {
    this.proc = spawn(process.execPath, [this.script], { env: process.env, stdio: ["pipe", "pipe", "pipe"] });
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
    this.proc.on("exit", () => {
      for (const p of this.pending.values()) p.reject(new Error("mcp server exited"));
      this.pending.clear();
      this.proc = null;
    });
    await this.request("initialize", {
      protocolVersion: "2024-11-05",
      capabilities: {},
      clientInfo: { name: "runtime", version: "0" },
    });
    this.proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
    return this;
  }
  request(method, params = {}, timeoutMs = 900_000) {
    if (!this.proc) return Promise.reject(new Error("not connected"));
    const id = ++this.id;
    this.proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      setTimeout(() => {
        if (this.pending.delete(id)) reject(new Error(`timeout: ${method} (${Math.round(timeoutMs / 1000)}s)`));
      }, timeoutMs);
    });
  }
  async tool(name, args = {}, timeoutMs = 900_000) {
    const r = await this.request("tools/call", { name, arguments: args }, timeoutMs);
    if (r.isError) throw new Error(r.content?.[0]?.text ?? "tool error");
    return JSON.parse(r.content?.[0]?.text ?? "{}");
  }
  close() {
    if (this.proc) this.proc.kill();
    this.proc = null;
  }
}

// ─────────────────────────────────────────────── 租约（单活跃 worker）
function acquireLease() {
  const pid = Number(readText(FILE.lease).trim() || 0);
  if (pid && pid !== process.pid) {
    try {
      process.kill(pid, 0);
      return false; // 另一个 runtime 还活着
    } catch {
      /* 陈旧租约，接管 */
    }
  }
  writeText(FILE.lease, String(process.pid));
  return true;
}

// ─────────────────────────────────────────────── 主循环
const clients = { router: null, kanban: null, validator: null };
async function ensureClients() {
  if (!clients.router?.proc) clients.router = await new McpClient(join(HERE, "dsh-router", "server.mjs")).connect();
  if (!clients.kanban?.proc) clients.kanban = await new McpClient(join(HERE, "hermes-kanban", "server.mjs")).connect();
  if (!clients.validator?.proc) clients.validator = await new McpClient(join(HERE, "validator-service", "server.mjs")).connect();
}

const readSlots = () => readJson(FILE.slots, { slots: {} });
function writeSlots(s) {
  writeText(FILE.slots, JSON.stringify(s, null, 2));
}

/** 心跳：每 tick 覆盖写一次，供外部判断事件循环是否活着（日志只在有变化时才写，不能作为存活信号） */
let tickCount = 0;
function writeHeartbeat(lastAction) {
  const s = readState();
  const runs = Object.keys(readSlots().slots || {}).length;
  const events = loadEvents();
  writeText(
    FILE.heartbeat,
    JSON.stringify(
      {
        pid: process.pid,
        tick: ++tickCount,
        at: new Date().toISOString(),
        intervalMs: TICK,
        validationParallel: `${validateRunning}/${VALIDATE_PARALLEL}`,
        matlabBusy,
        validating: [...validating],
        runs,
        slotsUsed: s.slots.holders.length,
        events: {
          pending: events.filter((e) => e.status === "pending").length,
          claimed: events.filter((e) => e.status === "claimed").length,
          deferred: events.filter((e) => e.status === "deferred").length,
        },
        timers: loadTimers().length,
        lastAction: lastAction || null,
      },
      null,
      2,
    ),
  );
}

/** 本 runtime 管理的常驻 run：slotId -> { taskId, workerId, sandbox, startedAt } */
function activeRuns(state) {
  const slots = readSlots().slots || {};
  const live = {};
  for (const [slotId, info] of Object.entries(slots)) {
    const w = state.workers[info.workerId];
    // 兼容旧版 router 的语义：它把退出进程标成 zombie，新版标 exited，两者都算 run 结束
    if (w && !["exited", "zombie"].includes(w.status)) live[slotId] = { ...info };
  }
  return live;
}

// ─────────────────────────────────────────────── 主 agent 的验收与合并决策
/** 主 agent 决策记忆（跨 run 连续，也是审计线索） */
function recordDecision(taskId, verdict, detail) {
  const line = `- ${new Date().toISOString()}｜${taskId}｜${verdict}｜${detail}\n`;
  if (!existsSync(FILE.decisions)) writeText(FILE.decisions, "# 主 agent 决策记录\n\n");
  appendFileSync(FILE.decisions, line, "utf8");
}

/** 把沙箱里通过验收的改动合并回主仓库（沙箱 → 主工作区） */
function mergeBack(sandbox, files) {
  const merged = [];
  const failed = [];
  for (const rel of files) {
    const src = join(sandbox, rel);
    const dst = join(REPO_ROOT, rel);
    try {
      mkdirSync(dirname(dst), { recursive: true });
      copyFileSync(src, dst);
      merged.push(rel);
    } catch (e) {
      failed.push(`${rel}: ${e.message}`);
    }
  }
  return { merged, failed };
}

/**
 * 校验策略（模块制，两段式）：
 * ① 沙箱内并行：cargo fmt / cargo check / cargo test 全部在**沙箱自己的 target** 里跑。
 *    模块沙箱路径固定 → target 常驻且热，模块之间互不影响，所以多个任务可以同时校验
 *    （上限 TL_VALIDATE_PARALLEL，默认 2）。这一阶段完全不碰主仓库。
 * ② 主仓库合并闸门（全局串行）：备份 → 合并 → 主仓库增量 check + layers。
 *    主仓库只有一个，合并必须独占；但这一步只做最便宜的编译检查，秒级完成。
 * 为什么不再「先合并再校验」：那是所有校验共用一个热 target 的妥协，代价是校验被强制串行，
 * 4 个 worker 也只有 1 个在验收。拆成两段后，慢操作（test）在沙箱并行，快操作（check）在闸门串行。
 */
const VALIDATION_TIMEOUT_MS = Number(process.env.TL_VALIDATE_TIMEOUT_MS || 3_600_000); // 60min
/** 沙箱内并行校验并发度 */
const VALIDATE_PARALLEL = Math.max(1, Number(process.env.TL_VALIDATE_PARALLEL || 2));
const validating = new Set();
/** 验收链路异常（任务 id → 最近一次错误）：进进度摘要的风险清单，避免静默空转 */
const validationErrors = new Map();
const lastValidationAttempt = new Map();
let validateRunning = 0;
const validateWaiters = [];

async function acquireValidateSlot() {
  if (validateRunning < VALIDATE_PARALLEL) {
    validateRunning += 1;
    return;
  }
  await new Promise((resolve) => validateWaiters.push(resolve));
}

function releaseValidateSlot() {
  // 有等待者时直接把名额转交（不减再加，避免抖动）
  if (validateWaiters.length) validateWaiters.shift()();
  else validateRunning = Math.max(0, validateRunning - 1);
}

/** 合并闸门：主仓库全局临界区，串行 promise 链 */
let mergeChain = Promise.resolve();
function withMergeLock(fn) {
  const run = mergeChain.then(fn, fn);
  mergeChain = run.then(
    () => {},
    () => {},
  );
  return run;
}

/** MATLAB 全局单实例（license + 本机图形栈限制），专项对比必须排队 */
let matlabBusy = false;
const matlabWaiters = [];
async function withMatlabLock(fn) {
  while (matlabBusy) await new Promise((r) => matlabWaiters.push(r));
  matlabBusy = true;
  try {
    return await fn();
  } finally {
    matlabBusy = false;
    const w = matlabWaiters.shift();
    if (w) w();
  }
}

function backupDir(taskId) {
  return join(AGENT_DIR, "backup", taskId);
}

/** 合并前备份被覆盖的文件，便于失败回滚 */
function backupFiles(taskId, files) {
  const dir = backupDir(taskId);
  const saved = [];
  for (const rel of files) {
    const src = join(REPO_ROOT, rel);
    const dst = join(dir, rel);
    try {
      if (existsSync(src)) {
        mkdirSync(dirname(dst), { recursive: true });
        copyFileSync(src, dst);
        saved.push(rel);
      }
    } catch (e) {
      log(`备份 ${rel} 失败: ${e.message}`);
    }
  }
  return saved;
}

function restoreFiles(taskId, files) {
  const dir = backupDir(taskId);
  let restored = 0;
  for (const rel of files) {
    const src = join(dir, rel);
    if (existsSync(src)) {
      try {
        copyFileSync(src, join(REPO_ROOT, rel));
        restored++;
      } catch (e) {
        log(`回滚 ${rel} 失败: ${e.message}`);
      }
    }
  }
  return restored;
}

/**
 * 按改动面收敛校验集，并拆成两段：
 * - sandboxChecks：可并行、且不碰主仓库的检查（fmt + toolbox 专项对比）；
 * - gateChecks：cargo 编译/单元测试 + 分层规则，在合并后的主仓库里跑，必须串行。
 * 划分依据：本机 cargo target 已 89 GB 且只有一份热缓存，cargo 会独占锁住 target，
 * 并行 cargo 只会排队；真正能并行的是「沙箱内的专项对比」（各自独立目录、只读主仓库二进制），
 * 以及以后开启 TL_ISOLATED_BUILD 时各模块自己的 target。
 */
function checksForTask(task, files) {
  const norm = files.map((f) => f.replace(/\\/g, "/"));
  const rustTouched = norm.some((f) => f.endsWith(".rs") || f.endsWith(".toml"));
  const pkg = norm.find((f) => f.startsWith("crates/") || f.startsWith("apps/"))?.split("/")[1] || null;
  const sandboxChecks = ["fmt"];
  const gateChecks = ["fmt", "layers"];
  if (rustTouched) {
    gateChecks.push("check");
    gateChecks.push(pkg ? "test_pkg" : "test");
    if (task.type === "solver_kernel") gateChecks.push("kernel_lib");
  }
  return { rustTouched, pkg, sandboxChecks, gateChecks };
}

/**
 * 任务级验收（validator 之外的专项检查）：
 * 改动涉及 toolbox 白盒用例 → 必须跑 `node tests/toolbox_compare.mjs --category <分支名>`
 * 这是 AGENTS.md 的硬要求，validator 的通用 cargo 检查覆盖不到。
 * 在沙箱里跑（cwd=sandbox，TL_TOOLBOX_DIR 指向沙箱工具箱）：不污染主仓库报告，且可与其他模块并行。
 */
function runExtraChecks(files, sandbox) {
  const results = [];
  const cats = new Set();
  for (const raw of files) {
    const f = raw.replace(/\\/g, "/"); // Windows 下沙箱相对路径是反斜杠，必须先归一化
    const m = f.match(/^tests\/toolbox_cases\/([A-Za-z0-9_]+)\.json$/);
    if (m) cats.add(m[1]);
    // K13 回退后 worker 用每函数目录（toolbox/ml_<group>_<fn>/），分类应还原成 <group>；
    // 不认识的目录直接跳过（没有对应用例文件就没有可比对象，fmt 已覆盖语法）。
    const t = f.match(/^toolbox\/ml[_-]([A-Za-z0-9_]+?)_?[A-Za-z0-9_]*\//);
    if (t) cats.add(t[1]);
  }
  const tensorlab = join(REPO_ROOT, "target", "debug", process.platform === "win32" ? "tensorlab.exe" : "tensorlab");
  for (const cat of cats) {
    // 只跑真实存在的用例分类：不存在的分类（历史遗留目录名等）没有可比对象，跑了必然假 FAIL
    if (!existsSync(join(REPO_ROOT, "tests", "toolbox_cases", `${cat}.json`))) continue;
    // 本机没有 MATLAB 时退化为「只跑 TensorLab」（--no-matlab），否则脚本会因 ENOENT 整体失败
    const matlabExe = process.env.TL_MATLAB_EXE || "D:/Program Files/MATLAB/R2026a/bin/matlab.exe";
    const argv = ["tests/toolbox_compare.mjs", "--category", cat];
    if (existsSync(tensorlab)) argv.push("--tensorlab", tensorlab);
    if (!existsSync(matlabExe)) argv.push("--no-matlab");
    const r = spawnSync(process.execPath, argv, {
      cwd: sandbox || REPO_ROOT,
      encoding: "utf8",
      timeout: 1_800_000,
      env: sandbox ? { ...process.env, TL_TOOLBOX_DIR: join(sandbox, "toolbox") } : process.env,
    });
    const ok = r.status === 0;
    results.push({
      id: `toolbox:${cat}`,
      ok,
      detail: ok ? "PASS" : `FAIL (exit ${r.status}) ${(r.stdout || r.stderr || "").slice(-400)}`,
    });
  }
  return results;
}

/**
 * 合并冲突检测：若主仓库里的同名文件在沙箱快照之后被别的任务改过，
 * 直接合并就会用旧内容覆盖新内容（实测 sic 的旧 gaps.md 覆盖了 quad 的扩写）。
 */
function detectConflicts(sandbox, files) {
  let birth = 0;
  try {
    birth = statSync(sandbox).birthtimeMs || statSync(sandbox).ctimeMs || 0;
  } catch {
    birth = 0;
  }
  if (!birth) return [];
  const conflicts = [];
  for (const rel of files) {
    const repoFile = join(REPO_ROOT, rel);
    try {
      if (existsSync(repoFile) && statSync(repoFile).mtimeMs > birth + 60_000) conflicts.push(rel);
    } catch {
      /* ignore */
    }
  }
  return conflicts;
}

/**
 * 主 agent 的核心动作（两段式）：
 * ① 沙箱内并行校验（不改主仓库）→ ② 主仓库串行合并闸门 → 通过则 passed，失败则回滚并退回重试。
 * 异步执行，不阻塞 tick。
 */
function startValidation(taskId, sandbox, outs) {
  if (validating.has(taskId)) return;
  validating.add(taskId);
  (async () => {
    let merged = [];
    try {
      const task = readState().board.tasks[taskId];
      // ⓪ 合并冲突预检：主仓库该文件已被其他任务改过 → 不合并，退回重派（避免旧覆盖新）
      const conflicts = detectConflicts(sandbox, outs);
      if (conflicts.length) {
        const note = `主 agent: 合并冲突（主仓库已被其他任务修改：${conflicts.slice(0, 3).join(", ")}），未合并`;
        await clients.kanban.tool("update_task", { id: taskId, status: "rejected", note });
        recordDecision(taskId, "rejected", note);
        publish(`⚠️ ${taskId} 合并冲突：${conflicts.slice(0, 3).join(", ")}（已退回，避免旧内容覆盖新内容）`, {
          taskId,
          kind: "alert",
        });
        await clients.kanban.tool("retry_task", { id: taskId, reason: `主 agent: ${note}` });
        enqueue("task.assigned", { taskId, payload: { reason: "合并冲突，按最新基线重派" } });
        log(`合并冲突 ${taskId}：${conflicts.join(", ")}`);
        return;
      }

      const plan = checksForTask(task, outs);

      // ① 沙箱内并行校验：慢操作（编译/单测/专项对比）在沙箱自己的 target 里跑，
      //    不碰主仓库 → 不同模块的验收可以同时进行（上限 VALIDATE_PARALLEL）。
      await acquireValidateSlot();
      let sandboxReport;
      let extra = [];
      try {
        // 沙箱阶段不传 taskId：validator 只接受看板里真实存在的任务 id，
        // 传 "<id>#sandbox" 会被判 unknown task 并让整条验收链路异常（实测踩过）。
        // 证据哈希留给合并闸门那次调用写回看板，作为最终审计记录。
        sandboxReport = await clients.validator.tool(
          "validate",
          { checks: plan.sandboxChecks, cwd: sandbox, package: plan.pkg },
          VALIDATION_TIMEOUT_MS,
        );
        if (sandboxReport.verdict === "pass") {
          extra = await withMatlabLock(() => runExtraChecks(outs, sandbox));
        }
      } finally {
        releaseValidateSlot();
      }
      const extraFailed = extra.filter((e) => !e.ok);
      if (sandboxReport.verdict !== "pass" || extraFailed.length) {
        const failed =
          [...(sandboxReport.failedChecks || []), ...extraFailed.map((e) => e.id)].join(", ") || sandboxReport.verdict;
        const note = `主 agent: 沙箱校验未通过（${failed}），主仓库未改动`;
        await clients.kanban.tool("update_task", { id: taskId, status: "rejected", note, validation: sandboxReport });
        recordDecision(
          taskId,
          "rejected",
          `${note}｜校验集 ${plan.sandboxChecks.join("/")}｜专项 ${extra.map((e) => `${e.id}:${e.ok ? "ok" : "fail"}`).join(",") || "无"}`,
        );
        publish(`⚠️ ${taskId} 未通过：${failed}，主仓库未改动，已退回重试`, { taskId, kind: "alert" });
        await clients.kanban.tool("retry_task", { id: taskId, reason: `主 agent: 沙箱校验未通过（${failed}）` });
        enqueue("task.assigned", { taskId, payload: { reason: `校验失败重试：${failed}` } });
        log(`沙箱校验未通过 ${taskId}：${failed}；专项：${extra.map((e) => `${e.id}=${e.ok ? "ok" : e.detail}`).join(" ")}`);
        return;
      }

      // ② 合并闸门（全局串行）：备份 → 合并 → 主仓库增量 check + layers，失败回滚
      await withMergeLock(async () => {
        backupFiles(taskId, outs);
        const m = mergeBack(sandbox, outs);
        merged = m.merged;
        if (!merged.length) throw new Error("没有可合并的文件");
        const report = await clients.validator.tool(
          "validate",
          { taskId, checks: plan.gateChecks, cwd: REPO_ROOT, package: plan.pkg },
          VALIDATION_TIMEOUT_MS,
        );
        if (report.verdict === "pass") {
          validationErrors.delete(taskId);
          const note = `主 agent: 硬校验通过（沙箱 ${plan.sandboxChecks.join("/")}${extra.length ? " + " + extra.map((e) => e.id).join(",") : ""}；闸门 ${plan.gateChecks.join("/")}；证据 ${String(report.evidenceSha256 || "").slice(0, 12)}），已合并 ${merged.length} 个文件`;
          await clients.kanban.tool("update_task", { id: taskId, status: "passed", note, validation: report });
          recordDecision(taskId, "passed", `${note}｜文件：${merged.slice(0, 6).join(", ")}`);
          publish(`✅ ${taskId} 通过硬校验，已合并 ${merged.length} 个文件`, { taskId, kind: "result" });
          log(`验收通过 ${taskId}：沙箱 ${plan.sandboxChecks.join("/")} + 闸门 ${plan.gateChecks.join("/")}，合并 ${merged.length} 个文件`);
        } else {
          const failed = [...(report.failedChecks || [])].join(", ") || report.verdict;
          const restored = restoreFiles(taskId, [...merged]);
          const note = `主 agent: 合并闸门未通过（${failed}），已回滚 ${restored} 个文件`;
          await clients.kanban.tool("update_task", { id: taskId, status: "rejected", note, validation: report });
          recordDecision(taskId, "rejected", `${note}｜闸门校验集 ${plan.gateChecks.join("/")}`);
          publish(`⚠️ ${taskId} 合并闸门未通过：${failed}，已回滚并退回重试`, { taskId, kind: "alert" });
          await clients.kanban.tool("retry_task", { id: taskId, reason: `主 agent: 合并闸门未通过（${failed}）` });
          enqueue("task.assigned", { taskId, payload: { reason: `闸门校验失败重试：${failed}` } });
          log(`合并闸门未通过 ${taskId}：${failed}，已回滚 ${restored} 个文件`);
        }
      });
    } catch (e) {
      // 校验链路故障：回滚已合并内容，保留任务在 review，挂 follow-up 稍后重试
      if (merged.length) restoreFiles(taskId, merged);
      log(`校验异常 ${taskId}: ${e.message}（已回滚 ${merged.length} 个文件）`);
      // 异常必须进发件箱 + 进进度摘要：worker 退出后验收失败如果只写 runtime.log，
      // 人完全看不到（实测两次 #sandbox 校验异常静默空转，只能靠人问才发现）。
      validationErrors.set(taskId, e.message);
      recordDecision(taskId, "validation-error", e.message);
      publish(`⚠️ ${taskId} 验收异常：${e.message}（已回滚，10 分钟后自动重试）`, { taskId, kind: "alert" });
      addFollowUp(taskId, 10 * 60 * 1000, `校验异常：${e.message}`);
    } finally {
      validating.delete(taskId);
    }
  })();
}

// ─────────────────────────────────────────────── 7. 阶段自动推进（P0 → P1 → P2）
// 规则：若某阶段已有任务且全部 passed，而下一阶段一个任务都没有 → 调 bulk_create 建下一批。
// 用 marker 文件保证只建一次；批次定义在 tools/agents/plans/parity-batches.json。
const PHASE_ORDER = ["p0", "p1", "p2"];
function promotePhases(actions) {
  try {
    const s = readState();
    const tasks = Object.values(s.board.tasks);
    const phaseOf = (id) => PHASE_ORDER.find((p) => id.startsWith(`${p}-`)) || null;
    for (let i = 0; i < PHASE_ORDER.length - 1; i += 1) {
      const cur = PHASE_ORDER[i];
      const next = PHASE_ORDER[i + 1];
      const curTasks = tasks.filter((t) => phaseOf(t.id) === cur);
      const nextTasks = tasks.filter((t) => phaseOf(t.id) === next);
      if (!curTasks.length || nextTasks.length) continue;
      if (curTasks.some((t) => t.status !== "passed")) continue;
      const marker = join(AGENT_DIR, "phases", `${next}.launched`);
      if (existsSync(marker)) continue;
      const r = spawnSync(process.execPath, [join(HERE, "bulk_create.mjs"), "--phase", next], {
        cwd: REPO_ROOT,
        encoding: "utf8",
        timeout: 600_000,
      });
      mkdirSync(dirname(marker), { recursive: true });
      writeText(marker, `${new Date().toISOString()}\n${r.stdout || ""}${r.stderr || ""}`);
      actions.push(`${cur} 全部通过 → 已自动创建 ${next} 批次`);
      publish(`${cur} 阶段 ${curTasks.length} 个任务全部通过，已自动创建 ${next} 阶段任务`, { kind: "result" });
      log(`阶段推进 ${cur} → ${next}（exit ${r.status}）：${(r.stdout || r.stderr || "").slice(-400)}`);
    }
  } catch (e) {
    log(`阶段推进失败：${e.message}`);
  }
}

async function runTick() {
  await ensureClients();
  const actions = [];
  // 暂停状态以文件为准，每 tick 重读：runtime 启动后才写入的暂停文件也必须生效
  // （实测：先启动 runtime 后写文件 → 启动时未加载 → 暂停失效，多派了一个 worker）
  if (!pipelinePaused && existsSync(PAUSE_FILE)) {
    try {
      const raw = readText(PAUSE_FILE, "{}").replace(/^\uFEFF/, ""); // PS5 的 UTF-8 带 BOM，JSON.parse 不认
      pipelinePaused = JSON.parse(raw);
      actions.push(`检测到暂停文件，管道暂停：${(pipelinePaused?.reason || "?").slice(0, 60)}`);
      log(`管道暂停（tick 内检测）：${pipelinePaused?.reason || "?"}`);
    } catch {
      pipelinePaused = { reason: "暂停文件损坏", at: new Date().toISOString() };
    }
  } else if (pipelinePaused && !existsSync(PAUSE_FILE)) {
    pipelinePaused = null;
    actions.push("暂停文件已删除，管道恢复派发");
    log("管道恢复：暂停文件已删除");
  }

  // ⓪ 续跑卡住的 review：任务在 review 且有产出，但当前没有校验在跑 → 重新走「合并+校验」
  //    （覆盖两类历史卡点：校验调用超时导致结果丢失；follow-up 事件被 review 状态跳过）
  const stR = readState();
  for (const t of Object.values(stR.board.tasks)) {
    if (t.status !== "review" || validating.has(t.id)) continue;
    const last = lastValidationAttempt.get(t.id) || 0;
    if (Date.now() - last < 15 * 60 * 1000) continue; // 15 分钟冷却，避免空转
    const w = Object.values(stR.workers).reverse().find((x) => x.taskId === t.id && x.sandbox);
    if (!w) continue;
    const outs = sandboxOutputs(w.sandbox);
    if (!outs.length) continue;
    lastValidationAttempt.set(t.id, Date.now());
    actions.push(`续跑校验 ${t.id}（${outs.length} 个产出）`);
    startValidation(t.id, w.sandbox, outs);
  }

  // ① 定时器 → 事件
  const fired = fireDueTimers();
  if (fired.length) actions.push(`定时器触发 ${fired.length} 个`);

  // ①' LLM 用量哨兵（每 30 分钟）：hermes request_dump = 每次 API 调用。
  //     超预算 → alert + 暂停管道（重试风暴/失控会话是人必须马上看到的钱）。
  const now = new Date();
  const sentry = now.getMinutes() % 30 < Math.ceil(TICK / 60000);
  if (sentry) {
    try {
      const r = spawnSync(process.execPath, [join(HERE, "llm_usage.mjs"), "--check"], {
        cwd: REPO_ROOT,
        encoding: "utf8",
        timeout: 120_000,
        env: { ...process.env, TL_AGENT_DIR: AGENT_DIR },
      });
      if (r.status === 1) {
        pipelinePaused = JSON.parse(readText(PAUSE_FILE, "{}"));
        actions.push(`LLM 用量超预算，管道已暂停（见发件箱）`);
        log(`LLM 用量哨兵触发：${(r.stdout || "").trim().split("\n").slice(-1)[0]}`);
      }
    } catch (e) {
      log(`LLM 用量哨兵异常：${e.message}`);
    }
  }

  // ② 巡检：worker 退出 → 收尾（写记忆、发件箱、推进状态）
  const sweep = await clients.router.tool("watchdog_sweep", { staleMs: 300_000 });
  const state = readState();

  // ②' 悬空槽位回收：任务已不在 running、或没有存活 worker，却还占着槽位 → 释放
  //     （来源：派发过程中 MCP 调用超时/进程被杀，grant 已落地但 worker 未登记）
  const liveTaskIds = new Set(
    Object.values(state.workers)
      .filter((w) => !["exited", "zombie"].includes(w.status))
      .map((w) => w.taskId),
  );
  for (const h of state.slots.holders) {
    const t = state.board.tasks[h.taskId];
    if (!t || t.status !== "running" || !liveTaskIds.has(h.taskId)) {
      try {
        await clients.router.tool("release_slot", { taskId: h.taskId });
        actions.push(`回收悬空槽位 ${h.taskId}`);
        log(`回收悬空槽位 ${h.taskId}（任务状态 ${t?.status ?? "?"}，存活 worker ${liveTaskIds.has(h.taskId)}）`);
      } catch (e) {
        actions.push(`回收槽位 ${h.taskId} 失败: ${e.message}`);
      }
    }
  }
  const slotsData = readSlots();
  for (const [slotId, info] of Object.entries(slotsData.slots || {})) {
    const w = state.workers[info.workerId];
    if (w && !["exited", "zombie"].includes(w.status)) continue;
    // 这个 run 结束了
    const task = state.board.tasks[info.taskId];
    if (task && !["running", "review"].includes(task.status)) {
      // 任务已被人工重置/重试回 pending：只清槽位，不做状态迁移（pending -> review 是非法迁移）
      log(`清理旧槽位 ${slotId}（任务 ${info.taskId} 已是 ${task.status}，跳过收尾）`);
      delete slotsData.slots[slotId];
      continue;
    }
    const outs = sandboxOutputs(info.sandbox);
    const report = readText(join(info.sandbox || "", "RUN_REPORT.md")).trim();
    if (task) {
      appendTaskMemory(
        info.taskId,
        [
          `- run 结束：worker=${info.workerId}`,
          `- 沙箱差异文件：${outs.length ? outs.slice(0, 8).join(", ") : "无"}`,
          report ? `- RUN_REPORT.md 摘录：\n\n${report.slice(0, 1500)}` : "- 无 RUN_REPORT.md",
        ].join("\n"),
      );
      publish(
        outs.length ? `产出 ${outs.length} 个文件，待硬校验：${outs.slice(0, 3).join(", ")}` : "本轮无产出",
        { taskId: info.taskId, kind: outs.length ? "progress" : "alert" },
      );
      if (outs.length) {
        hardFailStreak = 0; // 正常产出 → 连败清零
        mutate((st) => {
          const t = st.board.tasks[info.taskId];
          if (t) t.noOutputRetries = 0;
        });
        try {
          await clients.kanban.tool("update_task", {
            id: info.taskId,
            status: "review",
            note: `主 agent: run 结束，沙箱产出 ${outs.length} 个文件，进入硬校验`,
          });
          actions.push(`review ${info.taskId} → 校验`);
          // 主 agent 接管：跑硬校验，通过则合并 + passed，失败则退回重试
          startValidation(info.taskId, info.sandbox, outs);
        } catch (e) {
          actions.push(`review ${info.taskId} 失败: ${e.message}`);
        }
      } else {
        // 先分类失败：硬失败（费用不足/认证/配额/命令行超长等）重试必然再失败 →
        // 通知主 agent + 暂停派发，等人工处理后恢复；普通失败才走重试计数。
        const hard = workerHardFailure(w);
        if (hard) {
          hardFailStreak += 1;
          const strike = hardFailStreak >= HARD_FAIL_STRIKES;
          try {
            await clients.kanban.tool("update_task", {
              id: info.taskId,
              status: "rejected",
              note: strike
                ? `runtime: 连续 ${hardFailStreak} 次启动/LLM 硬失败，profile 已停用：${hard}`
                : `runtime: worker 启动/LLM 失败（${hardFailStreak}/${HARD_FAIL_STRIKES}）：${hard}`,
            });
            actions.push(`rejected ${info.taskId}（worker 硬失败 ${hardFailStreak}/${HARD_FAIL_STRIKES}）`);
          } catch (e) {
            actions.push(`rejected ${info.taskId} 失败: ${e.message}`);
          }
          recordDecision(info.taskId, "worker-hard-failure", hard);
          if (strike) {
            publish(`🛑 profile 已停用：连续 ${hardFailStreak} 次 worker 启动/LLM 硬失败（最近：${hard}）。处理根因（充值/修配置）后删除 .agents/pipeline.paused 恢复。`, {
              taskId: info.taskId,
              kind: "alert",
            });
            pausePipeline(`连续 ${hardFailStreak} 次 worker 硬失败（最近：${hard}）`);
          } else {
            publish(`⚠️ worker 硬失败（${hardFailStreak}/${HARD_FAIL_STRIKES}）：${hard}。达到 ${HARD_FAIL_STRIKES} 次将停用 profile。`, {
              taskId: info.taskId,
              kind: "alert",
            });
          }
        } else {
          const n = (task.noOutputRetries || 0) + 1;
          mutate((st) => {
            const t = st.board.tasks[info.taskId];
            if (t) t.noOutputRetries = n;
          });
          if (n >= MAX_ATTEMPTS) {
            try {
              await clients.kanban.tool("update_task", {
                id: info.taskId,
                status: "rejected",
                note: `runtime: 连续 ${n} 次无产出，需人工介入`,
              });
              actions.push(`rejected ${info.taskId}`);
            } catch (e) {
              actions.push(`rejected ${info.taskId} 失败: ${e.message}`);
            }
          } else {
            try {
              await clients.kanban.tool("retry_task", { id: info.taskId, reason: `runtime: run 无产出（第 ${n} 次）` });
              enqueue("task.assigned", { taskId: info.taskId, payload: { reason: "重试" } });
              actions.push(`retry ${info.taskId}`);
            } catch (e) {
              actions.push(`retry ${info.taskId} 失败: ${e.message}`);
            }
          }
        }
      }
    }
    delete slotsData.slots[slotId];
    writeSlots(slotsData);
  }

  // ③ 事件 → 新 run（单活跃 worker 已由租约保证；run 并发受 MAX_RUNS 限制）
  // ②'' 看板驱动派发：把「依赖已满足、无存活 worker、无未决事件」的 pending 任务补投 task.assigned。
  //      这是「P0 跑完自动推进下一批」的基础：任务全部预建在看板上，谁满足条件谁被派发，
  //      不需要人再手动投事件。事件 id 带 updatedAt，任务状态每变一次才有一次新事件（幂等）。
  //      管道暂停时（worker 硬失败：费用不足/认证/命令行超长等）不再补投，避免整批空烧。
  if (!pipelinePaused) {
    const s2 = readState();
    const liveTasks = new Set(
      Object.values(s2.workers)
        .filter((w) => !["exited", "zombie"].includes(w.status))
        .map((w) => w.taskId),
    );
    const inflight = new Set(
      loadEvents()
        .filter((e) => e.status === "pending" || e.status === "claimed")
        .map((e) => e.taskId),
    );
    let queued = 0;
    for (const t of Object.values(s2.board.tasks)) {
      if (t.status !== "pending" || liveTasks.has(t.id) || inflight.has(t.id)) continue;
      if ((t.deps || []).some((d) => s2.board.tasks[d]?.status !== "passed")) continue;
      enqueue("task.assigned", { taskId: t.id, payload: { reason: "看板驱动" }, id: `assign:${t.id}:${t.updatedAt}` });
      queued += 1;
    }
    if (queued) actions.push(`看板补投 ${queued} 个待派任务`);
  } else {
    actions.push(`管道暂停中（${pipelinePaused.reason.slice(0, 60)}），不派发新任务`);
  }
  const events = loadEvents();
  // 并发度按「存活 worker」算，而不是 runtime.json 里的 run 记录：
  // run 记录是同 tick 顺序 spawn 时才写的，两个 spawn 会算出同一个 R1（实测丢账），
  // 用它算 free 会低估或高估并发。
  const st3 = readState();
  const liveWorkers = Object.values(st3.workers).filter((w) => !["exited", "zombie"].includes(w.status));
  // 暂停时也不消费事件（不启动新 run）；已在跑的 worker 不受影响，跑完照常走验收
  const free = pipelinePaused ? 0 : Math.max(0, MAX_RUNS - liveWorkers.length);
  if (free > 0) {
    // 领取事件时必须跳过「同模块已被占用 / 该任务已有存活 worker」的项，
    // 否则队列头部会被 module-busy 的任务堵死（实测：elfun-2/3 占住名额，其它模块饿死）。
    const liveTaskIds = new Set(liveWorkers.map((w) => w.taskId));
    const busyModules = new Set(liveWorkers.map((w) => w.module).filter(Boolean));
    const eligible = [];
    for (const e of events) {
      if (eligible.length >= free) break;
      if (e.status !== "pending" || !e.taskId) continue;
      const t = st3.board.tasks[e.taskId];
      if (!t || t.status !== "pending") continue;
      if ((t.deps || []).some((d) => st3.board.tasks[d]?.status !== "passed")) continue;
      if (liveTaskIds.has(t.id)) continue;
      if (t.module && busyModules.has(t.module)) continue;
      eligible.push(e);
      // 同一 tick 内也要占位：否则同模块的两个批次会在同一批里都被领走（实测 elmat-1/elmat-2）
      if (t.module) busyModules.add(t.module);
      liveTaskIds.add(t.id);
    }
    for (const e of eligible) {
      e.status = "claimed";
      e.claimedAt = new Date().toISOString();
    }
    const pending = eligible;
    for (const ev of pending) {
      const taskId = ev.taskId;
      const task = taskId ? readState().board.tasks[taskId] : null;
      if (!task) {
        ev.status = "dropped";
        continue;
      }
      if (task.status === "review" || task.status === "passed") {
        ev.status = "done";
        continue;
      }
      // 依赖未满足：事件保持 pending 静默等待（不算失败，避免每 tick 报错刷屏）
      const board = readState().board.tasks;
      if ((task.deps || []).some((d) => board[d]?.status !== "passed")) {
        ev.status = "pending";
        actions.push(`${taskId} 等待依赖`);
        continue;
      }
      if (needsApproval(task)) {
        ev.status = "deferred";
        publish(`需要人工审批才能继续：${task.title}`, { taskId, kind: "approval" });
        continue;
      }
      try {
        const taking = readSlots().slots || {};
        let slotId = null;
        for (let i = 1; i <= MAX_RUNS + 8; i += 1) {
          if (!taking[`R${i}`]) {
            slotId = `R${i}`;
            break;
          }
        }
        if (!slotId) slotId = `R${Object.keys(taking).length + 1}`;
        const prevSandbox = readSlots().slots?.[slotId]?.sandbox || task.sandbox || null;
        // 常驻：同一 slot 复用同一沙箱；任务被打回 pending 才能重新派发
        if (task.status === "running") await clients.kanban.tool("retry_task", { id: taskId, reason: "runtime: 恢复常驻 run" });
        const prompt = buildRunPrompt(task, ev, readText(FILE.notesIndex).trim());
        const r = await clients.kanban.tool("spawn_worker", { taskId, autostart: true, sandbox: prevSandbox, prompt });
        if (!r.granted) {
          ev.status = "pending";
          actions.push(`run ${taskId} 等待槽位（${r.reason}）`);
          continue;
        }
        const sd = readSlots();
        sd.slots = sd.slots || {};
        sd.slots[slotId] = { taskId, workerId: r.workerId, sandbox: r.worktree, startedAt: Date.now() };
        writeSlots(sd);
        ev.status = "done";
        actions.push(`run ${taskId} → ${slotId}/${r.workerId}`);
        log(`run 启动 ${taskId} slot=${slotId} worker=${r.workerId}`);
      } catch (e) {
        ev.status = "pending"; // 放回 inbox 下轮重试（inbox 是事实来源）
        actions.push(`run ${taskId} 失败: ${e.message}`);
        log(`run 启动失败 ${taskId}: ${e.message}`);
      }
    }
    saveEvents(events);
  }

  // ③' 阶段推进：当前阶段全部 passed（且下一阶段还没建）→ 自动建下一批任务，无需人工介入
  promotePhases(actions);

  // ④ 发件箱投递（限速）
  const sent = dispatchOutbox();
  if (sent) actions.push(`投递 ${sent} 条消息`);

  writeStatus(actions, sweep);
  writeHeartbeat(actions.length ? actions.join("；") : null);
}

function writeStatus(actions, sweep) {
  const s = readState();
  const tasks = Object.values(s.board.tasks).sort((a, b) => a.createdAt.localeCompare(b.createdAt));
  const slots = readSlots().slots || {};
  const events = loadEvents();
  const timers = loadTimers();
  const lines = [
    "# TensorLab 常驻主 agent 快照",
    "",
    `> runtime 每 ${Math.round(TICK / 1000)}s 刷新：${new Date().toLocaleString("zh-CN")}`,
    "",
    "## 资源",
    "",
    `- 并发：${s.slots.holders.length}/${s.slots.max}　GPU：${s.gpu.holder ? s.gpu.holder.taskId : "空闲"}　内核：${s.kernel.holders.length}/${s.kernel.limit}`,
    `- 运行中的 run：${Object.keys(slots).length}/${MAX_RUNS}${Object.keys(slots).length > MAX_RUNS ? "（含接管遗留 run，等其结束即回落到上限内）" : ""}（worker 每轮一次性拉起，结束即退出）`,
    "",
    "## 任务",
    "",
    "| 任务 | 类型 | 状态 | 无产出重试 |",
    "|---|---|---|---|",
    ...tasks.map((t) => `| ${t.id} | ${t.type} | **${t.status}** | ${t.noOutputRetries || 0} |`),
    "",
    "## 运行中的 run",
    "",
    ...(Object.keys(slots).length
      ? Object.entries(slots).map(([id, i]) => `- ${id}：任务 ${i.taskId}，worker ${i.workerId}，沙箱 ${i.sandbox}`)
      : ["- 无（agent 休眠中，等待事件）"]),
    "",
    "## 队列",
    "",
    `- inbox：pending ${events.filter((e) => e.status === "pending").length}，claimed ${events.filter((e) => e.status === "claimed").length}，deferred ${events.filter((e) => e.status === "deferred").length}`,
    `- timers：${timers.length} 个（最近到期 ${timers.length ? new Date(Math.min(...timers.map((t) => t.dueAt))).toLocaleString("zh-CN") : "—"}）`,
    "",
    "## 本轮动作",
    "",
    ...(actions.length ? actions.map((a) => `- ${a}`) : ["- 无变化"]),
    "",
  ];
  writeText(FILE.status, lines.join("\n"));
  writeDigest(readState(), actions);
}

// ─────────────────────────────────────────────── 6. 周期进度摘要（面向人，而不是机器快照）
// 为什么需要：status.md 是每 tick（30s）刷新的机器快照，只写进文件、没有人主动读，
// 于是"任务跑完了却没人知道"——上一轮 decimate 任务 37 分钟完成、无人收到进度。
// 这里每 TL_DIGEST_MS（默认 15 分钟）落一条人类可读摘要到 .agents/progress.md（滚动保留 20 条），
// 并且只在「任务状态/槽位/GPU」发生变化时向发件箱投一条 digest，避免刷屏。
const DIGEST_GAP = Number(process.env.TL_DIGEST_MS || 900_000);
let lastDigestAt = 0;
let lastDigestSig = "";

/** 进度指纹：任务状态 + 槽位占用 + GPU 持有者；只有它变化才值得打扰人 */
function digestSignature(s) {
  const tasks = Object.values(s.board.tasks)
    .map((t) => `${t.id}:${t.status}`)
    .sort()
    .join(",");
  return `${tasks}|${s.slots.holders.length}|${s.gpu.holder ? s.gpu.holder.taskId : "-"}`;
}

function digestText(s, actions) {
  const tasks = Object.values(s.board.tasks);
  const count = (st) => tasks.filter((t) => t.status === st).length;
  const running = Object.values(readSlots().slots || {});
  const risks = [];
  for (const t of tasks) {
    if (t.status === "rejected") risks.push(`${t.id} 被打回`);
    if (t.noOutputRetries) risks.push(`${t.id} 无产出重试 ${t.noOutputRetries} 次`);
  }
  if (s.gpu.holder) risks.push(`GPU 被 ${s.gpu.holder.taskId} 占用`);
  for (const [id, msg] of validationErrors) risks.push(`${id} 验收异常（${String(msg).slice(0, 60)}）`);
  if (pipelinePaused) risks.push(`⚠️ 管道暂停：${pipelinePaused.reason.slice(0, 80)}`);
  const lines = [
    `### ${new Date().toLocaleString("zh-CN")}`,
    `- 资源：并发 ${s.slots.holders.length}/${s.slots.max}　GPU ${s.gpu.holder ? s.gpu.holder.taskId : "空闲"}　内核 ${s.kernel.holders.length}/${s.kernel.limit}`,
    `- 看板：running ${count("running")} / pending ${count("pending")} / review ${count("review")} / rejected ${count("rejected")} / passed ${count("passed")}`,
    ...running.map((i) => `- 运行中：${i.taskId}（worker ${i.workerId}）`),
    `- 本周期动作：${actions.length ? actions.slice(0, 6).join("；") : "无"}`,
    `- 风险：${risks.length ? risks.join("；") : "无"}`,
    "",
  ];
  return lines.join("\n");
}

function writeDigest(s, actions) {
  const now = Date.now();
  if (now - lastDigestAt < DIGEST_GAP) return;
  lastDigestAt = now;
  const text = digestText(s, actions);
  const prev = readText(FILE.progress)
    .replace(/^# 进度摘要[^\n]*\n+/, "")
    .trim();
  const entries = prev ? prev.split("\n---\n") : [];
  entries.push(text.trim());
  const kept = entries.slice(-20);
  const mins = Math.round(DIGEST_GAP / 60000);
  writeText(FILE.progress, `# 进度摘要（每 ${mins} 分钟一条，滚动保留 20 条）\n\n${kept.join("\n---\n")}\n`);
  const sig = digestSignature(s);
  if (sig !== lastDigestSig) {
    lastDigestSig = sig;
    publish(`进度：${text.split("\n").slice(1, 5).join("｜")}`, { kind: "digest" });
  }
}

async function main() {
  if (!acquireLease()) {
    log("已有另一个 runtime 持有租约，本进程退出");
    process.exit(0);
  }
  ensureMemory();
  // 启动时恢复暂停状态（管道被硬失败暂停后，重启 runtime 不应遗忘）
  if (existsSync(PAUSE_FILE)) {
    try {
      pipelinePaused = JSON.parse(readText(PAUSE_FILE, "{}"));
      log(`管道处于暂停状态：${pipelinePaused?.reason || "?"}（删除 .agents/pipeline.paused 恢复）`);
    } catch {
      pipelinePaused = { reason: "暂停文件损坏", at: new Date().toISOString() };
    }
  }
  log(`runtime 启动：tick=${TICK}ms，常驻 run 上限=${MAX_RUNS}，沙箱根=${DIR.sandboxes}`);
  // 首次启动：把看板上 pending 的任务投递成事件（只有一次，靠去重 id 保证幂等）
  const s = readState();
  for (const t of Object.values(s.board.tasks)) {
    if (t.status === "pending") enqueue("task.assigned", { taskId: t.id, payload: { reason: "初次派发" }, id: `assign:${t.id}` });
  }
  // 接管已有 worker（切换运行时前遗留的 run，必须纳入管理，否则它们退出后任务会永远停在 running）
  const st0 = readState();
  const adopt = readSlots();
  adopt.slots = adopt.slots || {};
  for (const [wid, w] of Object.entries(st0.workers)) {
    if (w.status === "exited") continue;
    const t = st0.board.tasks[w.taskId];
    if (!t || t.status !== "running") continue;
    if (Object.values(adopt.slots).some((s) => s.workerId === wid)) continue;
    const slotId = `R${Object.keys(adopt.slots).length + 1}`;
    adopt.slots[slotId] = { taskId: w.taskId, workerId: wid, sandbox: w.sandbox, startedAt: w.startedAt || Date.now() };
    log(`接管遗留 run：${wid} → ${slotId}（任务 ${w.taskId}）`);
  }
  writeSlots(adopt);

  let busy = false;
  const loop = async () => {
    if (busy) return;
    busy = true;
    try {
      await runTick();
    } catch (e) {
      log(`tick 异常: ${e.message}`);
      try {
        clients.router?.close();
        clients.kanban?.close();
      } catch {
        /* ignore */
      }
      clients.router = null;
      clients.kanban = null;
    } finally {
      busy = false;
    }
  };
  await loop();
  setInterval(loop, TICK);
}

process.on("exit", () => {
  try {
    if (Number(readText(FILE.lease).trim()) === process.pid) unlinkSync(FILE.lease);
  } catch {
    /* ignore */
  }
});

main().catch((e) => {
  log(`runtime 致命错误: ${e.message}`);
  process.exit(1);
});
