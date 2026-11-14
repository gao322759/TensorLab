#!/usr/bin/env node
// hermes-kanban — Hermes 看板 MCP 桥
// 职责：任务 CRUD、DAG 依赖、状态机、worker 沙箱（独立 git worktree）与派单。
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, writeFileSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { serve } from "../shared/mcp.mjs";
import { AGENT_DIR, POLICY, REPO_ROOT, emit, mutate, readState, taskTypePriority } from "../shared/state.mjs";

const VERSION = "0.1.0";
const GIT = process.env.GIT_EXE || "git";

const STATUSES = ["pending", "running", "review", "passed", "rejected"];
/** 允许的状态迁移（对齐看板语义） */
const TRANSITIONS = {
  pending: ["running", "rejected"],
  running: ["review", "rejected", "pending"],
  review: ["passed", "rejected"],
  passed: [],
  rejected: ["pending"],
};

const str = (description) => ({ type: "string", description });
const num = (description) => ({ type: "number", description });
const arr = (description, items = { type: "string" }) => ({ type: "array", description, items });
const obj = (properties, required = []) => ({ type: "object", properties, required });

function nowIso() {
  return new Date().toISOString();
}

function requireTask(state, id) {
  const t = state.board.tasks[id];
  if (!t) throw new Error(`unknown task: ${id}`);
  return t;
}

/** 依赖是否全部 passed */
function depsSatisfied(state, task) {
  return (task.deps || []).every((d) => state.board.tasks[d]?.status === "passed");
}

function git(args, cwd, timeout = 120_000) {
  const r = spawnSync(GIT, args, { cwd, encoding: "utf8", timeout });
  return {
    ok: r.status === 0,
    status: r.status,
    stdout: (r.stdout || "").trim(),
    stderr: (r.stderr || "").trim(),
  };
}

const tools = [
  {
    name: "create_task",
    description:
      "创建看板任务。必须给出完整规格 spec、任务类型 type（ui/plugin/io/solver_kernel/gpu_sim）与依赖 deps。solver_kernel 自动标记为低优先级内核任务。",
    inputSchema: obj(
      {
        id: str("任务 id（省略则自动生成）"),
        title: str("简短标题"),
        type: str("类型：ui | plugin | io | solver_kernel | gpu_sim"),
        spec: str("完整任务规格（会原样交给 worker）"),
        deps: arr("依赖的任务 id 列表（必须全部 passed 才可派发）"),
        forbidden: arr("worker 禁止修改的顶层 trait / 全局接口 / 配置文件清单"),
        owner: str("建议的执行者标识"),
      },
      ["title", "type", "spec"],
    ),
    handler: ({ id, title, type, spec, deps = [], forbidden = [], owner = null }) => {
      if (!title || !spec) throw new Error("title and spec are required");
      if (!POLICY.priority[type]) throw new Error(`invalid type: ${type}（可用：ui|plugin|io|solver_kernel|gpu_sim）`);
      const taskId = id || `T${Date.now().toString(36).toUpperCase()}`;
      return mutate((state) => {
        if (state.board.tasks[taskId]) throw new Error(`task already exists: ${taskId}`);
        for (const d of deps) if (!state.board.tasks[d]) throw new Error(`unknown dependency: ${d}`);
        const task = {
          id: taskId,
          title,
          type,
          spec,
          deps,
          forbidden,
          owner,
          status: "pending",
          priority: taskTypePriority(type),
          gpu: POLICY.gpuTags.includes(type),
          kernel: POLICY.kernelTags.includes(type),
          createdAt: nowIso(),
          updatedAt: nowIso(),
          history: [{ at: nowIso(), from: null, to: "pending", note: "created" }],
          validation: null,
        };
        state.board.tasks[taskId] = task;
        emit(state, "task.created", taskId, { type, title });
        return { task };
      });
    },
  },
  {
    name: "list_tasks",
    description: "列出任务（可按状态或类型过滤）。",
    inputSchema: obj({
      status: str("可选：pending|running|review|passed|rejected"),
      type: str("可选：任务类型"),
    }),
    handler: ({ status, type }) => {
      const s = readState();
      let tasks = Object.values(s.board.tasks);
      if (status) tasks = tasks.filter((t) => t.status === status);
      if (type) tasks = tasks.filter((t) => t.type === type);
      tasks.sort((a, b) => a.createdAt.localeCompare(b.createdAt));
      return { count: tasks.length, tasks };
    },
  },
  {
    name: "get_task",
    description: "取单个任务详情（含规格、依赖、历史与校验结果）。",
    inputSchema: obj({ id: str("任务 id") }, ["id"]),
    handler: ({ id }) => {
      const s = readState();
      const task = requireTask(s, id);
      return { task, depsSatisfied: depsSatisfied(s, task) };
    },
  },
  {
    name: "update_task",
    description:
      "推进任务状态：pending→running→review→passed/rejected；rejected→pending 表示退回重试。会校验迁移合法性。",
    inputSchema: obj(
      {
        id: str("任务 id"),
        status: str("目标状态"),
        note: str("变更说明"),
        validation: { type: "object", description: "可选：校验结果（pass/fail、证据哈希等）" },
      },
      ["id", "status"],
    ),
    handler: ({ id, status, note = "", validation = null }) => {
      if (!STATUSES.includes(status)) throw new Error(`invalid status: ${status}`);
      return mutate((state) => {
        const task = requireTask(state, id);
        const from = task.status;
        if (from === status) return { task, unchanged: true };
        if (!TRANSITIONS[from]?.includes(status)) {
          throw new Error(`illegal transition: ${from} -> ${status} (allowed: ${TRANSITIONS[from].join(", ") || "none"})`);
        }
        task.status = status;
        task.updatedAt = nowIso();
        if (validation) task.validation = validation;
        task.history.push({ at: nowIso(), from, to: status, note });
        emit(state, `task.${status}`, id, { from, note });
        return { task };
      });
    },
  },
  {
    name: "board",
    description: "看板视图：按状态分组的任务列表 + 汇总计数。",
    inputSchema: obj({}),
    handler: () => {
      const s = readState();
      const groups = Object.fromEntries(STATUSES.map((k) => [k, []]));
      for (const t of Object.values(s.board.tasks)) groups[t.status]?.push({ id: t.id, title: t.title, type: t.type });
      const counts = Object.fromEntries(STATUSES.map((k) => [k, groups[k].length]));
      return { columns: STATUSES, groups, counts, total: Object.keys(s.board.tasks).length };
    },
  },
  {
    name: "dag",
    description: "返回任务 DAG：节点、依赖边，以及当前可派发（依赖已全部 passed 且自身 pending）的任务。",
    inputSchema: obj({}),
    handler: () => {
      const s = readState();
      const tasks = Object.values(s.board.tasks);
      const nodes = tasks.map((t) => ({ id: t.id, status: t.status, type: t.type, gpu: t.gpu, kernel: t.kernel }));
      const edges = tasks.flatMap((t) => (t.deps || []).map((d) => ({ from: d, to: t.id })));
      const ready = tasks
        .filter((t) => t.status === "pending" && depsSatisfied(s, t))
        .map((t) => ({ id: t.id, type: t.type, priority: t.priority }));
      return { nodes, edges, ready, blocked: tasks.filter((t) => t.status === "pending" && !depsSatisfied(s, t)).map((t) => t.id) };
    },
  },
  {
    name: "spawn_worker",
    description:
      "为任务创建隔离沙箱：独立 git worktree（分支 worker/<taskId>）+ 任务说明书 WORKER_TASK.md，并登记 worker。可选 command 参数直接拉起执行进程（不传则只建沙箱、等待外部 agent 接手）。",
    inputSchema: obj(
      {
        taskId: str("任务 id"),
        base: str("分支基点，默认 HEAD"),
        command: str("可选：启动命令（在 worktree 内执行，detached）"),
      },
      ["taskId"],
    ),
    handler: async ({ taskId, base = "HEAD", command = null }) => {
      const s0 = readState();
      const task = requireTask(s0, taskId);
      if (task.status !== "pending" && task.status !== "rejected") {
        throw new Error(`task ${taskId} is ${task.status}; only pending/rejected can be dispatched`);
      }
      if (!depsSatisfied(s0, task)) throw new Error(`dependencies not satisfied: ${(task.deps || []).join(", ")}`);

      const workerId = `W-${taskId}-${Date.now().toString(36)}`;
      const worktree = join(AGENT_DIR, "worktrees", workerId);
      mkdirSync(join(AGENT_DIR, "worktrees"), { recursive: true });

      const branch = `worker/${taskId}-${workerId.slice(-6)}`;
      const wt = git(["worktree", "add", "-b", branch, worktree, base], REPO_ROOT);
      if (!wt.ok) {
        throw new Error(`git worktree add failed (${wt.status}): ${wt.stderr || wt.stdout}`);
      }

      // 任务说明书：worker 的唯一输入
      const brief = [
        `# ${task.id} — ${task.title}`,
        "",
        `- 类型：${task.type}`,
        `- 优先级：${task.priority}`,
        `- 需要 GPU：${task.gpu ? "是（gpu_sim 任务，全局信号量 1）" : "否"}`,
        `- 分支：${branch}`,
        "",
        "## 完整规格",
        "",
        task.spec,
        "",
        "## 禁止修改（不可变清单）",
        "",
        ...(task.forbidden.length ? task.forbidden.map((f) => `- ${f}`) : ["- （未指定）"]),
        "",
        "## 完成条件",
        "",
        "1. 代码通过 validator-service 的两层校验（cargo check/clippy/test；内核任务额外做物理守恒与残差校验）。",
        "2. 在说明书中逐条回应规格，不得自行假设未定义的接口。",
        "",
      ].join("\n");
      writeFileSync(join(worktree, "WORKER_TASK.md"), brief, "utf8");

      let pid = null;
      if (command) {
        const { spawn } = await import("node:child_process");
        const child = spawn(command, { cwd: worktree, shell: true, detached: true, stdio: "ignore" });
        child.unref();
        pid = child.pid || null;
      }

      return mutate((state) => {
        const t = requireTask(state, taskId);
        const from = t.status;
        t.status = "running";
        t.workerId = workerId;
        t.updatedAt = nowIso();
        t.history.push({ at: nowIso(), from, to: "running", note: `spawn ${workerId}` });
        state.workers[workerId] = {
          taskId,
          status: command ? "running" : "ready",
          pid,
          branch,
          worktree,
          startedAt: Date.now(),
          lastHeartbeat: Date.now(),
        };
        emit(state, "worker.spawned", taskId, { workerId, branch, pid });
        return { workerId, branch, worktree, brief: join(worktree, "WORKER_TASK.md"), pid, task: t };
      });
    },
  },
  {
    name: "worker_status",
    description: "查询 worker（可指定单个 id，或列出全部）：状态、心跳、任务与沙箱路径。",
    inputSchema: obj({ workerId: str("可选：worker id") }),
    handler: ({ workerId }) => {
      const s = readState();
      const now = Date.now();
      const view = (id, w) => ({
        id,
        ...w,
        idleMs: now - (w.lastHeartbeat || w.startedAt || now),
      });
      if (workerId) {
        const w = s.workers[workerId];
        if (!w) throw new Error(`unknown worker: ${workerId}`);
        return view(workerId, w);
      }
      return { count: Object.keys(s.workers).length, workers: Object.entries(s.workers).map(([id, w]) => view(id, w)) };
    },
  },
  {
    name: "retry_task",
    description: "退回重试：把 rejected/running 任务打回 pending，记录原因，并清理其 worker 记录。",
    inputSchema: obj({ id: str("任务 id"), reason: str("退回原因（会写入历史）") }, ["id", "reason"]),
    handler: ({ id, reason }) => {
      if (!reason) throw new Error("reason is required");
      return mutate((state) => {
        const task = requireTask(state, id);
        if (!["rejected", "running", "review"].includes(task.status)) {
          throw new Error(`task ${id} is ${task.status}; only rejected/running/review can be retried`);
        }
        const from = task.status;
        task.status = "pending";
        task.updatedAt = nowIso();
        task.history.push({ at: nowIso(), from, to: "pending", note: `retry: ${reason}` });
        const removed = [];
        for (const [wid, w] of Object.entries(state.workers)) {
          if (w.taskId !== id) continue;
          delete state.workers[wid];
          removed.push(wid);
        }
        emit(state, "task.retry", id, { from, reason, removedWorkers: removed });
        return { task, removedWorkers: removed };
      });
    },
  },
];

serve({
  name: "hermes-kanban",
  version: VERSION,
  instructions:
    "Hermes 看板：先 create_task（含完整 spec 与 forbidden 清单），依赖全部 passed 后用 spawn_worker 建隔离 worktree，" +
    "worker 完成后 update_task 到 review，校验通过置 passed、失败置 rejected 再 retry_task。",
  tools,
});
