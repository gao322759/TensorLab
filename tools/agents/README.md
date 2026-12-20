# Hermes + DSH + Trae 多 agent 并行架构

三个 **零依赖** Node.js MCP 服务（MCP stdio / NDJSON），由 Trae 分别拉起，通过
`.agents/state.json`（文件锁 + 原子 rename）共享看板、并发槽位与事件流。

> 之所以零依赖手写：不引入 npm 包，因此不会与现有 Rust/Node 工具链产生任何版本冲突。

**这三个服务不需要「安装」**：它们是本仓库自带的 Node 脚本，注册进 Trae 即用。
npm 上不存在可用的 DSH Router 实现（`dsh-router@0.0.1` 的官方描述是
“name reserved; first release in development”，`dsh@1.0.1` 是无关的 JS shell），
`dsh-super-agent@0.0.5` 是 DeepSeek Harness 的场景预设/事件协议包、职能不是 router。
唯一需要外部安装的是 **Hermes CLI**（`hermes-agent`，提供 `hermes -p <profile>`）。

```
Trae (Orchestrator)
├── dsh-router       事件总线 / watchdog / 优先级队列 / 并发与 GPU 信号量
├── hermes-kanban    任务 CRUD / DAG / 状态机 / worker 沙箱（robocopy 目录快照）
├── validator-service 硬校验（cargo check+clippy+test；内核层 2 数值校验）
└── runtime          常驻主 agent（inbox / timers / memory / permissions / outbox + 验收与合并决策）
        │
        ├── .agents/state.json   ← 共享状态（worker、队列、事件、校验证据哈希）
        ├── .agents/inbox/       ← 事件收件箱 events.jsonl + timers.json + 租约
        ├── .agents/memory/      ← 跨 run 记忆（instructions / notes / messages / tasks / decisions）
        ├── .agents/outbox/      ← 发件箱 messages.jsonl + outbox.md（限速投递）
        └── .agents/worktrees/   ← 任务沙箱（仓库快照，含未提交改动；worker 每轮一次性拉起，沙箱复用）
```

## 一·五、常驻主 agent 运行时（runtime）

`tools/agents/runtime.mjs` 按 [Building always-on agents](https://claude.com/articles/building-always-on-agents)
实现：**常驻的是主 agent（编排者），worker 仍是每轮一次性拉起、结束即退出**。
主 agent 平时休眠，收到事件才醒来做一轮编排决策。

| 原语 | 落点 | 行为 |
|---|---|---|
| **事件收件箱** | `.agents/inbox/events.jsonl` | 一切触发先落盘：`task.assigned` / `timer.followup` / `timer.schedule`。JSONL 追加写、按 id 去重、状态 `pending→claimed→done/deferred`，**inbox 是事实来源**（处理失败放回 pending 下轮重试） |
| **定时器** | `.agents/inbox/timers.json` | `followup`（一次性复查）与 `schedule`（周期）。每 tick 扫描到期项 → 投递事件 → followup 标记完成 / schedule 顺延 |
| **记忆** | `.agents/memory/` | `instructions.md`（用户指令，每轮加载）、`notes/index.md`、`messages.md`、`tasks/<id>.md`（任务进度）、**`decisions.md`（主 agent 决策记录，审计线索）** |
| **权限** | `.agents/memory/permissions.md` | 命中「需人工审批」→ 事件置 `deferred`、不启动 run，并发审批请求到发件箱 |
| **发件箱** | `.agents/outbox/messages.jsonl` → `outbox.md` | 结论先入队，dispatcher 按 `TL_OUTBOX_MIN_GAP`（默认 5 分钟）限速聚合投递 |

### 每个 tick 主 agent 做的编排决策

1. **定时器**到期 → 投递事件
2. **run 结束**（worker 退出）→
   - 有沙箱产出 → 任务置 `review` → **调 validator-service 跑硬校验**
     - 通过 → **合并沙箱改动回主仓库** → `passed` → 写决策记忆 + 发件箱
     - 未通过 → `rejected` → 记录失败项 → 退回 `pending` 并投递重试事件
   - 无产出 → 计数 +1 → 重试；连续 `TL_MAX_ATTEMPTS` 次 → `rejected` 等人工介入
3. **事件** → 依赖满足且有空闲 run 位 → 组装提示词（用户指令 + 该任务进度记忆 + 触发事件 + 规格指针）拉起一次性 worker
4. **发件箱**限速投递

**单活跃 worker**：inbox 目录下有租约 `.lease`（成员 PID），同一时刻只有一个 runtime 消费事件。
**run 记录**：`.agents/runtime.json` 记录 `R1..Rn` → 任务 → worker → 沙箱；沙箱按任务复用（省掉重复复制与编译），但 **worker 进程本身不常驻**。
**切换接管**：runtime 启动时会把看板上仍在 running 的遗留 worker 纳入管理，否则它们退出后任务会永远停在 running。

启动方式（计划任务，脱离调用方 Job 对象，RunLevel Highest 才能连上 hermes gateway）：

```powershell
$ps1 = '<repo>\.agents\logs\runtime.ps1'   # 已生成，ASCII-only
$arg = '-NoProfile -ExecutionPolicy Bypass -File "' + $ps1 + '"'
$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg -WorkingDirectory '<repo>'
$prin = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Highest
Register-ScheduledTask -TaskName 'TL-runtime' -Action $act -Principal $prin -Force
Start-ScheduledTask -TaskName 'TL-runtime'
```

| 环境变量 | 默认 | 作用 |
|---|---|---|
| `TL_RUNTIME_MS` | `30000` | tick 间隔（定时器扫描 + 事件消费 + 发件箱投递） |
| `TL_RESIDENT_SLOTS` | `2` | 同时进行的 run 上限（I/O 受限，不宜过大） |
| `TL_MAX_ATTEMPTS` | `3` | 连续无产出重试上限，超过置 `rejected` |
| `TL_OUTBOX_MIN_GAP` | `300000` | 发件箱投递最小间隔（限速） |

> 边界：runtime 只做**调度与记账**，不做代码验收判定。run 结束后任务进 `review`，
> 硬校验（层 1 + 内核层 2）与合并评审由编排层仲裁。
> ⚠️ 启动 ps1 必须纯 ASCII：PowerShell 5 把无 BOM 文件按 ANSI 解析，中文注释会让脚本静默不执行。

## 一·六、模块制派发与并行验收

目标：**一个独立模块 = 一个独立工程 = 一个 worker**。公共库先编译一次，之后各模块各自增量编译，互不影响。

| 概念 | 落点 | 说明 |
|---|---|---|
| 模块 | `create_task({ module })` | 取 crate 名（`tl-linalg`）或路径式名（`toolbox/signal`） |
| 模块互斥 | `shared/state.mjs: moduleHolders` | 同一模块同一时刻只允许一个 worker（模块内文件强耦合，两个 worker 必互相覆盖）；worker 退出即自动释放 |
| 模块沙箱 | `<TL_SANDBOX_DIR>/mod-<slug>` | 按模块固定路径，跨任务复用；每轮 robocopy `/E` 增量刷新基线（不删 `target/`） |
| 模块构建目录 | 沙箱 `.cargo/config.toml` 的 `target-dir` | 默认复用主仓库热 target；`TL_ISOLATED_BUILD=1` 时改为沙箱自己的 `target/` |
| 预热 | `node tools/agents/warm.mjs --all` | 先建沙箱 + 编译依赖（共同库），首个任务不再付冷编译 |

验收改两段式（`runtime.mjs: startValidation`）：

1. **沙箱阶段（可并行）**：`fmt` + toolbox 专项对比（`tests/toolbox_compare.mjs --category X`，`cwd=沙箱`、`TL_TOOLBOX_DIR=沙箱/toolbox`）。不碰主仓库，并发上限 `TL_VALIDATE_PARALLEL`（默认 2）；MATLAB 全局单实例排队。
2. **合并闸门（全局串行）**：备份 → 合并 → 主仓库 `fmt + layers + check (+ test_pkg)` 增量校验；失败按备份回滚。

为什么拆：旧实现「先合并再校验」让所有任务共用一份热 target，cargo 独占锁 target → 验收被强制串行
（4 个 worker 也只有 1 个在验收）。拆开后慢操作（专项对比、模块编译）可并行，快操作（增量 check）串行。

磁盘约束：主仓库 `target/` 已 89 GB，本机 C: 盘空间告急（沙箱根因此放在 `F:\TL-sandboxes`）。
所以**默认不为每个模块单独 target**；要真隔离先确认磁盘，再开 `TL_ISOLATED_BUILD=1` 并跑 `warm.mjs`。
并行容量上界 ≈ 由单次验收耗时决定（约 10 个），瓶颈是合并闸门吞吐，不是 Hermes 本身。



## 一、组装与自测

```powershell
node tools/agents/selftest.mjs      # 47 条断言：MCP 握手 + 调度规则（含 spawn 记账/满载拒绝/模块互斥）+ 看板状态机 + 窗口化拉起 + watchdog
```

自测会真实拉起三个服务进程、走完整 MCP 握手，并验证：并发上限、队列派发、GPU 信号量、内核限流、
DAG 依赖、非法状态迁移、worktree 沙箱、spawn 槽位记账、满载拒绝派发、窗口化拉起（stub worker +
pidFile 判活）、watchdog（进程退出回收槽位）、校验证据哈希。

## 二、注册到 Trae

写入用户级配置 `%APPDATA%\Trae CN\User\mcp.json`（本机已注册，保留原有 `craft-anything`）：

```json
{
  "mcpServers": {
    "dsh-router": {
      "command": "D:\\Program Files\\nodejs\\node.exe",
      "args": ["f:\\软件开发\\TensorLab\\tools\\agents\\dsh-router\\server.mjs"],
      "env": { "TL_MAX_CHILDREN": "4", "TL_GPU_LIMIT": "1", "TL_KERNEL_LIMIT": "1" }
    },
    "hermes-kanban": {
      "command": "D:\\Program Files\\nodejs\\node.exe",
      "args": ["f:\\软件开发\\TensorLab\\tools\\agents\\hermes-kanban\\server.mjs"],
      "env": { "GIT_EXE": "D:\\Program Files\\Git\\cmd\\git.exe" }
    },
    "validator-service": {
      "command": "D:\\Program Files\\nodejs\\node.exe",
      "args": ["f:\\软件开发\\TensorLab\\tools\\agents\\validator-service\\server.mjs"],
      "env": { "CARGO_EXE": "C:\\Users\\admin\\.cargo\\bin\\cargo.exe" }
    }
  }
}
```

`CARGO_EXE` 必须写绝对路径（validator 用，本机 cargo 不在系统 PATH）。
`GIT_EXE` 已不再被派发路径使用（沙箱改为 robocopy 快照），保留在 env 中无害。

可选环境变量：

| 变量 | 默认 | 作用 |
|---|---|---|
| `TL_AGENT_DIR` | `<repo>/.agents` | 状态目录（自测用临时目录隔离） |
| `TL_MAX_CHILDREN` | `4` | 全局并发上限（i7-10750H + 16 GB 的硬上限） |
| `TL_GPU_LIMIT` | `1` | GTX1650Ti 信号量：同一时刻只允许 1 个 GPU 任务 |
| `TL_KERNEL_LIMIT` | `1` | 仿真内核任务并发限流 |
| `TL_WATCHDOG_MS` | `60000` | 自动看门狗巡检周期（毫秒）；`0` 关闭；独立守护进程同用此变量 |
| `TL_WATCHDOG_STALE_MS` | `120000` | 无 pid 记录的 worker 的心跳兜底超时（毫秒） |
| `TL_WORKER_CARGO_TARGET` | 空（=隔离） | 共享 cargo 构建目录（建议 `<repo>/target`）。设置后 worker 增量编译；不设则每个 worker 独立 `target`（全量编译，USB 硬盘上极慢） |
| `TL_SANDBOX_DIR` | `<repo>/.agents/worktrees` | 沙箱根目录。**必须放在有空间的盘、且不能位于仓库内**（否则快照递归）；本机为 `F:\TL-sandboxes`（C: 已满） |
| `TL_VALIDATE_PARALLEL` | `2` | 沙箱阶段并行验收上限（合并闸门仍全局串行） |
| `TL_ISOLATED_BUILD` | 未设 | `1` = 每个模块沙箱用自己的 `target/`（真隔离，磁盘代价大；开启前先跑 `warm.mjs`） |
| `TL_WORKER_PATH` | 空 | 追加到 worker PATH 的目录（分号分隔）；默认从 `GIT_EXE`/`CARGO_EXE` 推导 bash 与 cargo |
| `TL_NUMERIC_SCRIPT` | 空 | 层 2 数值/守恒校验脚本路径（`node <script>`） |

## 三、调度规则

| 规则 | 实现位置 | 行为 |
|---|---|---|
| `max_concurrent_children = 4` | `dsh-router.acquire_slot` | 第 5 个任务不报错，而是入队并返回 `queuePosition` |
| `spawn_worker` 自动记账 | `hermes-kanban.spawn_worker` | 拉起前先走与 `acquire_slot` 相同的授予逻辑（含 GPU/内核配额）；拿不到槽位时**不报错也不入队**，返回 `granted=false`，任务保持 pending，由编排层稍后重试 |
| 任务离开 running 自动释放 | `hermes-kanban.update_task / retry_task` | 任何状态迁移都会幂等回收该任务占用的槽位，并自动派发等待队列 |
| `task_tag = gpu_sim` 信号量 1 | 同上 | 第二个 GPU 任务返回 `gpu-busy`；GPU 与普通槽位同时占用/释放 |
| 任务类型 `ui / plugin / io / solver_kernel` | `shared/state.mjs POLICY.priority` | 优先级 `ui=plugin=30 > io=20 > solver_kernel=10` |
| 内核任务限流 | `dsh-router` + `hermes-kanban` | 并发 1（`kernel-throttled`），优先级最低，出队排最后 |

出队顺序：优先级降序 → 入队时间升序；`release_slot` / `update_task` / 看门狗巡检后自动再派发。

## 三·五、看门狗（自动监视）

巡检主体在 `shared/state.mjs sweepWorkers`，三种触发方式共用同一实现：

| 触发 | 说明 |
|---|---|
| `dsh-router.watchdog_sweep` 工具 | 手动触发（编排层随时可调） |
| dsh-router 内置定时器 | 每 `TL_WATCHDOG_MS`（默认 60s）自动巡检 |
| `tools/agents/watchdog-daemon.mjs` 独立守护进程 | MCP 服务进程未重启（仍跑旧代码）期间的过渡，或独立部署 |

巡检语义（只看进程，不看心跳）：

- `alive === false`（进程确实退出）→ worker 标 `exited`，回收其槽位/GPU/内核配额，派发等待队列，发 `worker.exited` 事件。
- `alive === true` → 心跳再旧也不动（长编译/长算例不会被误杀）。
- `alive === null`（无 pid 记录）→ 按 `TL_WATCHDOG_STALE_MS` 心跳兜底。
- **进程退出 ≠ 任务失败**（hermes 跑完也会正常退出）：是否把任务回炉由编排层仲裁（poll_events 里看 `worker.exited`）。

判活依据是 **pidFile 自报 PID**：worker 启动脚本第一行把自身 PID 写入 `.agents/logs/<workerId>.pid`。
不要依赖包装进程（`cmd /c ...`）的 pid——实测无控制台的 detached 包装进程约 1.5 秒内静默死亡。

启动守护进程（独立最小化控制台）：

```powershell
Start-Process -WindowStyle Minimized -WorkingDirectory "f:\软件开发\TensorLab" -FilePath "cmd.exe" -ArgumentList "/c", "node tools\agents\watchdog-daemon.mjs > .agents\logs\watchdog-daemon.log 2>&1"
```

## 四、标准工作流

```text
1. hermes-kanban.create_task  { id, title, type, spec, deps, forbidden, assignee }
2. hermes-kanban.dag          确认 ready / blocked
3. hermes-kanban.spawn_worker { taskId }   → 自动记账槽位 + 仓库快照沙箱 + WORKER_TASK.md + 可见控制台
4. worker 完成（进程退出，看门狗自动标 exited 并回收槽位）
5. update_task 到 review；validator-service.validate { taskId } → verdict + evidenceSha256
6. pass → update_task(passed)；fail → update_task(rejected) → retry_task(reason)
7. 周期性巡检（自动）：dsh-router 内置定时器 / watchdog-daemon / 手动 watchdog_sweep
```

**沙箱 = 目录快照，不是 git worktree**（2026-11-14 起）：`spawn_worker` 用 `robocopy /E` 把仓库复制到
`.agents/worktrees/<workerId>`（排除 `.git` / `.agents` / `.tmp` / `.screenshots` / `target` / `node_modules` / `dist`）。
要点：

- **包含工作区未提交的最新改动**——不依赖任何 commit；worker 永远不被要求提交，也没有任何远端。
- **不需要 git**（本机 git worktree add 实测 400s+，robocopy 秒级）；历史 = 沙箱目录 + 日志 + 校验证据哈希，全在本机。
- 排除 `.agents` 同时防止递归复制（沙箱本身就在 `.agents/worktrees/` 下）。
- 排除 `target` 意味着 worker 首次编译是全量构建。**2026-11-14 决策：启用 `TL_WORKER_CARGO_TARGET`**，
  把 worker 的 `CARGO_TARGET_DIR` 指向主仓库已有的 `target/`：
  - 收益：从「每个 worker 从零全量编译（USB 硬盘上 30 分钟以上）」变为增量编译，实测 `cargo build` 单次即 241 秒；
  - 代价：**构建产物不再隔离**（源码沙箱仍隔离）；并发编译时 cargo 会按锁串行排队；
  - 这是经过人工确认的契约变更，替代原先「每个 worker 独立编译环境」的要求。不设该变量则退回完全隔离模式。
- **必须显式给 `/R:2 /W:1`**：robocopy 默认重试 1000000 次、每次等 30 秒，碰到一个被占用文件就永久挂起。
- **本机仓库在外置 USB 硬盘上（F: TOSHIBA EXT）**：实测复制 230 个小文件到 F: 需 **142 秒**，
  同样内容复制到 C: 仅 **0.5 秒**（慢 284 倍）。因此单次沙箱快照要 5–10 分钟、
  worker 全量编译也要更久——**I/O 是本机真正的瓶颈**，派单要按 I/O 节流而不是只看槽位数。
  可用 `TL_SANDBOX_DIR` 把沙箱根指向 SSD（当前 C: 仅剩 1.7 GB、D: 剩 5 GB，暂不可行）。

**worker 完成后的合并**：编排层直接把沙箱内改动文件拷回主工作区（规格的 forbidden 清单限定改动范围，
验收时逐文件核对），无需 git merge。

`spawn_worker` **默认无人值守且带可视化窗口**（Windows，`autostart=true`）。跳链如下：

```
hermes-kanban（node，在 Trae 的 Job 对象里）
  └─ powershell -File <workerId>.launch.ps1
       └─ Register-ScheduledTask -RunLevel Highest + Start-ScheduledTask    ← 脱离 Job、提权、交互会话
            └─ powershell -File <workerId>.ps1                              ← 第一行自报 PID 到 .pid
                 └─ hermes -p <profile> --in <sandbox> --yolo -z "<提示词>" | Tee-Object <log>
```

三条硬性要求，缺一 worker 就静默死亡（均已实测踩过）：

| 要求 | 不满足的后果 |
|---|---|
| 必须经**计划任务（交互会话，RunLevel Highest）**拉起 | 直接 `detached spawn` 的进程在**调用方命令结束时被 Job 对象连带回收**（实测 90 秒内静默死亡）；不提权则连不上管理员权限的 hermes gateway，报 `gateway_elevated` 后立刻退出 |
| ps1 必须注入 **Git 的 bin 目录**（提供 bash） | hermes 的文件/终端工具全部依赖 bash，缺它所有写文件报 `No shell found`，worker 空转烧 token 却做不出任何东西 |
| ps1 必须设 `PYTHONUNBUFFERED=1` | Python 在管道下块缓冲，窗口与日志长时间空白 |

`TL_WORKER_PATH`（分号分隔）可追加额外的工具目录；默认从 `GIT_EXE` / `CARGO_EXE` 自动推导 bash 与 cargo 位置。
`spawn_worker` 在建沙箱前会做**前置硬检查**：找不到 bash 直接报错，不浪费一次沙箱复制。

`headless` 参数在 Windows 计划任务模式下不再产生最小化效果（窗口由任务计划在交互会话中打开）。
传 `autostart=false` 则只建沙箱，返回 `launchCommand`（无人值守重定向版）与 `interactiveCommand`（人工接管）
由外部接手；`worker_status` 额外返回 `alive`（pidFile 判活）、`pidResolved` 与 `logPath`。

> **历史教训（2026-11-14）**：旧版用 `spawn(cmd, {shell:true, detached:true, stdio:"ignore"})` 直接拉起
> `hermes ... > log`——在无控制台的 MCP 服务进程里，这种 detached 包装进程约 1.5 秒内静默死亡，
> hermes 根本没跑，日志 0 字节，看板上任务却停在 running。修复后一律走
> 「ps1 自报 PID + `start` 新控制台」模式；真实控制台是 detached 子进程存活的前提。

无人值守的三个硬性开关：

| 开关 | 作用 |
|---|---|
| `-z` / `--oneshot` | 一次性提示词执行，跑完即退出，不进入交互等待 |
| `--yolo` | 自动放行工具调用，避免无人应答的审批阻塞 |
| `> <log> 2>&1` | 输出全量落盘，供仲裁与证据哈希取证 |

规格有歧义时，worker 被要求**停止并在 `WORKER_TASK.md` 顶部写 `## BLOCKED` 段**，禁止自行补齐设计。

`forbidden` 清单由 `create_task` 自动注入**全局底线禁令**（调用方无法撤销，始终排第一条）：

> 禁止修改工作目录（worker 的 git worktree）之外的任何文件；开发环境自身的缓存与构建产物除外。

派单时 `spawn_worker` 会再合并一次，因此本次改动之前创建的历史任务同样受约束。

## 五、Hermes Profile（worker 的系统提示）

看板按 **profile** 拉起 worker：`hermes -p <profile>`，profile 的 `SOUL.md` 就是该 worker
专属的系统提示，因此**每个 worker 自动继承 TensorLab 开发规则**。

| 项 | 值 |
|---|---|
| 默认 profile | `tensorlab_worker`（可用 `HERMES_PROFILE` 覆盖） |
| 提示词位置 | Windows: `%LOCALAPPDATA%\hermes\profiles\tensorlab_worker\SOUL.md`（本机已写入）；其它平台 `~/.hermes/profiles/...` |
| 看板任务字段 | `assignee`（`create_task` 时可指定，默认 `tensorlab_worker`） |
| 派单产物 | `WORKER_TASK.md` 顶部标注 assignee / SOUL.md 路径 / `launchCommand` |
| 查询 | `hermes-kanban.list_profiles` 列出所有 profile 及 `SOUL.md` 是否就绪 |

创建新 profile（**必须用 CLI**，手建目录缺 `config.yaml` 不会被 `hermes profile list` 识别）：

```bash
hermes profile create <name> --description "..."
# 然后用自定义提示词覆盖生成的 SOUL.md
hermes profile list          # 应能看到 <name>
```

> Windows 上 hermes 的默认根是 `%LOCALAPPDATA%\hermes`（不是 `~/.hermes`）。
> 看板与本文件均按此规则解析；可用 `HERMES_HOME` 环境变量覆盖。

> 顶层 Orchestrator 派单规范：**所有** `create_task` 必须显式带 `assignee`，
> 且 `forbidden` 清单要列出该 worker 不得触碰的顶层 trait / 全局接口 / 配置文件。
> `spec` 存在歧义时先停派并上报，不允许 worker 自行补齐设计。

## 六、校验分层

| 层 | 触发 | 内容 |
|---|---|---|
| 层 1 通用 | 所有任务 | `cargo check` / `clippy -D warnings` / `cargo test` / `cargo fmt --check` / `xtask layers` |
| 层 2 内核 | `type = solver_kernel` 或 `gpu_sim` | `cargo test -p tl-kernel --lib` + `TL_NUMERIC_SCRIPT`（物理守恒 / 残差收敛） |

层 2 不允许任何放宽：脚本缺失时该项记为 `skipped`，但 `verdict` 仍由层 1 决定——
生产发布前应配置 `TL_NUMERIC_SCRIPT` 并把 `skipped` 视为不通过。

## 七、状态与清理

- 运行时状态在 `.agents/`（已 gitignore）：`state.json`、`state.lock`、`worktrees/`
  （每个 worker 的沙箱快照）、`logs/`（`<workerId>.log` 输出、`.pid` 判活、`.ps1` 启动脚本、`watchdog-daemon.log`）。
- 查看板：`hermes-kanban.board`；看资源：`dsh-router.router_status`；看 worker：`hermes-kanban.worker_status`。
- 清理沙箱：`retry_task` 会删 worker 记录并归还槽位；沙箱目录直接删除
  `.agents/worktrees/<id>` 即可（普通目录，无 git 注册）。
