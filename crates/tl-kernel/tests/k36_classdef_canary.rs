//! K36 看门狗：classdef 最小对象能力（路线 C · Phase 3 的启用前提）。
//!
//! Phase 3 需要「最小 classdef/对象」可用，才能承载 table/datetime/dictionary 等
//! C 桶函数。RunMat 0.6.2 内核已原生支持 classdef（见 runmat-core 的
//! `execute_path_request_loads_sibling_classdef_sources_without_manifest` 等），
//! 本文件把 TensorLab 侧真实交付路径（addpath + 兄弟 classdef 文件）固化为断言：
//!
//! 1. 值类：构造器 + 属性默认值 + 实例方法；
//! 2. 继承：`obj@Super(args)` 超类构造 + 方法覆盖；
//! 3. 句柄类（`< handle`）：方法内修改属性对调用方可见。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k36_classdef_canary -- --nocapture`

use runmat_core::abi::{DiagnosticSeverity, ExecutionRequest, HostExecutionPolicy, SourceInput};
use runmat_core::{CompatMode, RunMatSession};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

struct Probe {
    output: String,
    errors: Vec<String>,
}

impl Probe {
    fn assert_ok(&self, case: &str) {
        assert!(
            self.errors.is_empty(),
            "K36 case '{case}' must succeed but failed:\n{}\noutput:\n{}",
            self.errors.join("\n"),
            self.output
        );
    }

    fn assert_close(&self, case: &str, expected: f64) {
        let found = self
            .numbers()
            .into_iter()
            .any(|v| (v - expected).abs() < 1e-9);
        assert!(
            found,
            "K36 case '{case}' must print {expected}, got output {:?}",
            self.output
        );
    }

    fn numbers(&self) -> Vec<f64> {
        self.output
            .split_whitespace()
            .filter_map(|token| token.parse::<f64>().ok())
            .collect()
    }
}

fn run(source: SourceInput) -> Probe {
    let mut session = RunMatSession::with_options(false, false).expect("RunMat session");
    let request = ExecutionRequest::for_source(
        source,
        CompatMode::Matlab,
        HostExecutionPolicy::default(),
        session.workspace_handle(),
    );
    let response = futures::executor::block_on(session.execute_request(request));
    let outcome = match response.result {
        Ok(outcome) => outcome,
        Err(err) => {
            return Probe {
                output: String::new(),
                errors: vec![format!("{err:?}")],
            }
        }
    };
    let mut output = String::new();
    for stream in &outcome.streams {
        output.push_str(&stream.text);
    }
    let errors: Vec<String> = outcome
        .diagnostics
        .iter()
        .filter(|d| matches!(d.severity, DiagnosticSeverity::Error))
        .map(|d| d.message.clone())
        .collect();
    Probe { output, errors }
}

fn scratch(tag: &str) -> PathBuf {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../target/canary-k36-auezm");
    let dir = root.join(format!("{tag}-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("create canary scratch dir");
    dir
}

fn script_path(path: &Path) -> String {
    // 不要 canonicalize：Windows 会给出 `\\?\F:\...` 前缀，RunMat 的 classdef
    // 源加载按文件名映射类名时会解析失败（报 "does not define 'Circle'"）。
    path.to_string_lossy().replace('\\', "/")
}

fn run_with_files(files: &[(&str, &str)], body: &str) -> Probe {
    let dir = scratch("oop");
    for (name, text) in files {
        std::fs::write(dir.join(name), text).expect("write classdef fixture");
    }
    // 走真实的文件执行路径（SourceInput::Path）：classdef 由入口脚本的**兄弟文件**
    // 加载（runmat-core 的 sibling classdef source 机制），addpath 文本源不会触发。
    let main = dir.join("main.m");
    std::fs::write(&main, body).expect("write main script");
    run(SourceInput::Path(script_path(&main)))
}

const POINT: &str = "classdef Point\n    properties\n        x = 0\n        y = 0\n    end\n    methods\n        function obj = Point(x, y)\n            if nargin > 0\n                obj.x = x;\n            end\n            if nargin > 1\n                obj.y = y;\n            end\n        end\n        function d = norm2(obj)\n            d = sqrt(obj.x^2 + obj.y^2);\n        end\n    end\nend\n";

const SHAPE: &str = "classdef Shape\n    properties\n        name = ''\n    end\n    methods\n        function obj = Shape(nm)\n            obj.name = nm;\n        end\n        function a = area(obj)\n            a = 0;\n        end\n    end\nend\n";

const CIRCLE: &str = "classdef Circle < Shape\n    properties\n        r = 1\n    end\n    methods\n        function obj = Circle(r)\n            obj@Shape('circle');\n            obj.r = r;\n        end\n        function a = area(obj)\n            a = pi * obj.r^2;\n        end\n    end\nend\n";

const COUNTER: &str = "classdef Counter < handle\n    properties\n        n = 0\n    end\n    methods\n        function inc(obj)\n            obj.n = obj.n + 1;\n        end\n    end\nend\n";

#[test]
fn k36_value_class_constructor_defaults_and_method() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run_with_files(
        &[("Point.m", POINT)],
        "p = Point(3, 4);\nfprintf('%.10g\\n', p.x);\nfprintf('%.10g\\n', p.norm2());\nq = Point();\nfprintf('%.10g\\n', q.x);\n",
    );
    probe.assert_ok("value class");
    probe.assert_close("field x", 3.0);
    probe.assert_close("method norm2", 5.0);
    probe.assert_close("default x", 0.0);
}

#[test]
fn k36_inheritance_super_constructor_and_override() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run_with_files(
        &[("Shape.m", SHAPE), ("Circle.m", CIRCLE)],
        "c = Circle(2);\nfprintf('%.10g\\n', c.area());\n",
    );
    probe.assert_ok("inheritance");
    // pi * 2^2
    probe.assert_close("circle area", std::f64::consts::PI * 4.0);
}

#[test]
fn k36_handle_class_mutates_shared_object() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run_with_files(
        &[("Counter.m", COUNTER)],
        "h = Counter();\nh.inc();\nh.inc();\nfprintf('%.10g\\n', h.n);\n",
    );
    probe.assert_ok("handle class");
    probe.assert_close("counter", 2.0);
}
