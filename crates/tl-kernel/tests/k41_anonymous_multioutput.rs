//! K41 看门狗：匿名函数的多输出转发。
//!
//! MATLAB 的匿名函数把调用方请求的输出个数转发给函数体中的直接调用，
//! 因此 `f = @(x) deal(x, 2); [p, q] = f(7)` 合法。修复前内核把匿名函数
//! 体固定按 1 个输出lowering，`deal` 收到 1 个输出请求即报
//! `deal: the number of outputs must match the number of inputs`。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k41_anonymous_multioutput -- --nocapture`

use runmat_core::abi::{DiagnosticSeverity, ExecutionRequest, HostExecutionPolicy, SourceInput};
use runmat_core::{CompatMode, RunMatSession};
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
            "K41 case '{case}' must succeed but failed:\n{}\noutput:\n{}",
            self.errors.join("\n"),
            self.output
        );
    }

    fn numbers(&self) -> Vec<f64> {
        self.output
            .split_whitespace()
            .filter_map(|token| token.parse::<f64>().ok())
            .collect()
    }

    fn assert_values(&self, case: &str, expected: &[f64]) {
        let found = self.numbers();
        for value in expected {
            assert!(
                found
                    .iter()
                    .any(|candidate| (candidate - value).abs() < 1e-9),
                "K41 case '{case}' must print {value}, got {found:?} (output: {:?})",
                self.output
            );
        }
    }
}

fn run(body: &str) -> Probe {
    let mut session = RunMatSession::with_options(false, false).expect("RunMat session");
    let request = ExecutionRequest::for_source(
        SourceInput::Text {
            name: "k41".into(),
            text: body.to_string(),
        },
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

#[test]
fn k41_anonymous_body_forwards_requested_outputs() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("f = @(x) deal(x, 2);\n\
         [p, q] = f(7);\n\
         fprintf('%.10g\\n', p);\n\
         fprintf('%.10g\\n', q);\n\
         g = @(x) size(x);\n\
         [a, b] = g(ones(2, 3));\n\
         fprintf('%.10g\\n', a);\n\
         fprintf('%.10g\\n', b);\n");
    probe.assert_ok("anonymous multi-output");
    probe.assert_values("anonymous multi-output", &[7.0, 2.0, 2.0, 3.0]);
}

#[test]
fn k41_anonymous_single_output_still_works() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("h = @(x) sin(x);\n\
         fprintf('%.10g\\n', h(0));\n\
         k = @(x) x * 2 + 1;\n\
         fprintf('%.10g\\n', k(3));\n\
         m = @(x) size(x);\n\
         s = m(ones(4, 5));\n\
         fprintf('%.10g\\n', s(1));\n\
         fprintf('%.10g\\n', s(2));\n");
    probe.assert_ok("anonymous single output");
    probe.assert_values("anonymous single output", &[0.0, 7.0, 4.0, 5.0]);
}

#[test]
fn k41_anonymous_too_many_outputs_reports_error() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("h = @(x) sin(x);\n\
         [a, b] = h(1);\n\
         fprintf('%.10g\\n', a);\n");
    assert!(
        !probe.errors.is_empty(),
        "K41: requesting two outputs from a one-output anonymous body must fail, output: {:?}",
        probe.output
    );
}
