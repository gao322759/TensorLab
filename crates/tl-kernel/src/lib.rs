//! TensorLab L2 — 内核引擎门面。
//!
//! 封装 `runmat_core::RunMatSession`：
//! - 阻塞执行 m 源码（内部驱动 async，同步语义）
//! - 事件提取（streams / display_events / diagnostics）
//! - 变量快照（workspace_snapshot → VariableInfo）
//! - 图窗导出（figures_touched → FigureScene JSON）
//!
//! 三个 App（CLI / Tauri / MCP）都经由本层，绝不直接触碰 runmat 类型。

use runmat_core::abi::{
    DiagnosticSeverity, DisplayLabel, ExecutionRequest, HostExecutionPolicy, SourceInput,
};
use runmat_core::abi::{ExecutionOutcome, RuntimeDiagnostic};
use runmat_core::{
    CompatMode, ExecutionStreamKind, NumericPreviewValue, RunError, RunMatSession,
    WorkspaceMaterializeOptions, WorkspaceMaterializeTarget,
};
use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicBool;
use std::sync::Arc;
use std::time::Instant;
use tl_types::{
    body_text, echo_line, DiagnosticPayload, FigurePayload, RunReport, StreamEntryPayload,
    VariableInfo,
};

pub mod debug;

/// 变量面板单次最多展示的数值个数（快照默认只有 16 个）。
const WORKSPACE_PREVIEW_ELEMENTS: usize = 128;
/// 超过该元素数不再逐变量物化，避免大矩阵拖慢每次 run。
const WORKSPACE_MATERIALIZE_LIMIT: usize = 4096;

/// TensorLab 侧兼容档位（`(a) 通模式档` 的落点）。
///
/// 刻意**不**直接暴露 `runmat_core::CompatMode`：App 层（CLI / Tauri / MCP）
/// 不允许直接依赖 runmat 类型，档位只在 `tl-kernel` 边界翻译一次。
///
/// - `Matlab`（默认）：RunMat-only 扩展全部关闭；`char` 等扩展输入按历史错误抛出；
/// - `RunMat`：打开 RunMat-only 扩展（含 `char` → `double` 隐式转换）。
///
/// 档位随执行请求进内核：`runmat-core\src\session\run.rs:457` 写入会话，
/// `:342` → `config.rs:8-17` 用**同一个** `compat_mode` 同时设置 parser 语言模式与
/// runtime 扩展开关，因此**结构上不存在「只通一个门」的半开态**。
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum KernelCompatMode {
    #[default]
    Matlab,
    RunMat,
}

impl KernelCompatMode {
    /// 解析档位名（`matlab` / `runmat`，大小写与首尾空白不敏感）。
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "matlab" => Some(Self::Matlab),
            "runmat" => Some(Self::RunMat),
            _ => None,
        }
    }

    /// 档位名（用于回显/诊断）。
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Matlab => "matlab",
            Self::RunMat => "runmat",
        }
    }

    /// 从环境变量 `TENSORLAB_COMPAT_MODE` 读取档位。
    ///
    /// - 未设置 ⇒ `Matlab`（**默认仍是关门**）；
    /// - 取值非法 ⇒ 返回错误，**不静默回落**（静默回落会把「我以为开了」变成假证据）。
    pub fn from_env() -> anyhow::Result<Self> {
        match std::env::var("TENSORLAB_COMPAT_MODE") {
            Err(std::env::VarError::NotPresent) => Ok(Self::Matlab),
            Err(err) => Err(anyhow::anyhow!("TENSORLAB_COMPAT_MODE unreadable: {err}")),
            Ok(raw) => Self::parse(&raw).ok_or_else(|| {
                anyhow::anyhow!(
                    "TENSORLAB_COMPAT_MODE='{raw}' is not supported (expected 'matlab' or 'runmat')"
                )
            }),
        }
    }

    fn to_runmat(self) -> CompatMode {
        match self {
            Self::Matlab => CompatMode::Matlab,
            Self::RunMat => CompatMode::RunMat,
        }
    }
}

pub struct Engine {
    session: RunMatSession,
    /// 兼容档位（默认 `Matlab`）。只用于构造执行请求，不参与别的语义。
    compat_mode: KernelCompatMode,
}

/// 已编译的固定函数单元。
///
/// 对同一个函数反复调用时，用 `Engine::compile_function_*` 编译一次，
/// 再用 `invoke_compiled_function` 重复执行，可绕过动态文件解析
/// （实测约 2–3x 于普通 `Engine::run` 的函数调用路径）。
pub struct CompiledFunction {
    unit: runmat_core::ExecutableUnit,
    function: String,
}

/// 内核执行统计（JIT/VM 诊断用，不进入冻结的 IPC 契约）。
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct KernelStats {
    pub total_executions: usize,
    pub jit_compiled: usize,
    pub interpreter_fallback: usize,
    pub native_osr_transfers: usize,
    pub vectorized_native_regions: u64,
}

impl Engine {
    pub fn new() -> anyhow::Result<Self> {
        Self::with_jit(true)
    }

    /// 创建引擎并显式选择是否启用 Cranelift JIT。
    ///
    /// - `true`：默认路径，RunMat tiering 在重复执行后进入 JIT 层；
    /// - `false`：解释器-only，用于 VM/JIT 性能对照与回归测试。
    pub fn with_jit(enable_jit: bool) -> anyhow::Result<Self> {
        Self::with_jit_and_compat(enable_jit, KernelCompatMode::from_env()?)
    }

    /// 创建引擎并显式指定兼容档位（默认档 = `KernelCompatMode::Matlab`）。
    ///
    /// 档位只落进执行请求；`Matlab` 档的可见行为与改造前逐字一致。
    pub fn with_jit_and_compat(
        enable_jit: bool,
        compat_mode: KernelCompatMode,
    ) -> anyhow::Result<Self> {
        let session = RunMatSession::with_options(enable_jit, false)?;
        // 调试器 stop 语义需要直接置内核中断标志（见 debug.rs）
        debug::set_interrupt_handle(session.interrupt_handle());
        let mut engine = Engine {
            session,
            compat_mode,
        };
        engine.mount_toolbox();
        Ok(engine)
    }

    /// 当前兼容档位。
    pub fn compat_mode(&self) -> KernelCompatMode {
        self.compat_mode
    }

    /// 运行期切换兼容档位（下一次执行即生效）。
    pub fn set_compat_mode(&mut self, compat_mode: KernelCompatMode) {
        self.compat_mode = compat_mode;
    }

    /// 把仓库根 `toolbox/` 挂到内核搜索路径（见 docs/decisions.md ADR-012）。
    ///
    /// 目录下的纯 m-script 函数（`toolbox/<domain>/<fn>.m`）经逐目录 `addpath`
    /// 后即可被 m 代码调用，用于补齐内核未提供的 R2026a 函数。
    /// 这里显式枚举子目录，而不是 `genpath`：避免扫描隐藏/临时目录，也让搜索
    /// 路径在启动时就确定下来（函数调用路径无需再大范围遍历）。
    /// 找不到目录时输出警告并跳过（发行物可能不含源目录）。
    fn mount_toolbox(&mut self) {
        let Some(dir) = toolbox_dir() else {
            eprintln!(
                "warning: toolbox directory not found; m-script toolbox functions are unavailable"
            );
            return;
        };
        let dirs = collect_toolbox_dirs(Path::new(&dir));
        if dirs.is_empty() {
            eprintln!("warning: toolbox directory '{dir}' contains no subdirectories");
            return;
        }
        let mut src = String::new();
        for d in dirs {
            // m 字符串里的单引号需要双写，避免路径含 ' 时生成非法 addpath。
            let path = d.to_string_lossy().replace('\\', "/").replace('\'', "''");
            src.push_str(&format!("addpath('{path}');\n"));
        }
        let report = self.run("<toolbox>", &src);
        if report.error.is_some() {
            // 非致命：工具箱缺失不应阻断引擎可用性
            let _ = std::io::Write::write_all(
                &mut std::io::stderr(),
                b"warning: failed to mount m-script toolbox directory\n",
            );
        }
    }

    /// 执行一段 m 源码（脚本或单行），返回完整运行报告。
    pub fn run(&mut self, source_name: &str, source: &str) -> RunReport {
        let started = Instant::now();
        let mut report = self.run_inner(source_name, source);
        if report.duration_ms == 0.0 {
            report.duration_ms = started.elapsed().as_secs_f64() * 1000.0;
        }
        report
    }

    /// 执行磁盘上的 m 文件（`SourceInput::Path` 请求）。
    ///
    /// 与 [`Engine::run`] 的区别：内核按文件路径解析源码，并自动加载**同目录**的
    /// `classdef` 类文件。RunMat 0.6.2 的 classdef 只在 Path 请求下生效
    /// （见 docs/kernel-notes.md 坑 31）。
    ///
    /// `source` 由调用方读入，仅用于诊断行号换算，避免同一文件读两遍。
    pub fn run_path(&mut self, path: &str, source: &str) -> RunReport {
        let started = Instant::now();
        // 规范化路径，确保内核能定位同目录的 class 文件；失败时退回原路径。
        let canonical = std::fs::canonicalize(path)
            .map(|p| p.to_string_lossy().into_owned())
            .unwrap_or_else(|_| path.to_string());
        let mut report = self.execute(SourceInput::Path(canonical), source);
        if report.duration_ms == 0.0 {
            report.duration_ms = started.elapsed().as_secs_f64() * 1000.0;
        }
        report
    }

    /// 执行一段 m 源码，并用 `path` 作为源身份以加载同目录的 `classdef`。
    ///
    /// 与 [`Engine::run_path`] 的区别：内核执行调用方传入的 `source`（通常是
    /// 编辑器缓冲区，可能尚未落盘），但用 `path` 做项目/companion 发现。
    /// RunMat 的 companion 发现要求该路径指向磁盘上**已存在**的文件，因此
    /// 未保存的缓冲区没有可用路径，只能回退到 [`Engine::run`]。
    ///
    /// [`Engine::run`]: Engine::run
    pub fn run_at(&mut self, path: &str, source: &str) -> RunReport {
        let started = Instant::now();
        let canonical = std::fs::canonicalize(path)
            .map(|p| p.to_string_lossy().into_owned())
            .unwrap_or_else(|_| path.to_string());
        let mut report = self.execute(
            SourceInput::Text {
                name: canonical,
                text: source.to_string(),
            },
            source,
        );
        if report.duration_ms == 0.0 {
            report.duration_ms = started.elapsed().as_secs_f64() * 1000.0;
        }
        report
    }

    fn run_inner(&mut self, name: &str, source: &str) -> RunReport {
        self.execute(
            SourceInput::Text {
                name: name.to_string(),
                text: source.to_string(),
            },
            source,
        )
    }

    /// 调试运行：源码先经语句级插桩（`__tl_debug__(N)` 钩子），命中断点或
    /// 单步模式时暂停并通知宿主（见 [`debug`] 模块）。结束后清理调试状态。
    pub fn run_debugged(&mut self, source_name: &str, source: &str) -> RunReport {
        let started = Instant::now();
        let instrumented = debug::instrument_source(source);
        debug::begin_run();
        let mut report = self.run_inner(source_name, &instrumented);
        debug::finish_run();
        if report.duration_ms == 0.0 {
            report.duration_ms = started.elapsed().as_secs_f64() * 1000.0;
        }
        report
    }

    /// 调试运行（带文件路径，保留 classdef/companion 发现，内核仍执行缓冲区文本）。
    pub fn run_debugged_at(&mut self, path: &str, source: &str) -> RunReport {
        let started = Instant::now();
        let canonical = std::fs::canonicalize(path)
            .map(|p| p.to_string_lossy().into_owned())
            .unwrap_or_else(|_| path.to_string());
        let instrumented = debug::instrument_source(source);
        debug::begin_run();
        let mut report = self.execute(
            SourceInput::Text {
                name: canonical,
                text: instrumented,
            },
            source,
        );
        debug::finish_run();
        if report.duration_ms == 0.0 {
            report.duration_ms = started.elapsed().as_secs_f64() * 1000.0;
        }
        report
    }

    fn execute(&mut self, input: SourceInput, source: &str) -> RunReport {
        let request = ExecutionRequest::for_source(
            input,
            self.compat_mode.to_runmat(),
            HostExecutionPolicy::default(),
            self.session.workspace_handle(),
        );

        let response = futures::executor::block_on(self.session.execute_request(request));
        match response.result {
            Ok(outcome) => self.outcome_to_report(&outcome, source),
            Err(err) => error_report(&err),
        }
    }

    /// 请求取消当前执行（协作式；由内核在语句边界响应）
    pub fn cancel(&self) {
        self.session.cancel_execution();
    }

    /// 协作式中断句柄：置 `true` 后内核在下一个指令/语句边界退出。
    /// 非强杀：不会立即终止正在执行的单条指令。
    ///
    /// 与 [`Engine::cancel`] 的唯一区别是**可跨线程持有**：`cancel` 需要 `&self`，
    /// 而 `Engine` 独占在执行线程上（长任务期间桌面/MCP 侧读不到它）；拿到本句柄
    /// 的任意线程不必借用 `Engine` 即可置位。句柄与内核内部是**同一个**
    /// `Arc<AtomicBool>`（`third_party/runmat/runmat-core/src/session/config.rs:106`），
    /// 每次 run 开始时内核会自动清零（`runmat-core/src/session/run.rs:477`）。
    pub fn interrupt_handle(&self) -> Arc<AtomicBool> {
        self.session.interrupt_handle()
    }

    /// 读取内核累计执行统计（用于 `tensorlab bench` / 性能诊断）。
    pub fn kernel_stats(&self) -> KernelStats {
        let s = self.session.stats();
        KernelStats {
            total_executions: s.total_executions,
            jit_compiled: s.jit_compiled,
            interpreter_fallback: s.interpreter_fallback,
            native_osr_transfers: s.native_osr_transfers,
            vectorized_native_regions: s.vectorized_native_regions,
        }
    }

    /// 编译磁盘上的固定函数，供后续重复调用。
    pub fn compile_function_path(
        &mut self,
        path: &str,
        function: &str,
    ) -> anyhow::Result<CompiledFunction> {
        let source = std::fs::read_to_string(path)?;
        self.compile_function_source(path, &source, function)
    }

    /// 编译一段源码中的固定函数，供后续重复调用。
    pub fn compile_function_source(
        &mut self,
        source_name: &str,
        source: &str,
        function: &str,
    ) -> anyhow::Result<CompiledFunction> {
        let unit = futures::executor::block_on(self.session.compile_executable_unit(
            runmat_core::ExecutableSource::new("tensorlab", source_name, source),
            None,
        ))?;
        Ok(CompiledFunction {
            unit,
            function: function.to_string(),
        })
    }

    /// 调用已编译函数（标量数值参数 → 标量数值结果）。
    pub fn invoke_compiled_function(
        &mut self,
        compiled: &CompiledFunction,
        args: &[f64],
    ) -> anyhow::Result<f64> {
        let invocation = runmat_core::ProcedureInvocation {
            target: runmat_core::ProcedureTarget::Function(compiled.function.clone()),
            arguments: args
                .iter()
                .map(|value| runmat_value::Value::Num(*value))
                .collect(),
            requested_outputs: 1,
        };
        let value = futures::executor::block_on(self.session.invoke_executable(
            &compiled.unit,
            invocation,
            &runmat_core::InvocationControl::default(),
        ))?;
        match value {
            runmat_value::Value::Num(value) => Ok(value),
            other => anyhow::bail!("compiled function returned non-scalar value: {other:?}"),
        }
    }

    /// 变量面板快照
    ///
    /// 内核 `workspace_snapshot()` 每个 entry 自带最多 16 个数值的预览
    /// （`WORKSPACE_PREVIEW_LIMIT`，见 runmat-core `workspace::emit`）。为了
    /// 让桌面端变量面板足够实用，这里对 **≤4096 元素**的 CPU 变量调用
    /// `materialize_variable`，把预览提升到最多 128 个数值；更大的矩阵或
    /// GPU 变量仍使用快照预览，避免每次 run 都复制大缓冲区。
    pub fn variables(&mut self) -> Vec<VariableInfo> {
        let snap = self.session.workspace_snapshot();
        snap.values
            .into_iter()
            .map(|e| {
                let total_elements = e.shape.iter().product::<usize>().max(1);
                let mut preview = e
                    .preview
                    .as_ref()
                    .map(|p| format_preview(&p.values, p.truncated, total_elements))
                    .unwrap_or_default();

                if !e.is_gpu && total_elements > 16 && total_elements <= WORKSPACE_MATERIALIZE_LIMIT
                {
                    let options = WorkspaceMaterializeOptions {
                        max_elements: WORKSPACE_PREVIEW_ELEMENTS.min(total_elements),
                        slice: None,
                    };
                    if let Ok(materialized) =
                        futures::executor::block_on(self.session.materialize_variable(
                            WorkspaceMaterializeTarget::Name(e.name.clone()),
                            options,
                        ))
                    {
                        if let Some(p) = materialized.preview {
                            preview = format_preview(&p.values, p.truncated, total_elements);
                        }
                    }
                }

                VariableInfo {
                    name: e.name,
                    class_name: e.class_name,
                    shape: e.shape,
                    bytes: e.size_bytes,
                    preview,
                    is_gpu: e.is_gpu,
                }
            })
            .collect()
    }

    /// 清空工作区（clear all 语义）
    pub fn clear(&mut self) {
        self.session.clear_variables();
    }

    /// 导出 workspace 字节级快照（plan.md 4.2：任务持久化 / 断点续算）。
    ///
    /// 走 RunMat 内核的 `export_workspace_state(Force)`——字节级 replay
    /// 载荷，包含变量全集；恢复用 [`Engine::restore_workspace`]。
    /// 与 sict.run 的 M 侧 JSON 检查点互补：本 API 面向宿主进程
    /// （CLI / 桌面 / MCP）的长会话持久化。
    pub fn snapshot_workspace(&mut self) -> anyhow::Result<Vec<u8>> {
        let bytes = futures::executor::block_on(
            self.session
                .export_workspace_state(runmat_core::WorkspaceExportMode::Force),
        )?;
        bytes.ok_or_else(|| anyhow::anyhow!("workspace export returned no state"))
    }

    /// 从 [`Engine::snapshot_workspace`] 的字节载荷恢复 workspace。
    pub fn restore_workspace(&mut self, bytes: &[u8]) -> anyhow::Result<()> {
        Ok(self.session.import_workspace_state(bytes)?)
    }

    /// 导出全部图窗（运行后调用；逐个 handle 走 FigureScene 序列化）
    pub fn export_figures(&mut self, handles: &[u32]) -> Vec<FigurePayload> {
        let mut out = Vec::new();
        for &h in handles {
            let handle = runmat_runtime::builtins::plotting::FigureHandle::from(h);
            let exported = futures::executor::block_on(
                runmat_runtime::builtins::plotting::export_figure_scene(handle),
            );
            if let Ok(Some(bytes)) = exported {
                if let Ok(mut scene) = serde_json::from_slice(&bytes) {
                    strip_redundant_scene_fields(&mut scene);
                    out.push(FigurePayload {
                        handle: h,
                        scene_json: scene,
                    });
                }
            }
        }
        out
    }

    // ---- 内部：Outcome → RunReport ----

    fn outcome_to_report(&mut self, outcome: &ExecutionOutcome, source: &str) -> RunReport {
        let mut events: Vec<StreamEntryPayload> = Vec::new();

        // 1. streams（stdout/stderr/clc），保持时间序
        for s in &outcome.streams {
            match s.stream {
                ExecutionStreamKind::Stdout => events.push(StreamEntryPayload::Output {
                    text: s.text.clone(),
                }),
                ExecutionStreamKind::Stderr => events.push(StreamEntryPayload::Error {
                    text: s.text.clone(),
                }),
                ExecutionStreamKind::ClearScreen => events.push(StreamEntryPayload::ClearConsole),
            }
        }

        // 2. 无分号回显
        //
        // 内核 `console::record_value_output` 已把按 `format short/long` 格式化好的
        // 回显写进 console 缓冲（→ 上面的 streams），那才是权威来源。
        // `display_events` 只携带匿名语句值（无 label）：若两者都渲染，就会出现
        // `x = 42` 后面多一行 `42`、`ans = 2` 后面多一行 `2`。
        // 故仅当本次执行**完全没有** console 输出时才用 display_events 兜底
        // （宿主将来关掉内核回显时，值仍能显示）。
        if events.is_empty() {
            for d in &outcome.display_events {
                let text = match &d.label {
                    // BindingName 是 String 新类型（BindingName(pub String)）
                    DisplayLabel::Binding(name) => echo_line(&name.0, &d.value),
                    DisplayLabel::Literal(name) => echo_line(name, &d.value),
                    DisplayLabel::Anonymous => body_text(&d.value),
                };
                events.push(StreamEntryPayload::Output { text });
            }
        }

        // 3. 诊断分级
        let mut error = None;
        let mut warnings = Vec::new();
        for d in &outcome.diagnostics {
            let payload = diagnostic_payload(d, source);
            match d.severity {
                DiagnosticSeverity::Error => {
                    if error.is_none() {
                        error = Some(payload);
                    }
                }
                DiagnosticSeverity::Warning => warnings.push(payload),
                _ => {}
            }
        }

        // 4. 变量 + 图窗
        let variables = self.variables();
        let figures = self.export_figures(&outcome.figures_touched);

        RunReport {
            events,
            result_text: None,
            error,
            warnings,
            variables,
            figures,
            duration_ms: outcome.execution_time_ms as f64,
            used_jit: outcome.used_jit,
        }
    }
}

/// 定位 `toolbox/`：优先环境变量，其次 exe 相邻/上溯目录（便携包与 MSI 资源），
/// 最后回退到编译期仓库根（开发期与 cargo test 使用）。
fn toolbox_dir() -> Option<String> {
    if let Ok(dir) = std::env::var("TL_TOOLBOX_DIR") {
        let path = PathBuf::from(&dir);
        if path.is_dir() {
            return Some(path.to_string_lossy().into_owned());
        }
    }

    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Ok(exe) = std::env::current_exe() {
        let mut dir = exe.parent().map(Path::to_path_buf);
        for _ in 0..6 {
            let Some(current) = dir else {
                break;
            };
            candidates.push(current.join("toolbox"));
            candidates.push(current.join("resources").join("toolbox"));
            dir = current.parent().map(Path::to_path_buf);
        }
    }
    // 开发期兜底：<repo>/crates/tl-kernel/../../toolbox。
    candidates.push(
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("..")
            .join("..")
            .join("toolbox"),
    );
    if let Ok(cwd) = std::env::current_dir() {
        candidates.push(cwd.join("toolbox"));
    }

    candidates
        .into_iter()
        .find(|path| path.is_dir())
        .map(|path| path.to_string_lossy().into_owned())
}

/// 递归枚举 toolbox 目录（根目录在前，子目录按名称排序）；跳过隐藏目录。
fn collect_toolbox_dirs(root: &Path) -> Vec<PathBuf> {
    fn walk(dir: &std::path::Path, out: &mut Vec<std::path::PathBuf>) {
        out.push(dir.to_path_buf());
        let Ok(entries) = std::fs::read_dir(dir) else {
            return;
        };
        let mut children: Vec<_> = entries
            .filter_map(|entry| entry.ok())
            .map(|entry| entry.path())
            .filter(|path| path.is_dir())
            .filter(|path| {
                path.file_name()
                    .and_then(|name| name.to_str())
                    .map(|name| !name.starts_with('.'))
                    .unwrap_or(false)
            })
            .collect();
        children.sort();
        for child in children {
            walk(&child, out);
        }
    }
    let mut dirs = Vec::new();
    walk(root, &mut dirs);
    dirs
}

fn diagnostic_payload(d: &RuntimeDiagnostic, source: &str) -> DiagnosticPayload {
    DiagnosticPayload {
        identifier: Some(d.code.clone()),
        message: d.message.clone(),
        // Span 是字节偏移（Span { start: usize, end: usize }），按换行计数换算 1-based 行号
        line: d.span.as_ref().map(|s| {
            let offset = s.start.min(source.len());
            source.as_bytes()[..offset]
                .iter()
                .filter(|&&b| b == b'\n')
                .count()
                + 1
        }),
        callstack: d.callstack.clone(),
        severity: match d.severity {
            DiagnosticSeverity::Error => "error".into(),
            DiagnosticSeverity::Warning => "warning".into(),
            DiagnosticSeverity::Info => "info".into(),
            DiagnosticSeverity::Hint => "hint".into(),
        },
    }
}

fn error_report(err: &RunError) -> RunReport {
    let mut report = RunReport::default();
    let payload = match err {
        RunError::Runtime(re) => DiagnosticPayload {
            identifier: re.identifier().map(str::to_string),
            message: re.message().to_string(),
            line: None,
            callstack: Vec::new(),
            severity: "error".into(),
        },
        other => DiagnosticPayload {
            identifier: None,
            message: format!("{other}"),
            line: None,
            callstack: Vec::new(),
            severity: "error".into(),
        },
    };
    report.error = Some(payload);
    report
}

/// 剥离 FigureScene 中的冗余字段。
///
/// 内核 `export_figure_scene` 为图窗 replay（可无损重建）而导出，每个 plot 同时携带
/// 物化后的 `x`/`y`/`z`… 数组与原始 `*_source`（SceneNumericData），二者内容完全重复：
///   `x = x_data.materialize_f64()` 且 `x_source = Some((&x_data).into())`（runmat-plot
///   `ScenePlot::from_plot_for_export`）。宿主只需渲染，`x`/`y` 已足够，保留 `*_source`
///   会让 IPC payload 体积与 JSON 解析耗时各翻一倍（大数组时是主要瓶颈）。
///
/// 注意：剥离后该 payload **不再可用于 `import_figure_scene` 无损回灌**——它是渲染载荷，
/// 不是 round-trip 载荷。
fn strip_redundant_scene_fields(scene: &mut serde_json::Value) {
    let figure = match scene.get_mut("figure") {
        Some(f) => f,
        None => scene,
    };
    let Some(plots) = figure.get_mut("plots").and_then(|p| p.as_array_mut()) else {
        return;
    };
    for plot in plots {
        if let Some(obj) = plot.as_object_mut() {
            obj.retain(|k, _| !k.ends_with("_source"));
        }
    }
}

/// whos 风格表格（CLI / 面板输出）
pub fn variable_table(vars: &[VariableInfo]) -> String {
    let mut out = String::from("  NAME           SIZE            BYTES  CLASS\n");
    out.push_str(&format!(
        "  {}  {}  {}\n",
        "-".repeat(12),
        "-".repeat(15),
        "-".repeat(15)
    ));
    for v in vars {
        let shape = if v.shape.len() >= 2 {
            format!("{}x{}", v.shape[0], v.shape[1])
        } else if v.shape.len() == 1 {
            format!("{}x1", v.shape[0])
        } else {
            "0x0".into()
        };
        out.push_str(&format!(
            "  {:<14} {:<10} {:>10}  {}\n",
            v.name,
            shape,
            v.bytes.unwrap_or(0),
            v.class_name
        ));
    }
    out
}

/// 把内核数值预览格式化为 MATLAB 风格单行文本。
///
/// 标量（总元素数 1）→ `3.1416`；向量/矩阵 → `[1 2 3 …]`（被截断时加省略号）。
fn format_preview(
    values: &[NumericPreviewValue],
    truncated: bool,
    total_elements: usize,
) -> String {
    if values.is_empty() {
        return String::new();
    }
    let bracketed = total_elements > 1;
    let mut out = String::new();
    if bracketed {
        out.push('[');
    }
    for (i, v) in values.iter().enumerate() {
        if i > 0 {
            out.push(' ');
        }
        match v {
            NumericPreviewValue::Float(f) => out.push_str(&runmat_value::format_number(*f)),
            NumericPreviewValue::Integer(iv) => out.push_str(&iv.decimal_string()),
        }
    }
    if truncated {
        out.push_str(" …");
    }
    if bracketed {
        out.push(']');
    }
    out
}

#[cfg(test)]
mod tests {
    use super::strip_redundant_scene_fields;
    use serde_json::json;

    #[test]
    fn strips_source_duplicates_but_keeps_render_data() {
        let mut scene = json!({
            "createdAt": "t",
            "figure": {
                "layout": { "axesRows": 1, "axesCols": 1 },
                "metadata": { "axesMetadata": [] },
                "plots": [
                    {
                        "kind": "line",
                        "x": [0.0, 1.0, 2.0],
                        "y": [0.0, 1.0, 0.0],
                        "x_source": { "shape": [1, 3], "storage": { "dtype": "f64", "values": [0.0, 1.0, 2.0] } },
                        "y_source": { "shape": [1, 3], "storage": { "dtype": "f64", "values": [0.0, 1.0, 0.0] } },
                        "color_rgba": [0.0, 0.0, 1.0, 1.0],
                        "line_width": 2.0,
                        "line_style": "Solid",
                        "axes_index": 0,
                        "label": "sin(x)",
                        "visible": true
                    }
                ]
            }
        });
        strip_redundant_scene_fields(&mut scene);

        let plot = &scene["figure"]["plots"][0];
        // 渲染所需字段保留
        assert_eq!(plot["x"], json!([0.0, 1.0, 2.0]));
        assert_eq!(plot["y"], json!([0.0, 1.0, 0.0]));
        assert_eq!(plot["kind"], "line");
        assert_eq!(plot["label"], "sin(x)");
        // 冗余字段已剥离
        assert!(plot.get("x_source").is_none());
        assert!(plot.get("y_source").is_none());
        assert!(!plot.to_string().contains("_source"));
    }

    #[test]
    fn strip_is_defensive_on_unexpected_shapes() {
        // 无 envelope / 无 plots / plots 非数组：不得 panic
        let mut bare = json!({ "plots": [] });
        strip_redundant_scene_fields(&mut bare);
        let mut odd = json!({ "figure": { "plots": "not-an-array" } });
        strip_redundant_scene_fields(&mut odd);
        assert!(odd["figure"]["plots"].is_string());
    }

    #[test]
    fn formats_scalar_and_vector_previews() {
        use super::format_preview;
        use runmat_core::NumericPreviewValue;

        // 标量：不加方括号
        let scalar = [NumericPreviewValue::Float(3.14159)];
        let s = format_preview(&scalar, false, 1);
        assert!(!s.starts_with('['), "scalar must not be bracketed: {s}");

        // 向量：方括号 + 空格分隔
        let vec_vals = [
            NumericPreviewValue::Float(1.0),
            NumericPreviewValue::Float(2.0),
            NumericPreviewValue::Float(3.0),
        ];
        assert_eq!(format_preview(&vec_vals, false, 3), "[1 2 3]");

        // 截断：省略号在方括号内
        let truncated = format_preview(&vec_vals, true, 1000);
        assert_eq!(truncated, "[1 2 3 …]");

        // 空预览：空串（非数值类型内核不产出预览）
        assert_eq!(format_preview(&[], false, 1), "");
    }

    #[test]
    fn fresh_engine_has_empty_workspace() {
        let mut engine = super::Engine::new().expect("engine");
        assert!(engine.variables().is_empty());
    }

    #[test]
    fn kernel_stats_report_vm_fallback_when_jit_is_disabled() {
        let mut engine = super::Engine::with_jit(false).expect("engine");
        for _ in 0..3 {
            let report = engine.run("<stats-test>", "x = 1 + 1;");
            assert!(report.error.is_none(), "{:?}", report.error);
        }
        let stats = engine.kernel_stats();
        assert!(stats.total_executions >= 3);
        assert_eq!(stats.jit_compiled, 0);
        assert!(stats.interpreter_fallback >= 3);
    }

    #[test]
    fn variable_preview_expands_small_vectors_beyond_snapshot_limit() {
        let mut engine = super::Engine::new().expect("engine");
        let report = engine.run("<preview-test>", "v = 1:100;");
        assert!(report.error.is_none(), "{:?}", report.error);
        let vars = engine.variables();
        let v = vars.iter().find(|x| x.name == "v").expect("v");
        // 快照默认只给 16 个值；物化后应覆盖完整 1x100。
        assert!(v.preview.contains("100"), "preview: {}", v.preview);
        assert!(v.preview.len() > 200, "preview too short: {}", v.preview);
    }

    #[test]
    fn compiled_function_can_be_invoked_repeatedly() {
        let mut engine = super::Engine::new().expect("engine");
        let source = "function s = tl_compiled_sum(n)\n\
                      s = 0;\n\
                      for i = 1:n\n\
                      s = s + i;\n\
                      end\n\
                      end\n";
        let compiled = engine
            .compile_function_source("tl_compiled_sum.m", source, "tl_compiled_sum")
            .expect("compile");
        assert_eq!(
            engine
                .invoke_compiled_function(&compiled, &[10.0])
                .expect("10"),
            55.0
        );
        assert_eq!(
            engine
                .invoke_compiled_function(&compiled, &[100.0])
                .expect("100"),
            5050.0
        );
    }

    #[test]
    fn toolbox_directories_are_enumerated_without_hidden_dirs() {
        let root = std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("..")
            .join("..")
            .join("toolbox");
        let dirs = super::collect_toolbox_dirs(&root);
        assert_eq!(dirs.first(), Some(&root), "toolbox root must come first");
        assert!(dirs.iter().any(|p| p.ends_with("stats_pdf")));
        assert!(
            dirs.iter().all(|p| !p
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or("")
                .starts_with('.')),
            "hidden directories must be skipped"
        );
    }

    #[test]
    fn variable_table_formats_header_shape_and_class() {
        use tl_types::VariableInfo;
        let vars = vec![
            VariableInfo {
                name: "a".into(),
                class_name: "double".into(),
                shape: vec![1, 5],
                bytes: Some(40),
                preview: "[1 2 3 4 5]".into(),
                is_gpu: false,
            },
            VariableInfo {
                name: "b".into(),
                class_name: "char".into(),
                shape: vec![2, 2],
                bytes: Some(4),
                preview: String::new(),
                is_gpu: false,
            },
        ];
        let table = super::variable_table(&vars);
        assert!(table.starts_with("  NAME"), "{table}");
        assert!(table.contains("1x5"), "{table}");
        assert!(table.contains("2x2"), "{table}");
        assert!(table.contains("double"), "{table}");
        assert!(table.contains("char"), "{table}");
        assert!(table.contains('a') && table.contains('b'), "{table}");
    }

    #[test]
    fn variable_table_handles_empty_and_unknown_shapes() {
        assert!(super::variable_table(&[]).contains("NAME"));
        // shape 为空的变量不应 panic
        let vars = vec![tl_types::VariableInfo {
            name: "z".into(),
            class_name: "double".into(),
            shape: vec![],
            bytes: None,
            preview: String::new(),
            is_gpu: false,
        }];
        let table = super::variable_table(&vars);
        assert!(table.contains("0x0"), "{table}");
    }
}
