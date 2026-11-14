# Hermes + DSH + Trae 多 agent 并行架构

三个 **零依赖** Node.js MCP 服务（MCP stdio / NDJSON），由 Trae 分别拉起，通过
`.agents/state.json`（文件锁 + 原子 rename）共享看板、并发槽位与事件流。

> 之所以零依赖手写：不引入 npm 包，因此不会与现有 Rust/Node 工具链产生任何版本冲突。

```
Trae (Orchestrator)
├── dsh-router       事件总线 / watchdog / 优先级队列 / 并发与 GPU 信号量
├── hermes-kanban    任务 CRUD / DAG / 状态机 / worker 沙箱（独立 git worktree）
└── validator-service 硬校验（cargo check+clippy+test；内核层 2 数值校验）
        │
        └── .agents/state.json   ← 共享状态（worker、队列、事件、校验证据哈希）
            .agents/worktrees/   ← 每个 worker 的隔离 worktree
```

## 一、组装与自测

```powershell
node tools/agents/selftest.mjs      # 26 条断言：MCP 握手 + 调度规则 + 看板状态机
```

自测会真实拉起三个服务进程、走完整 MCP 握手，并验证：并发上限、队列派发、
GPU 信号量、内核限流、DAG 依赖、非法状态迁移、worktree 沙箱、watchdog、校验证据哈希。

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

`GIT_EXE` / `CARGO_EXE` 必须写绝对路径：本机 git 与 cargo 都不在系统 PATH 上。

可选环境变量：

| 变量 | 默认 | 作用 |
|---|---|---|
| `TL_AGENT_DIR` | `<repo>/.agents` | 状态目录（自测用临时目录隔离） |
| `TL_MAX_CHILDREN` | `4` | 全局并发上限（i7-10750H + 16 GB 的硬上限） |
| `TL_GPU_LIMIT` | `1` | GTX1650Ti 信号量：同一时刻只允许 1 个 GPU 任务 |
| `TL_KERNEL_LIMIT` | `1` | 仿真内核任务并发限流 |
| `TL_NUMERIC_SCRIPT` | 空 | 层 2 数值/守恒校验脚本路径（`node <script>`） |

## 三、调度规则

| 规则 | 实现位置 | 行为 |
|---|---|---|
| `max_concurrent_children = 4` | `dsh-router.acquire_slot` | 第 5 个任务不报错，而是入队并返回 `queuePosition` |
| `task_tag = gpu_sim` 信号量 1 | 同上 | 第二个 GPU 任务返回 `gpu-busy`；GPU 与普通槽位同时占用/释放 |
| 任务类型 `ui / plugin / io / solver_kernel` | `shared/state.mjs POLICY.priority` | 优先级 `ui=plugin=30 > io=20 > solver_kernel=10` |
| 内核任务限流 | `dsh-router` + `hermes-kanban` | 并发 1（`kernel-throttled`），优先级最低，出队排最后 |

出队顺序：优先级降序 → 入队时间升序；`release_slot` / `watchdog_sweep` 后自动再派发。

## 四、标准工作流

```text
1. hermes-kanban.create_task  { id, title, type, spec, deps, forbidden }
2. hermes-kanban.dag          确认 ready / blocked
3. dsh-router.acquire_slot    { taskId, tag }            → granted 或排队
4. hermes-kanban.spawn_worker { taskId, base }            → 独立 worktree + WORKER_TASK.md
5. worker 完成 → update_task 到 review
6. validator-service.validate { taskId }                  → verdict + evidenceSha256
7. pass → update_task(passed)；fail → update_task(rejected) → retry_task(reason)
8. dsh-router.release_slot    { taskId }                  → 自动派发队列
9. 周期性 dsh-router.watchdog_sweep { staleMs }           → zombie 回收 + 悬空配额释放
```

`spawn_worker` 的 `command` 参数可让沙箱直接拉起执行进程（detached）；不传则只建沙箱，
由 Trae 的子 agent 接管（`worker_status` 查心跳）。

## 五、校验分层

| 层 | 触发 | 内容 |
|---|---|---|
| 层 1 通用 | 所有任务 | `cargo check` / `clippy -D warnings` / `cargo test` / `cargo fmt --check` / `xtask layers` |
| 层 2 内核 | `type = solver_kernel` 或 `gpu_sim` | `cargo test -p tl-kernel --lib` + `TL_NUMERIC_SCRIPT`（物理守恒 / 残差收敛） |

层 2 不允许任何放宽：脚本缺失时该项记为 `skipped`，但 `verdict` 仍由层 1 决定——
生产发布前应配置 `TL_NUMERIC_SCRIPT` 并把 `skipped` 视为不通过。

## 六、状态与清理

- 运行时状态在 `.agents/`（已 gitignore）：`state.json`、`state.lock`、`worktrees/`。
- 查看板：`hermes-kanban.board`；看资源：`dsh-router.router_status`。
- 清理沙箱：`retry_task` 会删 worker 记录；worktree 目录需手动
  `git worktree prune` + 删除 `.agents/worktrees/<id>`。
