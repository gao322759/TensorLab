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

/** pid 存活判定：true=在跑 / false=已退出 / null=没有 pid 可查 */
export function pidAlive(pid) {
  if (!pid) return null;
  try {
    process.kill(pid, 0);
    return true;
  } catch {
    return false;
  }
}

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
      writeFileSync(fd, JSON.stringify({ pid: process.pid, at: Date.now() }));
      closeSync(fd);
      return;
    } catch (err) {
      if (err.code !== "EEXIST") throw err;
      // 陈旧锁判定：① 锁龄超阈值（进程崩溃残留）；② 锁里记的持有者 pid 已退出
      let stale = false;
      try {
        if (Date.now() - statSync(LOCK_PATH).mtimeMs > LOCK_STALE_MS) {
          stale = true;
        } else {
          const info = JSON.parse(readFileSync(LOCK_PATH, "utf8"));
          // 同 pid 不算陈旧：那是本进程自己重入，宁可超时报错也不要静默破坏状态
          stale = Number.isFinite(info.pid) && info.pid !== process.pid && pidAlive(info.pid) === false;
        }
      } catch {
        continue; // 锁文件正在写入/刚被释放，重试
      }
      if (stale) {
        try {
          unlinkSync(LOCK_PATH);
        } catch {
          /* 别人先删掉了 */
        }
        continue;
      }
      if (Date.now() > deadline) throw new Error("state lock timeout (another agent holds .agents/state.lock)");
      // 抖动退避：四个服务进程同时抢锁时避免同步重试形成活锁
      sleepSync(15 + Math.floor(Math.random() * 35));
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
  // rename 是原子的，理论上读不到半截文件；但 Windows 上杀毒/索引器偶发干扰，读失败重试几次再降级
  for (let i = 0; i < 5; i += 1) {
    try {
      const parsed = JSON.parse(readFileSync(STATE_PATH, "utf8"));
      return { ...defaultState(), ...parsed };
    } catch {
      sleepSync(10);
    }
  }
  return defaultState();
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

/** 解析 worker 的真实 pid：优先读 pidFile（窗口化拉起由 ps1 自报 pid），否则用登记 pid */
export function workerPid(w) {
  if (w?.pidFile && existsSync(w.pidFile)) {
    try {
      const p = Number(readFileSync(w.pidFile, "utf8").trim());
      if (Number.isFinite(p) && p > 0) return p;
    } catch {
      /* fallthrough */
    }
  }
  return w?.pid ?? null;
}

/**
 * 模块互斥：同一模块同一时刻只允许一个 worker 在跑。
 * 依据「一个独立模块 = 一个独立工程」的派发约束：模块内文件相互耦合，
 * 两个 worker 同时改同一模块必然互相覆盖，且合并时无法判断谁对。
 */
export function moduleHolders(state, module) {
  if (!module) return [];
  return Object.entries(state.workers)
    .filter(([, w]) => w.module === module && !["exited", "zombie"].includes(w.status))
    .map(([id]) => id);
}

/** 判断某任务此刻能否获得资源（不落地） */
export function slotGrantable(state, taskId, tag) {
  if (state.slots.holders.some((h) => h.taskId === taskId)) return { ok: false, reason: "already-held" };
  if (state.slots.holders.length >= state.slots.max) {
    return { ok: false, reason: "concurrency-full", detail: `${state.slots.holders.length}/${state.slots.max}` };
  }
  if (POLICY.kernelTags.includes(tag) && state.kernel.holders.length >= state.kernel.limit) {
    return { ok: false, reason: "kernel-throttled", detail: `${state.kernel.holders.length}/${state.kernel.limit}` };
  }
  if (POLICY.gpuTags.includes(tag) && state.gpu.holder) {
    return { ok: false, reason: "gpu-busy", detail: state.gpu.holder.taskId };
  }
  return { ok: true };
}

/** 落地授予槽位（含 GPU/内核配额）；调用方必须先通过 slotGrantable */
export function slotGrant(state, taskId, tag, owner) {
  const now = new Date().toISOString();
  state.slots.holders.push({ taskId, tag, owner, since: now });
  if (POLICY.kernelTags.includes(tag)) state.kernel.holders.push({ taskId, since: now });
  if (POLICY.gpuTags.includes(tag)) state.gpu.holder = { taskId, owner, since: now };
  state.queue = state.queue.filter((q) => q.taskId !== taskId);
  emit(state, "slot.granted", taskId, { tag, owner });
}

/** 释放任务占用的全部槽位/GPU/内核配额（幂等） */
export function slotReleaseAll(state, taskId) {
  const before = state.slots.holders.length;
  state.slots.holders = state.slots.holders.filter((h) => h.taskId !== taskId);
  state.kernel.holders = state.kernel.holders.filter((h) => h.taskId !== taskId);
  if (state.gpu.holder?.taskId === taskId) state.gpu.holder = null;
  const released = before !== state.slots.holders.length;
  if (released) emit(state, "slot.released", taskId, {});
  return released;
}

/** 尝试按优先级把队列中的任务派发出去，返回被授予的 taskId 列表 */
export function slotDispatchQueue(state) {
  const granted = [];
  const sorted = [...state.queue].sort((a, b) => b.priority - a.priority || a.enqueuedAt - b.enqueuedAt);
  for (const item of sorted) {
    const g = slotGrantable(state, item.taskId, item.tag);
    if (g.ok) {
      slotGrant(state, item.taskId, item.tag, "queue");
      granted.push(item.taskId);
    }
  }
  return granted;
}

/**
 * 看门狗巡检主体（router 工具与独立守护进程共用）：
 * worker 进程确实已退出（pid 存活判定 alive === false）→ 标 exited → 回收槽位/GPU/内核配额；
 * 进程仍存活时心跳再旧也不动（长编译不会误杀）；无 pid 记录的条目回退按心跳超时判定。
 * 注意：进程退出 ≠ 任务失败（hermes 跑完也会退出），是否把任务回炉由编排层仲裁。
 */
export function sweepWorkers(state, staleMs = 120_000) {
  const now = Date.now();
  const exited = [];
  const keptAlive = [];
  for (const [id, w] of Object.entries(state.workers)) {
    if (w.status === "exited") continue;
    const alive = pidAlive(workerPid(w));
    const beat = w.lastHeartbeat || w.startedAt || 0;
    const idleMs = now - beat;
    if (alive === true) {
      keptAlive.push(id);
      continue;
    }
    if (alive === false) {
      w.status = "exited";
      exited.push(id);
      slotReleaseAll(state, w.taskId);
      emit(state, "worker.exited", w.taskId, { workerId: id, idleMs, reason: "process-exited" });
      continue;
    }
    // alive === null：没有 pid 可查，只能按心跳兜底
    if (idleMs > staleMs) {
      w.status = "exited";
      exited.push(id);
      slotReleaseAll(state, w.taskId);
      emit(state, "worker.exited", w.taskId, { workerId: id, idleMs, reason: "no-process-stale" });
    }
  }
  const dispatched = slotDispatchQueue(state);
  return { sweptAt: new Date().toISOString(), exited, keptAlive, dispatchedFromQueue: dispatched };
}
