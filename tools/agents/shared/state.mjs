// 跨进程共享状态（dsh-router / hermes-kanban / validator-service 共用）。
//
// 设计取舍：不引入数据库/守护进程，只用「一个 JSON 文件 + 文件锁 + 原子 rename」。
// 三个 MCP 服务各自是独立进程（Trae 分别拉起），通过该文件协调槽位、GPU 信号量、
// 看板与事件流；锁是 O_EXCL 创建锁文件，天然跨进程。
import {
  closeSync,
  existsSync,
  mkdirSync,
  openSync,
  readFileSync,
  renameSync,
  statSync,
  unlinkSync,
  writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

/** 仓库根（tools/agents/shared/ → ../../../） */
export const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..", "..", "..");
export const AGENT_DIR = process.env.TL_AGENT_DIR || join(REPO_ROOT, ".agents");
const STATE_PATH = join(AGENT_DIR, "state.json");
const LOCK_PATH = join(AGENT_DIR, "state.lock");
const LOCK_STALE_MS = 30_000;

/** 调度规则（与 README 一致；可用环境变量覆盖上限） */
export const POLICY = {
  maxConcurrentChildren: Number(process.env.TL_MAX_CHILDREN || 4),
  gpuLimit: Number(process.env.TL_GPU_LIMIT || 1),
  kernelLimit: Number(process.env.TL_KERNEL_LIMIT || 1),
  // 优先级越大越先出队；内核任务最低
  priority: { ui: 30, plugin: 30, io: 20, solver_kernel: 10 },
  kernelTags: ["solver_kernel"],
  gpuTags: ["gpu_sim"],
};

export function defaultState() {
  return {
    version: 1,
    seq: 0,
    board: { tasks: {} }, // id -> task
    slots: { max: POLICY.maxConcurrentChildren, holders: [] }, // {taskId, tag, owner, since}
    gpu: { limit: POLICY.gpuLimit, holder: null }, // {taskId, owner, since}
    kernel: { limit: POLICY.kernelLimit, holders: [] },
    queue: [], // {taskId, tag, priority, enqueuedAt}
    events: [], // {seq, type, taskId, payload, at}
    workers: {}, // workerId -> {taskId, status, pid, startedAt, lastHeartbeat, worktree}
  };
}

function ensureDir() {
  if (!existsSync(AGENT_DIR)) mkdirSync(AGENT_DIR, { recursive: true });
}

function sleepSync(ms) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

function acquireLock(timeoutMs = 10_000) {
  ensureDir();
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    try {
      const fd = openSync(LOCK_PATH, "wx");
      writeFileSync(fd, String(process.pid));
      closeSync(fd);
      return;
    } catch (err) {
      if (err.code !== "EEXIST") throw err;
      // 陈旧锁（进程崩溃残留）：超过阈值直接删除
      try {
        const age = Date.now() - statSync(LOCK_PATH).mtimeMs;
        if (age > LOCK_STALE_MS) {
          unlinkSync(LOCK_PATH);
          continue;
        }
      } catch {
        continue; // 锁刚被释放
      }
      if (Date.now() > deadline) throw new Error("state lock timeout (another agent holds .agents/state.lock)");
      sleepSync(25);
    }
  }
}

function releaseLock() {
  try {
    unlinkSync(LOCK_PATH);
  } catch {
    /* already released */
  }
}

/** 读取状态（不存在则返回 defaultState） */
export function readState() {
  if (!existsSync(STATE_PATH)) return defaultState();
  try {
    const raw = readFileSync(STATE_PATH, "utf8");
    const parsed = JSON.parse(raw);
    return { ...defaultState(), ...parsed };
  } catch {
    return defaultState();
  }
}

function writeState(state) {
  ensureDir();
  const tmp = `${STATE_PATH}.${process.pid}.tmp`;
  writeFileSync(tmp, JSON.stringify(state, null, 2), "utf8");
  renameSync(tmp, STATE_PATH); // 原子替换
}

/**
 * 事务性修改状态：加锁 → 读 → fn(state) → 写 → 解锁。
 * fn 的返回值会作为 mutate 的返回值透出。
 */
export function mutate(fn) {
  acquireLock();
  try {
    const state = readState();
    const out = fn(state);
    writeState(state);
    return out;
  } finally {
    releaseLock();
  }
}

export function nextSeq(state) {
  state.seq = (state.seq || 0) + 1;
  return state.seq;
}

export function emit(state, type, taskId, payload = {}) {
  const ev = {
    seq: nextSeq(state),
    type,
    taskId: taskId ?? null,
    payload,
    at: new Date().toISOString(),
  };
  state.events.push(ev);
  // 只保留最近 2000 条，防止无限增长
  if (state.events.length > 2000) state.events.splice(0, state.events.length - 2000);
  return ev;
}

export function taskTypePriority(type) {
  return POLICY.priority[type] ?? 20;
}
