#!/usr/bin/env node
// hermes-kanban — Hermes 看板 MCP 桥
// 职责：任务 CRUD、DAG 依赖、状态机、worker 沙箱（仓库快照副本）与派单。
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { serve } from "../shared/mcp.mjs";
import {
  AGENT_DIR,
  POLICY,
  REPO_ROOT,
  emit,
  moduleHolders,
  mutate,
  pidAlive,
  readState,
  slotDispatchQueue,
  slotGrant,
  slotGrantable,
  slotReleaseAll,
  taskTypePriority,
  workerPid,
} from "../shared/state.mjs";

const VERSION = "0.2.0";
/** 默认 worker profile（对应 <HERMES_HOME>/profiles/tensorlab_worker/SOUL.md） */
const DEFAULT_PROFILE = process.env.HERMES_PROFILE || "tensorlab_worker";
const HERMES = process.env.HERMES_EXE || "hermes";
/** Windows 上 hermes 默认根是 %LOCALAPPDATA%\hermes，其余平台是 ~/.hermes */
function defaultHermesHome() {
  const home = process.env.USERPROFILE || process.env.HOME || ".";
  if (process.platform === "win32" && process.env.LOCALAPPDATA) return join(process.env.LOCALAPPDATA, "hermes");
  return join(home, ".hermes");
}
const HERMES_HOME = process.env.HERMES_HOME || defaultHermesHome();

/** profile 是否存在（有 SOUL.md 才算就绪） */
function profileStatus(name) {
  const dir = join(HERMES_HOME, "profiles", name);
  const soul = join(dir, "SOUL.md");
  return { name, dir, soul, ready: existsSync(soul) };
}

/** 无人值守提示词：worker 只读沙箱内的 WORKER_TASK.md，规格不进命令行（避免多行转义） */
const UNATTENDED_PROMPT = [
  "Read WORKER_TASK.md in the current directory and implement exactly that specification.",
  "If RUN_CONTEXT.md exists, read it too: it carries the orchestrator's memory and this run's context.",
  "Never touch anything listed in its forbidden section.",
  "Never create or modify any file outside the current working directory.",
  // 关键：禁止在沙箱里编译。沙箱路径与主仓库不同 → cargo 指纹全部失效 → 每次都冷编译，
  // 实测单个 crate 就要 3m37s，全工作区 30-60 分钟；这是 worker 耗时从 20 分钟膨胀到 7 小时的头号原因。
  // 编译与测试统一由编排层在合并后于主仓库（热 target）执行，失败会作为重试反馈回来。
  "Do NOT run cargo build/check/clippy/test or any long build here: the orchestrator merges your changes and runs all compile and test validation centrally, then feeds failures back. Wasted sandbox builds are the main cause of delay.",
  "You MAY execute the prebuilt binary at target/debug/tensorlab.exe (or node scripts) for read-only probing of your changes.",
  // 省 token：一轮尽量写完多个文件、少探路；自验只跑一次 --no-matlab 快检，MATLAB 对照交给编排层
  "Write several complete files in one turn when possible; avoid exploratory round-trips.",
  "Self-check at most once with `node tests/toolbox_compare.mjs --category <cat> --no-matlab` (--no-matlab only); the orchestrator runs the MATLAB comparison itself.",
  "When done, write RUN_REPORT.md in the working directory: changed files, what you verified, what remains, blockers.",
  "If the specification is ambiguous or a dependency is missing, put a '## BLOCKED' section at the top of RUN_REPORT.md and stop; never guess.",
].join(" ");

/**
 * worker 只需要的工具集。默认全开会把 40KB 工具 schema（browser/tts/vision/connections/
 * delegation/web…）随每次请求发给模型 —— 实测占每次调用输入的 ~11K tokens，纯浪费。
 * 保留：file（读写）、terminal（跑命令）、skills（tensorlab-matlab-probing 技能在用）、
 * memory（跨轮记忆）、code_execution（数值探测）。
 */
const WORKER_TOOLSETS = process.env.TL_WORKER_TOOLSETS || "file,terminal,skills,memory,code_execution";
/** 单次 run 轮次上限：防失控会话（写入 profile config.yaml 的 agent.max_turns；CLI 无此参数） */
const WORKER_MAX_TURNS = Number(process.env.TL_WORKER_MAX_TURNS || 400);

/** 把轮次上限写进 profile 配置（幂等）：argparse 不认识 --max-turns，只能走 config */
function applyMaxTurnsConfig(profileName) {
  try {
    const dir = join(HERMES_HOME, "profiles", profileName);
    const cfgPath = join(dir, "config.yaml");
    const cfg = existsSync(cfgPath) ? readFileSync(cfgPath, "utf8") : "";
    if (/^\s*max_turns\s*:/m.test(cfg)) {
      const next = cfg.replace(/^(\s*max_turns\s*:).*$/m, `$1 ${WORKER_MAX_TURNS}`);
      if (next !== cfg) writeFileSync(cfgPath, next, "utf8");
      return "updated";
    }
    writeFileSync(cfgPath, `${cfg.trimEnd()}\nagent:\n  max_turns: ${WORKER_MAX_TURNS}\n`, "utf8");
    return "appended";
  } catch {
    return "skipped";
  }
}

/** 全局底线禁令：每个任务强制携带，调用方无法撤销或覆盖 */
const BASELINE_FORBIDDEN = [
  "禁止修改工作目录（worker 的沙箱目录）之外的任何文件；开发环境自身的缓存与构建产物除外",
];

/** 底线禁令永远排在最前，且去重 */
function withBaselineForbidden(list) {
  return [...new Set([...BASELINE_FORBIDDEN, ...(list || [])])];
}

/** 一次性（-z）执行 + 自动放行工具调用（--yolo）+ 输出落盘，失败也不能靠交互续命 */
function unattendedCommand(profileName, worktree, logPath) {
  return `${HERMES} -p ${profileName} --in "${worktree}" --yolo -z "${UNATTENDED_PROMPT}" > "${logPath}" 2>&1`;
}

/**
 * worker 启动脚本（Windows）：独立控制台运行 worker，Tee 落盘日志；
 * 第一行把自身 PID 写进 pidFile 供 watchdog 判活（包装进程 pid 不可靠，实测会提前退出）。
 * 必须带 BOM 写出，否则 PowerShell 5 按 ANSI 解析会弄坏中文路径。
 */
/**
 * worker 进程必须的外部工具目录（本机 Git / cargo 都不在系统 PATH 上）：
 * - Git 的 bin 目录提供 bash —— hermes 的所有文件/终端工具都依赖 bash，缺它写文件全部失败
 *   （报 `No shell found. Hermes needs bash (Git for Windows on Windows)`）；
 * - cargo 目录用于 worker 自己跑 cargo check/test。
 * 从 GIT_EXE / CARGO_EXE 推导，也可用 TL_WORKER_PATH（分号分隔）追加。
 */
function workerToolPathPrefix() {
  const dirs = [];
  if (process.env.GIT_EXE) {
    const gitCmdDir = dirname(process.env.GIT_EXE); // <Git>\cmd
    dirs.push(join(dirname(gitCmdDir), "bin"), gitCmdDir); // <Git>\bin（bash）, <Git>\cmd
  }
  if (process.env.CARGO_EXE) dirs.push(dirname(process.env.CARGO_EXE));
  if (process.env.TL_WORKER_PATH) dirs.push(...process.env.TL_WORKER_PATH.split(";").filter(Boolean));
  return dirs.filter(Boolean);
}

/** worker 外部工具链自检：hermes 没有 bash 就无法读写任何文件 */
function workerToolchainStatus() {
  const dirs = workerToolPathPrefix();
  const exe = (n) => (process.platform === "win32" ? `${n}.exe` : n);
  const bash =
    process.platform === "win32"
      ? dirs.map((d) => join(d, "bash.exe")).find((p) => existsSync(p)) || null
      : "/bin/bash";
  const cargo = dirs.map((d) => join(d, exe("cargo"))).find((p) => existsSync(p)) || null;
  return { bash, cargo, pathPrefix: dirs };
}

function hermesLauncherScript(profileName, worktree, logPath, pidFile, prompt = null) {
  const pathPrefix = workerToolPathPrefix().join(";");
  const taskPrompt = prompt || UNATTENDED_PROMPT;
  return [
    `Set-Content -LiteralPath '${pidFile}' -Value $PID`,
    `Set-Location -LiteralPath '${worktree}'`,
    // Git(bash) / cargo 不在系统 PATH：必须注入，否则 hermes 的文件与终端工具全部不可用
    ...(pathPrefix ? [`$env:PATH = '${pathPrefix};' + $env:PATH`] : []),
    // 可选：共享 cargo 构建缓存。默认不设（每个 worker 独立 target = 编译隔离）；
    // 设为已有 target 目录可把「每个 worker 从零全量编译」变成增量，代价是构建产物不再隔离。
    ...(process.env.TL_WORKER_CARGO_TARGET ? [`$env:CARGO_TARGET_DIR = '${process.env.TL_WORKER_CARGO_TARGET}'`] : []),
    // Python/Node 在管道下默认块缓冲，会导致窗口与日志长时间空白；强制无缓冲以实时显示
    `$env:PYTHONUNBUFFERED = '1'`,
    `$env:PYTHONIOENCODING = 'utf-8'`,
    `$env:NO_COLOR = '1'`,
    "$prompt = @'",
    taskPrompt,
    "'@",
    // --ignore-rules：跳过 AGENTS.md/SOUL.md 注入与技能自动加载（worker 的约束在 WORKER_TASK.md 里，重复注入纯烧 token）
    // --toolsets：只开 worker 需要的 5 个工具集（默认全开 = 每次请求多发 ~11K tokens 的无关 schema）
    // 轮次上限在 profile config.yaml 的 agent.max_turns（--max-turns 不是 CLI 参数）
    `& '${HERMES}' -p ${profileName} --in '${worktree}' --yolo --ignore-rules --toolsets '${WORKER_TOOLSETS}' -z $prompt 2>&1 | Tee-Object -FilePath '${logPath}'`,
    // 退出码落盘：编排层靠它区分「正常结束」与「LLM/启动失败」（费用不足、命令行超长等）
    `$code = if ($LASTEXITCODE -ne $null) { $LASTEXITCODE } else { 0 }`,
    `Set-Content -LiteralPath '${logPath}.exit' -Value $code`,
    "",
  ].join("\n");
}

/** 命令覆盖模式：同一 pidFile 模式，把任意命令交给 cmd 执行 */
function commandLauncherScript(command, worktree, logPath, pidFile) {
  return [
    `Set-Content -LiteralPath '${pidFile}' -Value $PID`,
    `Set-Location -LiteralPath '${worktree}'`,
    "$usercmd = @'",
    command,
    "'@",
    `cmd /c $usercmd 2>&1 | Tee-Object -FilePath '${logPath}'`,
    "",
  ].join("\n");
}

/**
 * 计划任务拉起脚本：把 worker 交给 Windows 任务计划（交互会话）执行。
 * 为什么不用 detached spawn：调用方（Trae 终端 / MCP 服务）处在 Job 对象里，
 * 命令一结束整个子进程树就被回收，worker 会静默死亡。计划任务在交互会话内运行，
 * 生命周期独立，窗口也真实可见。
 * 任务名幂等（-Force 覆盖），worker 退出后任务置为 Ready，不占用资源。
 * RunLevel Highest 是必须的：本机 hermes gateway 以管理员身份运行，
 * 非提权进程连接会被拒（gateway_elevated），worker 直接报错退出。
 */
function scheduledTaskLauncherScript(taskName, workerPs1) {
  return [
    "$ErrorActionPreference = 'Stop'",
    `$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File "${workerPs1}"'`,
    `$prin = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\\$env:USERNAME" -LogonType Interactive -RunLevel Highest`,
    `Register-ScheduledTask -TaskName '${taskName}' -Action $act -Principal $prin -Force | Out-Null`,
    `Start-ScheduledTask -TaskName '${taskName}'`,
    "",
  ].join("\n");
}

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
const bool = (description) => ({ type: "boolean", description });
const arr = (description, items = { type: "string" }) => ({ type: "array", description, items });
const obj = (properties, required = []) => ({ type: "object", properties, required });

function nowIso() {
  return new Date().toISOString();
}

/** 资源占用快照（与 dsh-router.router_status 的语义一致） */
function snapshot(s) {
  return {
    slotsUsed: s.slots.holders.length,
    slotsMax: s.slots.max,
    gpuBusy: !!s.gpu.holder,
    kernelUsed: s.kernel.holders.length,
    queueLength: s.queue.length,
  };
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

/** 沙箱快照排除的目录：构建产物、版本库本身、agent 运行时状态（防递归复制） */
const SANDBOX_EXCLUDE_DIRS = [".git", ".agents", ".tmp", ".screenshots", "target", "node_modules", "dist"];

/** 沙箱根目录：默认 .agents/worktrees；可用 TL_SANDBOX_DIR 指向 SSD（外置硬盘小文件复制极慢） */
const SANDBOX_ROOT = process.env.TL_SANDBOX_DIR || join(AGENT_DIR, "worktrees");
/** 快照来源：默认仓库根；自测用 TL_SANDBOX_SOURCE 指向小夹具，避免每次复制整个仓库（USB 硬盘上要几分钟） */
const SANDBOX_SOURCE = process.env.TL_SANDBOX_SOURCE || REPO_ROOT;

/**
 * 沙箱基线清单：记录快照时刻每个文件的大小。
 * 用途：判定「worker 产出了什么」必须与快照基线比，不能与主仓库实时状态比
 * （主仓库被别的任务改过时，会把未改动的旧文件误判成产出，进而用旧内容覆盖新内容）。
 */
const MANIFEST_NAME = ".sandbox-manifest.json";
const MANIFEST_EXCLUDE = new Set(["target", "node_modules", "dist", ".git", ".agents", ".cargo", ".tmp", ".screenshots"]);
function writeSandboxManifest(sandbox) {
  const files = {};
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
        if (!MANIFEST_EXCLUDE.has(e.name)) walk(full, depth + 1);
        continue;
      }
      if (e.name === MANIFEST_NAME) continue;
      try {
        files[full.slice(sandbox.length + 1)] = statSync(full).size;
      } catch {
        /* ignore */
      }
    }
  };
  walk(sandbox);
  writeFileSync(join(sandbox, MANIFEST_NAME), JSON.stringify({ createdAt: Date.now(), files }, null, 0), "utf8");
  return Object.keys(files).length;
}

/**
 * 共享 cargo 构建目录：写入沙箱内的 .cargo/config.toml。
 * 为什么不用环境变量：hermes 通过登录 shell 执行命令，CARGO_TARGET_DIR 不一定被继承
 * （实测 env 已注入但构建仍写沙箱 target）；cargo 配置文件优先级更高且必然生效。
 */
function applySharedCargoTarget(worktree, isolated = false) {
  // 模块沙箱（isolated=true）：用沙箱自己的 target（C: SSD、路径按模块固定），
  //   依赖只在这个模块目录里编译一次，之后每次派发都是增量 —— 这就是「共同库先编译、
  //   各模块各自编译、互不影响」的落法；代价是每个模块各存一份依赖产物。
  // 非模块沙箱：沿用共享 target（F: 主仓库）。这类任务不在沙箱里编译（merge-then-validate），
  //   只借用主仓库的热缓存。
  const target = isolated ? join(worktree, "target") : process.env.TL_WORKER_CARGO_TARGET;
  if (!target) return null;
  const dir = join(worktree, ".cargo");
  mkdirSync(dir, { recursive: true });
  const cfgPath = join(dir, "config.toml");
  const posix = target.replace(/\\/g, "/");
  const line = `target-dir = "${posix}"`;
  let body = existsSync(cfgPath) ? readFileSync(cfgPath, "utf8") : "";
  if (/^\s*target-dir\s*=/m.test(body)) {
    body = body.replace(/^\s*target-dir\s*=.*$/m, line);
  } else if (/^\[build\]\s*$/m.test(body)) {
    body = body.replace(/^\[build\]\s*$/m, `[build]\n${line}`);
  } else {
    body = `${body.trimEnd()}\n\n[build]\n${line}\n`;
  }
  writeFileSync(cfgPath, body, "utf8");
  return cfgPath;
}

/**
 * 目录快照沙箱（替代 git worktree）：
 * - 包含工作区**未提交**的最新改动（不依赖任何 commit）；
 * - 不需要 git（本机 git worktree add 实测 400s+，robocopy 秒级）；
 * - `/R:2 /W:1` 必须显式给出：robocopy 默认重试 1000000 次、每次等 30 秒，
 *   遇到一个被占用文件就会永久挂起（实测卡死 8 分钟以上）；
 * - 本机仓库在外置 USB 硬盘上（F: TOSHIBA EXT），小文件写入约 0.6s/个，
 *   760 个小文件快照需 5-10 分钟——超时必须给足（实测 C: 上同样内容仅 0.5s）；
 * - robocopy 退出码 0-7 均为成功，>=8 才是失败。
 */
function copySandbox(dest) {
  const args = [
    SANDBOX_SOURCE,
    dest,
    "/E", // 复制子目录（含空目录）
    "/R:2", "/W:1", // 锁定文件最多重试 2 次、间隔 1 秒（防永久挂起）
    "/MT:8", // 8 线程复制
    "/NFL", "/NDL", "/NJH", "/NJS", "/NP", // 不刷屏
    "/XD",
    ...SANDBOX_EXCLUDE_DIRS.map((d) => join(SANDBOX_SOURCE, d)),
  ];
  const r = spawnSync("robocopy", args, { encoding: "utf8", timeout: 900_000 });
  if (r.error) {
    throw new Error(`robocopy failed: ${r.error.message}（外置硬盘小文件复制很慢，可重试或改用 SSD 作为沙箱根）`);
  }
  if ((r.status ?? 0) >= 8) {
    throw new Error(`robocopy failed (exit ${r.status}): ${r.stderr || r.stdout}`);
  }
  return { status: r.status };
}

/** 模块名 → 目录安全 slug（模块名可能是 crate 名，也可能是 toolbox/signal 这类路径） */
function moduleSlugOf(module) {
  if (!module) return null;
  const slug = String(module)
    .trim()
    .replace(/[^A-Za-z0-9._-]+/g, "-")
    .replace(/^[-.]+|[-.]+$/g, "");
  return slug || null;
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
        forbidden: arr("worker 禁止修改的顶层 trait / 全局接口 / 配置文件清单（会与全局底线禁令合并）"),
        owner: str("建议的执行者标识"),
        assignee: str("Hermes profile 名（默认 tensorlab_worker；worker 按该 profile 拉起）"),
        module: str(
          "可选：模块标识（如 tl-linalg / toolbox-signal）。同一模块同一时刻只允许一个 worker；" +
            "沙箱与 cargo target 按模块固定，模块之间编译互不影响（一个独立模块 = 一个独立工程）",
        ),
      },
      ["title", "type", "spec"],
    ),
    handler: ({ id, title, type, spec, deps = [], forbidden = [], owner = null, assignee = DEFAULT_PROFILE, module = null }) => {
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
          forbidden: withBaselineForbidden(forbidden),
          owner,
          assignee,
          module: module || null,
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
        emit(state, "task.created", taskId, { type, title, module: task.module });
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
        // 任务离开/进入终态都回收其占用的槽位（幂等），并自动派发等待队列
        const slotReleased = slotReleaseAll(state, id);
        const dispatchedFromQueue = slotDispatchQueue(state);
        return { task, slotReleased, dispatchedFromQueue };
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
      "为任务创建隔离沙箱：仓库快照副本（robocopy，含未提交改动，无需 git/commit；排除 .git/.agents/.tmp/.screenshots/target/node_modules/dist）+ 任务说明书 WORKER_TASK.md，并登记 worker。" +
      "派发前先向 DSH 记账槽位（并发/GPU/内核上限统一仲裁）：拿不到槽位时不报错也不入队，返回 granted=false 由编排层稍后重试。" +
      "默认 autostart=true：Windows 上在独立 PowerShell 窗口实时显示输出（Tee 落盘日志），其它平台重定向到日志文件；" +
      "传 autostart=false 只建沙箱，传 command 可覆盖启动命令。",
    inputSchema: obj(
      {
        taskId: str("任务 id"),
        command: str("可选：覆盖启动命令（在沙箱内执行，detached）"),
        autostart: bool("是否立即无人值守拉起 worker，默认 true"),
        headless: bool("可选：跳过可视化窗口，直接重定向日志（默认 false=带窗口）"),
        sandbox: str("可选：复用已有沙箱目录（worker 死亡后按原沙箱重启，跳过快照复制与重复编译）"),
        prompt: str("可选：覆盖无人值守提示词（常驻 runtime 用它注入记忆与事件上下文）"),
      },
      ["taskId"],
    ),
    handler: async ({ taskId, command = null, autostart = true, headless = false, sandbox = null, prompt = null }) => {
      const s0 = readState();
      const task = requireTask(s0, taskId);
      if (task.status !== "pending" && task.status !== "rejected") {
        throw new Error(`task ${taskId} is ${task.status}; only pending/rejected can be dispatched`);
      }
      if (!depsSatisfied(s0, task)) throw new Error(`dependencies not satisfied: ${(task.deps || []).join(", ")}`);

      // 前置硬检查：hermes 的文件/终端工具全部依赖 bash，缺它整个 worker 是废的（只会空转烧 token）
      const toolchain = workerToolchainStatus();
      if (!toolchain.bash) {
        throw new Error(
          "worker 不可用：找不到 bash。hermes 的写文件/终端工具依赖 Git for Windows 的 bash；请把 GIT_EXE 指向 git.exe（或其 bin 目录加入 TL_WORKER_PATH）后重试",
        );
      }

      // 1) 先向 DSH 记账：拿不到槽位就不派发（硬上限 4 不报错也不入队，编排层轮询重试）
      const reserve = mutate((state) => {
        const t = requireTask(state, taskId);
        // 同一任务只允许一个存活 worker：否则两个 agent 会同时改同一个沙箱
        // （实测：pidFile 读取 EBUSY 触发重试，第二次拉起成功，第一次的超管进程留成了孤儿）
        const dup = Object.entries(state.workers).filter(
          ([, w]) => w.taskId === taskId && !["exited", "zombie"].includes(w.status),
        );
        if (dup.length) {
          return { ok: false, reason: "task-busy", detail: dup[0][0], snap: snapshot(state) };
        }
        // 模块互斥：一个独立模块同一时刻只允许一个 worker（模块内文件强耦合，两个 worker 必互相覆盖）
        const busy = moduleHolders(state, t.module);
        if (busy.length) {
          return { ok: false, reason: "module-busy", detail: `${t.module} ← ${busy[0]}`, snap: snapshot(state) };
        }
        const g = slotGrantable(state, taskId, t.type);
        if (!g.ok) return { ok: false, reason: g.reason, detail: g.detail, snap: snapshot(state) };
        slotGrant(state, taskId, t.type, "worker");
        return { ok: true };
      });
      if (!reserve.ok) {
        return {
          granted: false,
          autostarted: false,
          workerId: null,
          reason: reserve.reason,
          detail: reserve.detail,
          ...reserve.snap,
          hint:
            reserve.reason === "module-busy"
              ? "同一模块已有 worker 在跑：等它结束（worker 退出后模块锁自动释放）或先让该任务终态，再重新 spawn_worker"
              : reserve.reason === "task-busy"
                ? "该任务已有存活 worker：不要重复派发（一个任务只允许一个 worker）"
                : "槽位不足：任务保持 pending，待 release_slot / watchdog 释放后重新 spawn_worker",
        };
      }

      const workerId = `W-${taskId}-${Date.now().toString(36)}`;
      // 沙箱选择（模块制）：一个模块固定一个沙箱目录 → 目录里那份 cargo target 只属于这个模块，
      // 依赖编译一次、后续增量，模块之间互不干扰（Windows 式「公共库先编译、各模块各自编译」）。
      const moduleSlug = moduleSlugOf(task.module);
      const moduleSandbox = moduleSlug ? join(SANDBOX_ROOT, `mod-${moduleSlug}`) : null;
      // 每个模块一套独立 target（真正「各模块各自编译」）默认关闭：本机 target 已 89 GB、
      // C: 盘空间告急，一模块一份依赖产物会让磁盘瞬间爆掉。用 TL_ISOLATED_BUILD=1 显式开启。
      const isolatedBuild = Boolean(moduleSandbox) && process.env.TL_ISOLATED_BUILD === "1";
      const explicit = sandbox && existsSync(sandbox) ? sandbox : null;
      const worktree = moduleSandbox || explicit || join(SANDBOX_ROOT, workerId);
      // 模块沙箱：首次建快照，之后**直接复用**（不刷新）——仓库在外置 USB 盘上，
      // 764 个文件快照一次约 10 分钟，每轮都刷新会让派发慢到不可用。
      // 需要强制刷新时设 TL_MODULE_REFRESH=1；跨模块的过期由 runtime 的合并冲突预检兜底。
      const moduleExists = Boolean(moduleSandbox) && existsSync(moduleSandbox);
      const refreshModule = process.env.TL_MODULE_REFRESH === "1";
      const reused = moduleSandbox ? moduleExists && !refreshModule : Boolean(explicit);
      // 拉起不是事务性的：计划任务一旦 Start，后面任何一步抛错都会留下孤儿 worker
      // （实测 pidFile 读取 EBUSY → 本次失败 → 编排层重试 → 同一任务出现两个 agent 改同一沙箱）。
      // 因此在 catch 里必须把已经拉起的进程和计划任务收掉。
      let launchedTask = null;
      let launchedPid = null;
      try {
        mkdirSync(SANDBOX_ROOT, { recursive: true });
        if (!reused) copySandbox(worktree);
        // 共享 cargo 构建目录（经 config.toml 生效，不依赖 shell 环境继承）
        const cargoConfig = applySharedCargoTarget(worktree, isolatedBuild);
        // 沙箱基线清单：新建快照时写；复用时保留原基线（内容未变，diff 语义正确）
        if (!existsSync(join(worktree, MANIFEST_NAME)) || !reused) writeSandboxManifest(worktree);

        // 任务说明书：worker 的唯一输入
        const profile = profileStatus(task.assignee || DEFAULT_PROFILE);
        const logsDir = join(AGENT_DIR, "logs");
        mkdirSync(logsDir, { recursive: true });
        const logPath = join(logsDir, `${workerId}.log`);
        const launchCommand = unattendedCommand(profile.name, worktree, logPath);
        const interactiveCommand = `${HERMES} -p ${profile.name} --in "${worktree}"`;
        const brief = [
          `# ${task.id} — ${task.title}`,
          "",
          `- 类型：${task.type}`,
          `- 优先级：${task.priority}`,
          `- 模块：${task.module || "（未指定：按任务级沙箱处理）"}${task.module ? "（一个模块同一时刻只允许一个 worker）" : ""}`,
          `- 需要 GPU：${task.gpu ? "是（gpu_sim 任务，全局信号量 1）" : "否"}`,
          `- assignee（Hermes profile）：${profile.name}`,
          `- SOUL.md：${profile.soul}${profile.ready ? "" : "（缺失：profile 未初始化）"}`,
          `- 沙箱：${worktree}（仓库快照副本，含未提交改动；无需 commit）`,
          `- 工具链：bash=${toolchain.bash}；cargo=${toolchain.cargo || "未找到"}`,
          `- 拉起命令（无人值守·重定向）：${launchCommand}`,
          `- 人工接管：${interactiveCommand}`,
          `- 执行日志：${logPath}`,
          "",
          "## 完整规格",
          "",
          task.spec,
          "",
          "## 禁止修改（不可变清单）",
          "",
          ...withBaselineForbidden(task.forbidden).map((f) => `- ${f}`),
          "",
          "## 完成条件",
          "",
          "1. 代码通过 validator-service 的两层校验（cargo check/clippy/test；内核任务额外做物理守恒与残差校验）。",
          "2. 在说明书中逐条回应规格，不得自行假设未定义的接口。",
          "",
        ].join("\n");
        // 说明书必须与当前任务一致：模块沙箱跨任务复用，若沿用旧说明书 worker 会按上一个任务的规格干活。
        // 判据用首行任务 id，而不是 mtime。
        const briefPath = join(worktree, "WORKER_TASK.md");
        let needBrief = true;
        if (reused && existsSync(briefPath)) {
          try {
            needBrief = readFileSync(briefPath, "utf8").split("\n")[0].trim() !== `# ${task.id} — ${task.title}`;
          } catch {
            needBrief = true;
          }
        }
        if (needBrief) writeFileSync(briefPath, brief, "utf8");

        // 长提示词不走命令行：cmd 包装的 hermes.cmd 有 8191 字符上限，
        // runtime 注入记忆后实测超限 → worker 秒退（命令行太长）→ 无限重试。
        // 超过 1500 字符就把上下文写进沙箱的 RUN_CONTEXT.md，-z 只传短提示词。
        let effectivePrompt = prompt;
        if (effectivePrompt && effectivePrompt.length > 1500) {
          writeFileSync(join(worktree, "RUN_CONTEXT.md"), effectivePrompt, "utf8");
          effectivePrompt = null; // 回落到 UNATTENDED_PROMPT（已包含对 RUN_CONTEXT.md 的指引）
        }

        // 2) 拉起进程。Windows 上一律走「计划任务（交互会话）+ ps1 自报 PID」模式：
        //    - 计划任务脱离调用方 Job 对象，命令结束后不会被系统连带回收（detached spawn 会，实测秒级静默死亡）；
        //    - 交互会话保证窗口真实可见；
        //    - 判活只认 pidFile（worker 自身 PID），不信任任何包装进程。
        applyMaxTurnsConfig(profile.name);
        let pid = null;
        let pidFile = null;
        let windowCommand = null;
        let scheduledTask = null;
        const runCommand = command || (autostart ? launchCommand : null);
        if (runCommand && process.platform === "win32") {
          pidFile = join(logsDir, `${workerId}.pid`);
          const ps1Path = join(logsDir, `${workerId}.ps1`);
          const script = command
            ? commandLauncherScript(command, worktree, logPath, pidFile)
            : hermesLauncherScript(profile.name, worktree, logPath, pidFile, effectivePrompt);
          // BOM：PowerShell 5 对无 BOM 文件按 ANSI 解析，中文路径会乱码
          writeFileSync(ps1Path, "\uFEFF" + script, "utf8");
          scheduledTask = `TL-${workerId}`;
          const launchPs1 = join(logsDir, `${workerId}.launch.ps1`);
          writeFileSync(launchPs1, "\uFEFF" + scheduledTaskLauncherScript(scheduledTask, ps1Path), "utf8");
          windowCommand = `schtasks-run ${scheduledTask} → powershell -File "${ps1Path}"`;
          const r = spawnSync("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", launchPs1], {
            encoding: "utf8",
            timeout: 90_000,
          });
          if ((r.status ?? 1) !== 0) {
            throw new Error(`计划任务拉起失败 (exit ${r.status}): ${(r.stderr || r.stdout || "").trim()}`);
          }
          launchedTask = scheduledTask;
          // 轮询 pidFile 直到 worker 自报 PID（首行 Set-Content，通常 <3s）
          for (let i = 0; i < 40 && !pid; i++) {
            await new Promise((res) => setTimeout(res, 500));
            if (existsSync(pidFile)) {
              try {
                const p = Number(readFileSync(pidFile, "utf8").trim());
                if (Number.isFinite(p) && p > 0) pid = p;
              } catch {
                /* 文件刚创建/被占用：下一轮再读，不能因此中断派发 */
              }
            }
          }
          launchedPid = pid;
        } else if (runCommand) {
          const { spawn } = await import("node:child_process");
          const child = spawn(runCommand, { cwd: worktree, shell: true, detached: true, stdio: "ignore" });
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
            module: task.module || null,
            isolatedBuild,
            status: pid || pidFile ? "running" : "ready",
            pid,
            pidFile,
            sandbox: worktree,
            profile: profile.name,
            launchCommand,
            interactiveCommand,
            windowCommand,
            scheduledTask,
            logPath,
            startedAt: Date.now(),
            lastHeartbeat: Date.now(),
          };
          emit(state, "worker.spawned", taskId, {
            workerId,
            pid,
            profile: profile.name,
            module: task.module || null,
            windowed: Boolean(windowCommand),
          });
          return {
            granted: true,
            workerId,
            worktree,
            brief: join(worktree, "WORKER_TASK.md"),
            module: task.module || null,
            isolatedBuild,
            pid,
            profile,
            launchCommand,
            interactiveCommand,
            windowCommand,
            logPath,
            autostarted: Boolean(runCommand),
            windowed: Boolean(windowCommand),
            scheduledTask,
            reusedSandbox: reused,
            cargoConfig,
            toolchain,
            task: t,
            ...snapshot(state),
          };
        });
      } catch (err) {
        // 补偿：① 收掉已经拉起的孤儿 worker；② 归还槽位（否则配额泄漏）
        if (launchedTask) {
          try {
            spawnSync("powershell", [
              "-NoProfile",
              "-Command",
              `Stop-ScheduledTask -TaskName '${launchedTask}' -ErrorAction SilentlyContinue; Unregister-ScheduledTask -TaskName '${launchedTask}' -Confirm:$false -ErrorAction SilentlyContinue`,
            ], { encoding: "utf8", timeout: 60_000 });
          } catch {
            /* 计划任务已不存在 */
          }
        }
        if (launchedPid) {
          try {
            spawnSync("powershell", ["-NoProfile", "-Command", `Stop-Process -Id ${launchedPid} -Force -ErrorAction SilentlyContinue`], {
              encoding: "utf8",
              timeout: 30_000,
            });
          } catch {
            /* 进程已退出 */
          }
        }
        mutate((state) => {
          slotReleaseAll(state, taskId);
        });
        throw err;
      }
    },
  },
  {
    name: "env_info",
    description:
      "只读：返回本进程实际生效的关键配置（沙箱根、共享 cargo target、hermes 路径）。" +
      "用于确认重启后是否已重新加载 mcp.json 的环境变量（例如沙箱根是否已从 C: 切到 F:）。",
    inputSchema: obj({}),
    handler: () => ({
      pid: process.pid,
      version: VERSION,
      sandboxRoot: SANDBOX_ROOT,
      sandboxSource: SANDBOX_SOURCE,
      cargoTarget: process.env.TL_WORKER_CARGO_TARGET || null,
      isolatedBuild: process.env.TL_ISOLATED_BUILD === "1",
      hermesHome: HERMES_HOME,
      hermesExe: HERMES,
      profile: DEFAULT_PROFILE,
      node: process.version,
      cwd: process.cwd(),
    }),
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
        pidResolved: workerPid(w),
        alive: pidAlive(workerPid(w)),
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
    name: "list_profiles",
    description:
      "列出 Hermes profiles（<HERMES_HOME>/profiles/*），标注 SOUL.md 是否就绪。派单前用它确认 assignee 可用。",
    inputSchema: obj({}),
    handler: () => {
      const root = join(HERMES_HOME, "profiles");
      const names = existsSync(root)
        ? readdirSync(root, { withFileTypes: true })
            .filter((d) => d.isDirectory())
            .map((d) => d.name)
        : [];
      const out = {
        hermesHome: HERMES_HOME,
        defaultProfile: DEFAULT_PROFILE,
        profiles: names.map(profileStatus),
      };
      if (!names.length) out.hint = "no profiles yet: run `hermes profile create <name>` or create SOUL.md manually";
      return out;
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
        const slotReleased = slotReleaseAll(state, id);
        const dispatchedFromQueue = slotDispatchQueue(state);
        emit(state, "task.retry", id, { from, reason, removedWorkers: removed, slotReleased });
        return { task, removedWorkers: removed, slotReleased, dispatchedFromQueue };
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
