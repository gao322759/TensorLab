#!/usr/bin/env node
// dsh-router — DSH Super-Agent Router MCP 服务
// 职责：事件总线、watchdog、任务优先级队列、并发槽位与 GPU 信号量仲裁。
import { serve } from "../shared/mcp.mjs";
import {
  POLICY,
  emit,
  mutate,
  readState,
  slotDispatchQueue,
  slotGrant,
  slotGrantable,
  slotReleaseAll,
  sweepWorkers,
  taskTypePriority,
} from "../shared/state.mjs";

const VERSION = "0.2.0";
/** 自动看门狗巡检周期（毫秒），可用 TL_WATCHDOG_MS 覆盖；设为 0 关闭 */
const WATCHDOG_MS = Number(process.env.TL_WATCHDOG_MS ?? 60_000);
/** 无 pid 记录的 worker 的心跳兜底超时（毫秒） */
const WATCHDOG_STALE_MS = Number(process.env.TL_WATCHDOG_STALE_MS ?? 120_000);

const str = (description) => ({ type: "string", description });
const obj = (properties, required = []) => ({ type: "object", properties, required });

const tools = [
  {
    name: "router_status",
    description: "查看路由器整体状态：并发槽位、GPU 信号量、内核限流、优先级队列与最近事件。",
    inputSchema: obj({}),
    handler: () => {
      const s = readState();
      return {
        policy: {
          maxConcurrentChildren: s.slots.max,
          gpuLimit: s.gpu.limit,
          kernelLimit: s.kernel.limit,
          priority: POLICY.priority,
        },
        slots: { used: s.slots.holders.length, max: s.slots.max, holders: s.slots.holders },
        gpu: s.gpu,
        kernel: s.kernel,
        queue: s.queue,
        workers: Object.entries(s.workers).map(([id, w]) => ({ id, ...w })),
        recentEvents: s.events.slice(-10),
      };
    },
  },
  {
    name: "acquire_slot",
    description:
      "为任务申请执行槽位。并发上限 4；tag=gpu_sim 额外需要 GPU 信号量（1）；tag=solver_kernel 额外受内核限流（1）且优先级最低。资源不足时入队并返回排队位置。",
    inputSchema: obj(
      {
        taskId: str("看板任务 id"),
        tag: str("任务标签：ui | plugin | io | solver_kernel | gpu_sim"),
        owner: str("可选：worker/agent 标识"),
      },
      ["taskId", "tag"],
    ),
    handler: ({ taskId, tag, owner = "unknown" }) => {
      if (!taskId) throw new Error("taskId is required");
      if (!tag) throw new Error("tag is required");
      return mutate((state) => {
        const g = slotGrantable(state, taskId, tag);
        if (g.ok) {
          slotGrant(state, taskId, tag, owner);
          return { granted: true, taskId, tag, ...snapshot(state) };
        }
        // 入队（去重，保留最高优先级）
        const priority = taskTypePriority(tag);
        const existing = state.queue.find((q) => q.taskId === taskId);
        if (existing) {
          existing.priority = Math.max(existing.priority, priority);
          existing.tag = tag;
        } else {
          state.queue.push({ taskId, tag, priority, enqueuedAt: Date.now() });
        }
        emit(state, "slot.queued", taskId, { tag, reason: g.reason });
        const sorted = [...state.queue].sort((a, b) => b.priority - a.priority || a.enqueuedAt - b.enqueuedAt);
        return {
          granted: false,
          taskId,
          tag,
          reason: g.reason,
          detail: g.detail,
          queuePosition: sorted.findIndex((q) => q.taskId === taskId) + 1,
          queueLength: sorted.length,
          ...snapshot(state),
        };
      });
    },
  },
  {
    name: "release_slot",
    description: "释放任务占用的槽位/GPU/内核配额，并自动按优先级派发队列中的等待任务。",
    inputSchema: obj({ taskId: str("看板任务 id") }, ["taskId"]),
    handler: ({ taskId }) => {
      if (!taskId) throw new Error("taskId is required");
      return mutate((state) => {
        const released = slotReleaseAll(state, taskId);
        const granted = slotDispatchQueue(state);
        return { released, taskId, dispatchedFromQueue: granted, ...snapshot(state) };
      });
    },
  },
  {
    name: "emit_event",
    description: "向 DSH 事件总线追加事件（供 watchdog、看板与校验服务联动）。",
    inputSchema: obj(
      {
        type: str("事件类型，如 task.completed / worker.timeout"),
        taskId: str("可选：关联任务"),
        payload: { type: "object", description: "任意负载" },
      },
      ["type"],
    ),
    handler: ({ type, taskId, payload = {} }) =>
      mutate((state) => ({ event: emit(state, type, taskId, payload) })),
  },
  {
    name: "poll_events",
    description: "按游标拉取事件（afterSeq 之后的），用于事件监听与状态同步。",
    inputSchema: obj({
      afterSeq: { type: "number", description: "只返回 seq 大于该值的事件" },
      limit: { type: "number", description: "最多返回条数，默认 100" },
    }),
    handler: ({ afterSeq = 0, limit = 100 }) => {
      const s = readState();
      const events = s.events.filter((e) => e.seq > afterSeq).slice(0, limit);
      return { events, lastSeq: s.seq, pending: s.events.filter((e) => e.seq > afterSeq).length };
    },
  },
  {
    name: "heartbeat",
    description: "worker 心跳（看门狗据此判定僵尸会话）。",
    inputSchema: obj({ workerId: str("worker id") }, ["workerId"]),
    handler: ({ workerId }) =>
      mutate((state) => {
        const w = state.workers[workerId];
        if (!w) throw new Error(`unknown worker: ${workerId}`);
        w.lastHeartbeat = Date.now();
        return { workerId, status: w.status, lastHeartbeat: w.lastHeartbeat };
      }),
  },
  {
    name: "watchdog_sweep",
    description:
      "看门狗巡检（也会按 TL_WATCHDOG_MS 周期自动执行）：worker 进程确实已退出（pid 存活判定 alive === false）时标记 exited 并回收槽位/GPU 配额、派发等待队列；进程仍存活时心跳再旧也不动它（长编译不会误杀）。没有 pid 记录（从未拉起）的条目才回退按心跳超时判定。注意：进程退出 ≠ 任务失败（hermes 跑完也会退出），是否把任务回炉由编排层仲裁。",
    inputSchema: obj({
      staleMs: { type: "number", description: "心跳超时阈值（毫秒），默认 120000；仅对无 pid 的条目生效" },
    }),
    handler: ({ staleMs = WATCHDOG_STALE_MS }) => runWatchdogSweep(staleMs),
  },
  {
    name: "killed_worker",
    description: "确认僵尸/超时 worker 已被终止：清理记录并释放资源（Zombie 回收的收尾步骤）。",
    inputSchema: obj({ workerId: str("worker id") }, ["workerId"]),
    handler: ({ workerId }) =>
      mutate((state) => {
        const w = state.workers[workerId];
        if (!w) throw new Error(`unknown worker: ${workerId}`);
        slotReleaseAll(state, w.taskId);
        delete state.workers[workerId];
        emit(state, "worker.recycled", w.taskId, { workerId });
        return { recycled: workerId, taskId: w.taskId, ...snapshot(state) };
      }),
  },
];

/** 看门狗巡检主体（工具与自动定时器共用；实现在 shared/state.mjs sweepWorkers） */
function runWatchdogSweep(staleMs = WATCHDOG_STALE_MS) {
  return mutate((state) => ({ ...sweepWorkers(state, staleMs), ...snapshot(state) }));
}

function snapshot(s) {
  return {
    slotsUsed: s.slots.holders.length,
    slotsMax: s.slots.max,
    gpuBusy: !!s.gpu.holder,
    gpuHolder: s.gpu.holder,
    kernelUsed: s.kernel.holders.length,
    queueLength: s.queue.length,
  };
}

serve({
  name: "dsh-router",
  version: VERSION,
  instructions:
    "DSH Super-Agent Router：所有并行任务必须先 acquire_slot 申请资源，完成或失败后 release_slot。" +
    `并发上限 ${POLICY.maxConcurrentChildren}；gpu_sim 任务独占 GPU（信号量 1）；solver_kernel 任务优先级最低且并发限 ${POLICY.kernelLimit}。`,
  tools,
});

// 自动看门狗：按 WATCHDOG_MS 周期巡检 worker（进程退出→回收槽位→派发队列）。
// 只是记账与回收；是否把退出的任务回炉重派由编排层仲裁（poll_events 里看 worker.exited）。
if (WATCHDOG_MS > 0) {
  setInterval(() => {
    try {
      runWatchdogSweep();
    } catch {
      /* 状态锁竞争等瞬时失败由下一轮巡检覆盖 */
    }
  }, WATCHDOG_MS);
}
