#!/usr/bin/env python3
"""门面绕行守卫（P1-5b）：apps 必须经 `tl_commands` 门面执行，不得直接摸内核。

背景：p1-5 把 MCP 的 `eval`/`plot`/`reset` 改成走 `tl_commands::dispatch`，但"以后别绕过"
此前只写在 ADR 里。文字不是判据 —— 本脚本把它变成可失败的门禁（照 P2-7 的
`tools/docs/check_retrieval_boundary.py` 模式：静态扫描 + 可失败自测 + CI job）。

违规模式（apps/**/src/**/*.rs，V1–V5 → 直接 RED）：
  V1 `RunMatSession::`        直接构造/调用内核会话，绕过 L2 门面与 tl_commands
  V2 `runmat_core`            直接依赖内核 crate（分层红线：只有 tl-kernel 可接触）
  V3 `tl_kernel::`            直接引用内核 crate 内部项
  V4 `run_source*(`           直接调底层跑源函数，绕过 dispatch/repl_line 的宿主命令路由
  V5 `engine.run(`            在非门面上下文里裸跑（默认允许：同行/邻近行出现 dispatch()/repl_line*）

依赖声明规则（apps/**/Cargo.toml，V6 → 默认 WARN，`--strict` 转 RED）：
  V6 `tl-kernel = ...` / `runmat-* = ...` 依赖声明 —— 源码零引用但依赖已就位，
     等于"绕过门面的入口已经装好只是还没用"。默认只报警告（待清理的死依赖），
     `--strict`（CI 阻塞阶段）才失败。理由见 --strict 说明。

允许机制：
  - 同行/邻近行出现 `dispatch(` 或 `repl_line` → 视为在门面回调里执行引擎，放行（V5 专用）。
  - 行尾 `// facade-guard: allow - <理由>`（.rs）或 `# facade-guard: allow - <理由>`（Cargo.toml）
    → 人工放行，理由必填并在 CI 输出里可见。
  - 白名单集中登记在 `ALLOWLIST` 表（文件 + 行内容子串 + why/since/watch 自证），
    条目目标在文件里找不到 → 报 `stale whitelist entry` 并 RED（白名单自身也可失败）。

用法：
  python3 tools/check_facade_bypass.py                    # 扫 apps/，0=绿 1=红
  python3 tools/check_facade_bypass.py --strict           # 依赖告警也算失败（CI 阻塞阶段）
  python3 tools/check_facade_bypass.py --apps-root DIR    # 扫指定根（自测用）
  python3 tools/check_facade_bypass.py --verbose
  python3 tools/check_facade_bypass.py --self-test        # 端到端自测 A–E
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {".git", "target", "node_modules", "gen", "icons"}

# (编号, 正则, 建议改法) —— 只作用于 .rs
PATTERNS = [
    ("V1", re.compile(r"RunMatSession\s*::"), "改用 tl_commands::{dispatch, repl_line_at_with_timeout, run_file_with_timeout}"),
    ("V2", re.compile(r"\brunmat_core\b"), "只有 tl-kernel 可依赖内核 crate；app 走 tl_commands 门面"),
    ("V3", re.compile(r"\btl_kernel\s*::"), "通过 tl_commands 重导出（Engine/CommandResult）访问，不要直接引用 tl_kernel"),
    ("V4", re.compile(r"\brun_source(?:_at)?(?:_with_timeout)?\s*\("), "改用 tl_commands::dispatch（保留宿主命令路由）或 run_file_with_timeout"),
    ("V5", re.compile(r"\bengine\s*\.\s*run\s*\("), "在 dispatch/repl_line 回调里执行，或改走 run_file_with_timeout"),
]

# V6：Cargo.toml 里的内核依赖声明（键在行首，如 `tl-kernel = { workspace = true }`）
DEP_DECL = re.compile(r"^\s*(?P<dep>tl[-_]kernel|runmat[-_][\w-]*)\s*=")

# 门面上下文：同行出现即认为在门面回调内跑引擎（仅对 V5 放宽，V1-V4 不放宽）
FACADE_CONTEXT = re.compile(r"\bdispatch\s*\(|\brepl_line\w*\s*\(")

ALLOW_MARK = re.compile(r"facade-guard:\s*allow\b\s*-?\s*(?P<reason>.*)$")

# 集中白名单：path → [条目 dict]。
# 每条**必须自证**三件事：why（为什么合法）、since（批准日期）、watch（若哪天不再成立，怎么发现）。
# **按内容子串匹配而不是按行号**：行号会随无关改动漂移，内容子串不会。
# 另：条目目标若在文件里找不到 → 判 `stale whitelist entry`（白名单腐坏会让规则永久失效）。
ALLOWLIST: dict[str, list[dict[str, str]]] = {
    "apps/tl-cli/src/main.rs": [
        {
            "sub": 'let setup = engine.run("<bench-setup>"',
            "why": "JIT bench 的 addpath 脚手架注入：不接收用户输入，无需宿主命令路由",
            "since": "2026-12-03（leader 追认；app-ide-lead 盘点确认为合法直接调用点）",
            "watch": "若 bench 改为接收用户脚本或 addpath 注入被删，本条应删除；"
                     "届时子串消失 → 本脚本报 stale whitelist entry",
        },
        {
            "sub": "let report = engine.run(name, src);",
            "why": "JIT bench 工作负载循环：测量意图就是内核吞吐，走 dispatch 会引入路由开销、测的不是内核",
            "since": "2026-12-03（leader 追认；app-ide-lead 盘点确认为合法直接调用点）",
            "watch": "若 workload 表迁移到 m 文件或改走 dispatch，本条应删除；届时子串消失 → 报 stale",
        },
    ],
    # 说明：V6（Cargo.toml 依赖声明）**刻意不设白名单**。
    # apps/tl-cli 与 apps/tl-mcp-server 的两条 tl-kernel 声明是待删除的死依赖，不是合法例外；
    # 给它们写白名单等于把"绕门面的入口"永久合法化。等 gates raw 回传、能在编译环境验证后再删。
}

# 自测专用：设置该环境变量会给白名单注入一条"目标不存在"的条目，用于验证 stale 检测会失败
FAKE_STALE_ENV = "FACADE_GUARD_FAKE_STALE"
if os.environ.get(FAKE_STALE_ENV) == "1":
    ALLOWLIST.setdefault("apps/tl-cli/src/main.rs", []).append(
        {
            "sub": "__definitely_not_in_file__",
            "why": "自测注入的假条目（不应存在于正常白名单）",
            "since": "n/a",
            "watch": "n/a",
        }
    )

# 任务书点名的合法"文件语义"入口：run_file_with_timeout 不属于绕行（V4 只收 run_source*）。
# 记录在此以便审阅者一眼看到"为什么这些没被报"：
DOCUMENTED_OK = (
    ("apps/tl-cli/src/main.rs:112,127,156", "run/snapshot/resume 子命令的文件语义（无单行输入，help 拦截无意义）"),
    ("apps/tl-mcp-server/src/main.rs:165", "MCP run 工具的文件语义（任务书点名白名单）"),
    ("apps/tl-mcp-server/src/main.rs:147", "eng.run 位于 dispatch 闭包内（run_code 回调），由 FACADE_CONTEXT 放行"),
)


def iter_files(apps_root: Path, suffix: str) -> list[Path]:
    out: list[Path] = []
    for dirpath, dirnames, filenames in os.walk(apps_root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fn in filenames:
            if fn.endswith(suffix):
                out.append(Path(dirpath) / fn)
    return sorted(out)


def rel_to_root(p: Path) -> str:
    try:
        return p.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return p.as_posix()


def scan(apps_root: Path) -> tuple[list[tuple[str, int, str, str]], list[tuple[str, int, str]], int]:
    """返回 (违规列表, 依赖告警列表, 扫描文件数)。

    违规元素 = (文件, 行号, 模式, 建议)；告警元素 = (文件, 行号, 依赖名)。
    """
    violations: list[tuple[str, int, str, str]] = []
    warnings: list[tuple[str, int, str]] = []

    rs_files = iter_files(apps_root, ".rs")
    for f in rs_files:
        rel = rel_to_root(f)
        allowed = ALLOWLIST.get(rel, [])
        try:
            lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError as e:
            print(f"[WARN] 读取失败 {rel}: {e}")
            continue
        for i, line in enumerate(lines, 1):
            if ALLOW_MARK.search(line):
                continue
            if any(entry["sub"] in line for entry in allowed):
                continue
            for code, rx, fix in PATTERNS:
                if not rx.search(line):
                    continue
                if code == "V5" and (FACADE_CONTEXT.search(line) or has_facade_context_above(lines, i)):
                    continue
                violations.append((rel, i, code, fix))

    toml_files = iter_files(apps_root, "Cargo.toml")
    for f in toml_files:
        rel = rel_to_root(f)
        try:
            lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError as e:
            print(f"[WARN] 读取失败 {rel}: {e}")
            continue
        for i, line in enumerate(lines, 1):
            m = DEP_DECL.match(line)
            if not m or ALLOW_MARK.search(line):
                continue
            warnings.append((rel, i, m.group("dep").strip()))

    return violations, warnings, len(rs_files) + len(toml_files)


def verify_allowlist() -> list[tuple[str, str]]:
    """检查白名单条目是否仍然"打得到目标"：返回 [(path, sub)] 表示陈旧条目。

    只在扫描真实仓库（apps_root == ROOT/apps）时执行——
    用 --apps-root 扫临时目录时，白名单里的真实路径当然找不到目标，那不是腐坏。
    """
    stale: list[tuple[str, str]] = []
    for rel, entries in ALLOWLIST.items():
        f = ROOT / rel
        if not f.is_file():
            stale.extend((rel, e["sub"]) for e in entries)
            continue
        text = f.read_text(encoding="utf-8", errors="replace")
        for e in entries:
            if e["sub"] not in text:
                stale.append((rel, e["sub"]))
    return stale


def has_facade_context_above(lines: list[str], lineno: int, window: int = 6) -> bool:
    """closure 常在上一行开始写（`|e| {` 另起一行），故向上看少量行。"""
    start = max(0, lineno - 1 - window)
    return any(FACADE_CONTEXT.search(l) for l in lines[start:lineno - 1])


def keep_unused_import_quiet() -> None:
    """保留 shutil/subprocess 供 --self-test 使用（避免 lint 误报）。"""
    _ = (shutil, subprocess)


def run_scan(apps_root: Path, verbose: bool, strict: bool) -> int:
    violations, warnings, scanned = scan(apps_root)
    for rel, line, code, fix in violations:
        print(f"{rel}:{line}  {code}  建议：{fix}")
    for rel, line, dep in warnings:
        print(
            f"{rel}:{line}  V6(WARN)  声明了内核依赖 `{dep}`，但 apps/*/src 里零引用 —— "
            f"这是绕过门面的现成入口，属待清理死依赖"
            + ("；--strict 下视为失败" if strict else "；默认仅告警")
        )

    stale: list[tuple[str, str]] = []
    if apps_root.resolve() == (ROOT / "apps").resolve():
        stale = verify_allowlist()
        for rel, sub in stale:
            print(f"stale whitelist entry: {rel}  子串={sub!r} 找不到目标 —— 白名单已失效，请删除或更新该条")

    if verbose:
        for rel, entries in ALLOWLIST.items():
            for e in entries:
                print(f"[ALLOW] {rel}  子串={e['sub']!r}")
                print(f"        why={e['why']}")
                print(f"        since={e['since']}")
                print(f"        watch={e['watch']}")
        print("[OK] 任务书点名的文件语义入口（不属绕行，无需放行）：")
        for where, reason in DOCUMENTED_OK:
            print(f"      {where}  {reason}")

    blocking = len(violations) + len(stale) + (len(warnings) if strict else 0)
    verdict = "RED" if blocking else "GREEN"
    tail = f" (+ {len(warnings)} dependency warning(s), strict={'on' if strict else 'off'})" if warnings else ""
    print(
        f"\nscanned {scanned} files; {len(violations)} violations, "
        f"{len(stale)} stale whitelist entries, {len(warnings)} dependency warnings -> {verdict}{tail}"
    )
    return 1 if blocking else 0


PROBE = """// 临时探针文件（自测用，运行完即删）
fn probe(engine: &mut Engine, path: &str) {
    let _ = engine.run("x", "y = 1;");
    let _ = runmat_core::Session::new();
}
"""

PROBE_TOML = """[package]
name = "probe-app"
version = "0.0.0"

[dependencies]
tl-kernel = { workspace = true }
"""


def _run(args: list[str], env: dict[str, str] | None = None) -> subprocess.CompletedProcess:
    return subprocess.run(
        [sys.executable, str(Path(__file__)), *args],
        capture_output=True, text=True, check=False, env=env,
    )


def self_test() -> int:
    """端到端自测：造违规→必须 RED；清理→GREEN；白名单腐坏→RED；正常白名单→GREEN；依赖声明→告警/严格红。"""
    keep_unused_import_quiet()
    tmp = Path(tempfile.mkdtemp(prefix="facade-guard-"))
    try:
        app_src = tmp / "apps" / "probe-app" / "src"
        app_src.mkdir(parents=True)
        probe = app_src / "main.rs"
        probe.write_text(PROBE, encoding="utf-8")
        probe_toml = tmp / "apps" / "probe-app" / "Cargo.toml"
        probe_toml.write_text(PROBE_TOML, encoding="utf-8")
        tmp_apps = str(tmp / "apps")

        # 情形 A 只验 .rs 规则，故先搬走 Cargo.toml（否则 V6 告警会污染 A/B 的判定）
        parked_toml = tmp / "probe.Cargo.toml"
        probe_toml.rename(parked_toml)

        print("== 情形 A：注入违规 .rs（期望 RED，命中 V5:3 与 V2:4）==")
        p1 = _run(["--apps-root", tmp_apps])
        print(p1.stdout.rstrip())
        print(f"rc={p1.returncode}")
        ok_red = p1.returncode == 1 and "main.rs:3" in p1.stdout and "V2" in p1.stdout and "main.rs:4" in p1.stdout

        print("\n== 情形 B：删除违规 .rs（期望 GREEN）==")
        probe.unlink()
        p2 = _run(["--apps-root", tmp_apps])
        print(p2.stdout.rstrip())
        print(f"rc={p2.returncode}")
        ok_green = p2.returncode == 0 and "GREEN" in p2.stdout

        print("\n== 情形 C：注入「目标不存在」的白名单条目（期望 RED / stale whitelist entry）==")
        env = dict(os.environ, **{FAKE_STALE_ENV: "1"})
        p3 = _run([], env=env)
        print(p3.stdout.rstrip())
        print(f"rc={p3.returncode}")
        ok_stale = p3.returncode == 1 and "stale whitelist entry" in p3.stdout \
            and "__definitely_not_in_file__" in p3.stdout

        print("\n== 情形 D：正常白名单不注入（期望 GREEN，证明只检「目标不存在」、不误伤）==")
        p4 = _run([])
        print(p4.stdout.rstrip())
        print(f"rc={p4.returncode}")
        ok_normal = p4.returncode == 0 and "GREEN" in p4.stdout

        print("\n== 情形 E1：临时 Cargo.toml 声明 tl-kernel（期望默认仍 GREEN，但报 V6 告警）==")
        parked_toml.rename(probe_toml)
        p5 = _run(["--apps-root", tmp_apps])
        print(p5.stdout.rstrip())
        print(f"rc={p5.returncode}")
        ok_warn = p5.returncode == 0 and "V6" in p5.stdout and "tl-kernel" in p5.stdout \
            and "GREEN" in p5.stdout and "1 dependency warnings" in p5.stdout

        print("\n== 情形 E2：同一临时 Cargo.toml + --strict（期望 RED）==")
        p6 = _run(["--apps-root", tmp_apps, "--strict"])
        print(p6.stdout.rstrip())
        print(f"rc={p6.returncode}")
        ok_strict = p6.returncode == 1 and "RED" in p6.stdout

        print("\n== 情形 E3：Cargo.toml 行尾放行注释（期望 GREEN、0 告警）==")
        probe_toml.write_text(
            PROBE_TOML.replace(
                "tl-kernel = { workspace = true }",
                "tl-kernel = { workspace = true }  # facade-guard: allow - 自测样本",
            ),
            encoding="utf-8",
        )
        p7 = _run(["--apps-root", tmp_apps, "--strict"])
        print(p7.stdout.rstrip())
        print(f"rc={p7.returncode}")
        ok_allow = p7.returncode == 0 and "0 dependency warnings" in p7.stdout

        print()
        print(f"情形 A 违规 .rs 期望红：{'PASS' if ok_red else 'FAIL'}")
        print(f"情形 B 清理后期望绿：{'PASS' if ok_green else 'FAIL'}")
        print(f"情形 C 陈旧白名单期望红：{'PASS' if ok_stale else 'FAIL'}")
        print(f"情形 D 正常白名单期望绿：{'PASS' if ok_normal else 'FAIL'}")
        print(f"情形 E1 依赖声明默认告警绿：{'PASS' if ok_warn else 'FAIL'}")
        print(f"情形 E2 --strict 依赖声明期望红：{'PASS' if ok_strict else 'FAIL'}")
        print(f"情形 E3 依赖行放行注释期望绿：{'PASS' if ok_allow else 'FAIL'}")
        ok = ok_red and ok_green and ok_stale and ok_normal and ok_warn and ok_strict and ok_allow
        print("自测结论：" + ("GREEN（A/B/C/D/E 全部情形符合预期）" if ok else "RED（检查器自身行为不符合预期）"))
        return 0 if ok else 1
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv: list[str]) -> int:
    if "--self-test" in argv:
        return self_test()
    apps_root = ROOT / "apps"
    if "--apps-root" in argv:
        apps_root = Path(argv[argv.index("--apps-root") + 1]).resolve()
    if not apps_root.is_dir():
        print(f"apps 根不存在：{apps_root}")
        return 2
    return run_scan(apps_root, verbose="--verbose" in argv, strict="--strict" in argv)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
