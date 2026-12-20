#!/usr/bin/env python3
"""Generate docs/facts.md — 静态可得的项目事实基线。

设计目标（P0-B）：
  把「文档里到处漂移的数字」收敛到一个**可重跑**的生成器。本脚本只用 Python 3.11+
  标准库（含 tomllib），无第三方依赖；不编译、不联网、不修改除 docs/facts.md 外的任何文件。

事实分两类，输出里逐项标注：
  [静态可得]      本脚本直接算出来，任何人重跑应得到同一结果。
  [需 cargo 实跑] 本环境（无 Rust 工具链）无法计算，只登记「该跑什么命令」，绝不填数。

用法：
  python3 tools/docs/gen_facts.py                  # 生成 docs/facts.md
  python3 tools/docs/gen_facts.py --check-index    # 校验 docs/README.md 覆盖全部权威文档（missing 非空 → rc=1）

--check-index 的输出会同时打印「基线 74（P0-B 前）+ 本轮新增 N = 当前数」：
数字变大时先看这一行，区分"新增了文档"与"统计漂移"（后者才是 bug）。
若只想要"当前数"，看 facts.md；若要"排除副本的当前数"，用 --no-derived。
  python3 tools/docs/gen_facts.py --stdout         # 只打印，不写文件
  python3 tools/docs/gen_facts.py --no-derived    # 完全排除衍生副本目录（frozen/ dist/ .tmp/ .agents/ third_party/）

检索边界（P2-7）：衍生副本目录里的 md 是历史快照，**不得**被当作现行文档统计或引用。
--no-derived 让口径显式收缩到「权威文档 + 组件目录」，与 tools/docs/check_retrieval_boundary.py 一致。
"""

from __future__ import annotations

import os
import re
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FACTS_OUT = ROOT / "docs" / "facts.md"

# 衍生副本 / 运行时 / 第三方 vendor：不计入「权威文档」
DERIVED_TOPS = ("frozen", "dist", ".tmp", ".agents", "third_party")
# 仅包含**权威**文档的目录（不含任何副本）
AUTHORITATIVE_TOPS = ("docs", "packaging", "repro", "tools", "toolbox")

# 机器生成、每次运行都被覆盖/追加的日志与证据文件：**不计入任何文档计数**。
# 理由：P0A-gates-raw.md 是 tools/gates.ps1 每次执行都重写的原始输出，随运行次数增长；
# 把它算进「权威文档数」会让计数不可复现（同一天跑两次门禁数字就变），
# 且它不是给人读的规范文档，而是待复核的原始证据。仍登记在 docs/README.md §8 以便检索。
EXCLUDE_FILES = ("docs/review/P0A-gates-raw.md",)

# P2-7：--no-derived 时，连"衍生副本计数"也不扫（口径收缩到权威文档）
EXCLUDE_DERIVED = "--no-derived" in sys.argv

# P0-B 动手前的权威文档基线（**含** docs/README.md 自身）。用来说明"数字变多是新增，不是漂移"。
BASELINE_AUTHORITATIVE = 74

# 与 tools/xtask/src/main.rs:14-24 保持一致
LAYERS = {
    "tl-types": 0,
    "tl-linalg": 1,
    "tl-kernel": 2,
    "tl-parser": 3,
    "tl-interpreter": 4,
    "tl-jit": 5,
    "tl-mex": 6,
    "tl-toolbox": 7,
    "tl-commands": 8,
}
# 与 tools/xtask/src/main.rs:27 保持一致（唯一判据在源码，本文只是镜像）
L0_ALLOWED_EXTERNAL = ("serde", "serde_json", "runmat-value")


def rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()


def is_derived(p: Path) -> bool:
    parts = p.relative_to(ROOT).parts
    return bool(parts) and parts[0] in DERIVED_TOPS


def is_excluded(p: Path) -> bool:
    """机器生成的日志/证据文件：不计入任何文档计数（见 EXCLUDE_FILES）。"""
    try:
        return rel(p) in EXCLUDE_FILES
    except ValueError:
        return False


def _walk_md(base: Path) -> list[Path]:
    """在 base 下遍历 *.md，剪掉 target/.git/node_modules。

    必须按目录分治：本机 /workspace 是慢速挂载，整仓 os.walk 会把 `target/`
    一起扫进去（几分钟级）；分目录后每个 <15s。
    """
    out: list[Path] = []
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = [
            d
            for d in dirnames
            if d not in (".git", "target", "node_modules", "cargo-target")
        ]
        for fn in filenames:
            if fn.endswith(".md"):
                out.append(Path(dirpath) / fn)
    return out


def all_markdown() -> list[Path]:
    """全文 Markdown 列表（不含 `target/` 与 `.git/`，与 01 报告口径一致）。"""
    out: list[Path] = sorted(ROOT.glob("*.md"))
    tops = AUTHORITATIVE_TOPS if EXCLUDE_DERIVED else AUTHORITATIVE_TOPS + DERIVED_TOPS
    for d in tops:
        base = ROOT / d
        if base.is_dir():
            out += _walk_md(base)
    return sorted(p for p in set(out) if not is_excluded(p))


def authoritative_docs() -> list[Path]:
    """权威文档 = 根 *.md + docs/** + 组件级（packaging/repro/tools/toolbox）。"""
    out: list[Path] = []
    out += sorted(ROOT.glob("*.md"))
    docs = ROOT / "docs"
    if docs.is_dir():
        out += sorted(docs.rglob("*.md"))
    for d in ("packaging", "repro", "tools", "toolbox"):
        base = ROOT / d
        if base.is_dir():
            out += sorted(base.rglob("*.md"))
    return sorted(p for p in set(out) if not is_excluded(p))


def md_stats() -> dict:
    all_md = all_markdown()
    derived = [] if EXCLUDE_DERIVED else [p for p in all_md if is_derived(p)]
    auth = authoritative_docs()
    return {
        "total": len(all_md),
        "authoritative": len(auth),
        "derived": len(derived),
        "by_derived_dir": {
            d: sum(1 for p in derived if p.relative_to(ROOT).parts[0] == d)
            for d in DERIVED_TOPS
        },
    }


def layering() -> dict:
    manifests: list[Path] = []
    for base in ("crates", "apps"):
        for p in sorted((ROOT / base).rglob("Cargo.toml")):
            if len(p.relative_to(ROOT / base).parts) <= 5:
                manifests.append(p)

    disc: dict[str, tuple[bool, Path]] = {}
    for m in manifests:
        try:
            d = tomllib.loads(m.read_text(encoding="utf-8"))
        except Exception as e:  # noqa: BLE001 - 只读诊断，报告即可
            print(f"WARN: 无法解析 {rel(m)}: {e}", file=sys.stderr)
            continue
        name = d.get("package", {}).get("name")
        if not name:
            continue
        disc[name] = (rel(m).startswith("apps/"), m)

    fails: list[str] = []
    edges = 0
    for name, (_is_app, mp) in disc.items():
        if name == "xtask":
            continue
        d = tomllib.loads(mp.read_text(encoding="utf-8"))
        deps: list[str] = []
        for k in ("dependencies", "dev-dependencies"):
            deps += list(d.get(k, {}).keys())
        edges += len(deps)
        self_layer = LAYERS.get(name)
        for dep in deps:
            if dep not in disc:
                if self_layer == 0 and dep not in L0_ALLOWED_EXTERNAL:
                    fails.append(f"{name}: L0 只允许 {list(L0_ALLOWED_EXTERNAL)}，发现 {dep}")
                continue
            dep_is_app, _ = disc[dep]
            if dep_is_app or LAYERS.get(dep) is None:
                fails.append(f"{name}: 依赖 app `{dep}`")
                continue
            dep_layer = LAYERS[dep]
            if self_layer is not None and dep_layer >= self_layer:
                fails.append(f"{name}: layer {self_layer} → `{dep}` layer {dep_layer}")
    for lname in LAYERS:
        if lname not in disc:
            fails.append(f"层表引用的 crate 缺失：{lname}")
    return {"manifests": len(disc), "edges": edges, "failures": fails, "crates": sorted(disc)}


def toolbox_stats() -> dict:
    files = sorted((ROOT / "toolbox").rglob("*.m"))
    lines = 0
    for f in files:
        try:
            lines += len(f.read_text(encoding="utf-8", errors="ignore").splitlines())
        except OSError:
            pass
    return {"files": len(files), "lines": lines}


def help_topic_count() -> int | None:
    src = ROOT / "crates" / "tl-interpreter" / "src" / "lib.rs"
    if not src.is_file():
        return None
    text = src.read_text(encoding="utf-8", errors="ignore")
    start = text.find("pub fn help_topic")
    if start < 0:
        return None
    rest = text[start:]
    nxt = rest.find("\npub fn ", 1)
    body = rest if nxt < 0 else rest[:nxt]
    return len(re.findall(r'^\s+"[a-z0-9_]+"\s*=>', body, re.M))


def demo_stats() -> dict:
    d = ROOT / "demos"
    files = sorted(p for p in d.glob("*.m")) if d.is_dir() else []
    return {"files": len(files), "names": [p.name for p in files]}


def md_link_targets(readme: Path) -> set[str]:
    text = readme.read_text(encoding="utf-8", errors="ignore")
    targets: set[str] = set()
    for m in re.finditer(r"\[[^\]]*\]\(([^)\s]+)\)", text):
        t = m.group(1).split("#")[0].strip()
        if not t or t.startswith(("http://", "https://", "mailto:")):
            continue
        target = (readme.parent / t).resolve()
        try:
            targets.add(target.relative_to(ROOT).as_posix())
        except ValueError:
            continue
    # 同时接受纯文本路径（不写成链接的行内路径）
    for p in authoritative_docs():
        r = rel(p)
        if r in text:
            targets.add(r)
    return targets


def section9_stats(readme: Path) -> dict:
    """复算 docs/README.md §9「研究副产物」的条目数，并与文中声明的「N 份」比对。

    存在的理由：这个份数曾被写错——README 顶部摘要写「30 份」而 §9 实际 32 条，
    人眼核对漏过一次。这里让脚本每次复算，**判据可复跑就不靠人记**。

    计数口径（与 2026-12-02-P0B2-标注记录.md §3.3 一致，勿另立一套）：
      数据行 = §9 内以 `|` 开头的行 − 表头 1 行 − 分隔行 1 行
      交叉核对：链接行（`| [` 开头）+ 代码行（`| \\`` 开头）+ other = 数据行
    注意：不要用单一正则判据（如 `^\\| \\`` 只能数到行内代码行），本仓库 §9 大部分行是
    markdown 链接、只有含全角字符的路径用行内代码，单正则必然数错。
    """
    text = readme.read_text(encoding="utf-8", errors="ignore")
    lines = text.split("\n")
    start = next((i for i, l in enumerate(lines) if re.match(r"^##\s*9[.、]", l)), None)
    if start is None:
        return {"found": False}
    end = next(
        (i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")),
        len(lines),
    )
    block = lines[start:end]
    rows = [l for l in block if l.startswith("|")]
    sep = re.compile(r"^\|[\s:|-]+\|?\s*$")
    data = [l for l in rows[1:] if not sep.match(l)]  # rows[0] 是表头
    links = sum(1 for l in data if re.match(r"^\|\s*\[", l))
    codes = sum(1 for l in data if re.match(r"^\|\s*`", l))
    declared = [int(m.group(1)) for m in re.finditer(r"（\s*\**(\d+)\s*份", text)]
    declared += [int(m.group(1)) for m in re.finditer(r"以下\s*\**(\d+)\s*份", text)]
    return {
        "found": True,
        "rows": len(rows),
        "data": len(data),
        "links": links,
        "codes": codes,
        "others": len(data) - links - codes,
        "declared": declared,
    }


def check_index() -> int:
    readme = ROOT / "docs" / "README.md"
    if not readme.is_file():
        print("docs/README.md 不存在")
        return 2
    have = md_link_targets(readme)
    auth = authoritative_docs()
    required = [p for p in auth if rel(p) != "docs/README.md"]
    missing = sorted(rel(p) for p in required if rel(p) not in have)
    delta = len(auth) - BASELINE_AUTHORITATIVE
    sign = "+" if delta >= 0 else "-"
    # 把基线数与增量写进输出本身：看到数字变化时，第一眼就能分清"新增"还是"漂移"。
    print(
        f"authoritative: {len(required)}（不含索引自身 docs/README.md）"
        f"｜基线 {BASELINE_AUTHORITATIVE}（P0-B 前，含索引）{sign} 本轮新增 {abs(delta)}"
        f" = {len(auth)}（含索引）"
    )
    print(f"missing: {missing}")

    # §9 条目数复算：份数写错两次（30/32）后固化进脚本，输出即判据，不靠人记。
    s9 = section9_stats(readme)
    bad_s9 = False
    if not s9.get("found"):
        print("§9 entries: 未找到（`## 9.` 章节缺失，跳过份数校验）")
    else:
        print(
            f"§9 entries: {s9['data']} ({s9['links']} links + {s9['codes']} code"
            f" + {s9['others']} other)"
            f"［表格行 {s9['rows']} − 表头 1 − 分隔 1］"
        )
        if s9["others"]:
            print(f"§9 注意: 有 {s9['others']} 行既非链接也非行内代码，请确认是否为漏写路径")
        decl = sorted(set(s9["declared"]))
        if not decl:
            print("§9 declared: 未在正文找到「N 份」声明")
        else:
            ok = decl == [s9["data"]]
            bad_s9 = not ok
            print(
                f"§9 declared: {'/'.join(str(d) for d in decl)}"
                f" → {'consistent' if ok else 'MISMATCH'}"
            )
            if not ok:
                print(
                    f"§9 不一致: 正文声明 {decl} 与表格实际 {s9['data']} 条不符"
                    f"（改声明，或在表里补/删行后复跑本命令）"
                )

    if missing or bad_s9:
        # 语义：missing 非空或 §9 份数不一致 → 退出码 1（CI 必须红，否则门禁形同虚设）
        reasons = []
        if missing:
            reasons.append(f"{len(missing)} 份权威文档未登记进 docs/README.md")
        if bad_s9:
            reasons.append("§9 声明份数与实际条目数不一致")
        print(f"结果: rc=1 —— {'；'.join(reasons)}")
        return 1
    print("结果: rc=0 —— 全部权威文档均已登记，§9 份数自洽")
    return 0


def render() -> str:
    md = md_stats()
    lay = layering()
    tb = toolbox_stats()
    ht = help_topic_count()
    dm = demo_stats()

    L = []
    L.append("# 静态事实基线（生成文件，请勿手改）")
    L.append("")
    L.append("> 由 `python3 tools/docs/gen_facts.py` 生成。它是**数字类事实的唯一出处**：")
    L.append("> 其他文档引用数字时应写「见 `docs/facts.md`」，不要各自重写一份。")
    L.append("> 本机无 Rust / Node 工具链，因此凡标 `[需 cargo 实跑]` 的项都**只有命令、没有数字**。")
    L.append("")
    L.append("## 一、文档规模")
    L.append("")
    L.append("| 事实 | 值 | 类别 | 口径 |")
    L.append("|---|---:|---|---|")
    L.append(f"| Markdown 总数 | {md['total']} | [静态可得] | `os.walk`（逐目录剪枝），排除 `target/` 与 `.git/`；另排除机器生成日志 {', '.join(f'`{e}`' for e in EXCLUDE_FILES)} |")
    L.append(f"| 权威文档数 | {md['authoritative']} | [静态可得] | 根 `*.md` + `docs/**` + `packaging|repro|tools|toolbox` 下 `*.md`（含索引自身）；另排除机器生成日志 {', '.join(f'`{e}`' for e in EXCLUDE_FILES)} |")
    if EXCLUDE_DERIVED:
        L.append(
            "| 衍生副本数 | 未统计 | [静态可得] | 本次以 `--no-derived` 运行：衍生副本目录 `frozen/` `dist/` `.tmp/` `.agents/` `third_party/` **完全排除在检索与计数之外**（检索边界，见 P2-7） |"
        )
    else:
        L.append(
            f"| 衍生副本数 | {md['derived']} | [静态可得] | `frozen/` `dist/` `.tmp/` `.agents/`（不含 3.2G 的 `cargo-target/` 构建缓存）`third_party/` |"
        )
    if not EXCLUDE_DERIVED:
        for d, n in md["by_derived_dir"].items():
            L.append(f"| └ `{d}/` | {n} | [静态可得] | 同上 |")
    L.append("")
    L.append("## 二、Rust 工作区与分层")
    L.append("")
    L.append("| 事实 | 值 | 类别 | 口径 |")
    L.append("|---|---:|---|---|")
    L.append(f"| manifest 数 | {lay['manifests']} | [静态可得] | `crates/`+`apps/` 下 `Cargo.toml`（深度 ≤5，不含 `tools/xtask`） |")
    L.append(f"| 依赖边数 | {lay['edges']} | [静态可得] | 各 manifest 的 `dependencies`+`dev-dependencies` 键数（与 `tools/xtask` 同口径） |")
    L.append(f"| 分层违规数 | {len(lay['failures'])} | [静态可得] | 复算 `tools/xtask/src/main.rs` 的 5 条规则 |")
    L.append(f"| L0 外部白名单 | `{'`, `'.join(L0_ALLOWED_EXTERNAL)}` | [静态可得] | 镜像 `main.rs:27`，**判据以源码为准** |")
    L.append("| `cargo xtask layers` 实跑结论 | 待实跑 | [需 cargo 实跑] | `cargo xtask layers`（无工具链时 `cargo: command not found`） |")
    L.append("")
    if lay["failures"]:
        L.append("静态复算发现的违规：")
        L.append("")
        for f in lay["failures"]:
            L.append(f"- ❌ {f}")
        L.append("")
    L.append("## 三、代码与测试规模")
    L.append("")
    L.append("| 事实 | 值 | 类别 | 口径 |")
    L.append("|---|---:|---|---|")
    L.append(f"| toolbox `.m` 文件数 | {tb['files']} | [静态可得] | `toolbox/**/*.m` |")
    L.append(f"| toolbox `.m` 总行数 | {tb['lines']} | [静态可得] | 逐文件 `splitlines()` 求和 |")
    L.append(f"| help 主题数 | {ht if ht is not None else 'N/A'} | [静态可得] | `crates/tl-interpreter/src/lib.rs` 的 `help_topic` match 分支数 |")
    L.append(f"| demos 数 | {dm['files']} | [静态可得] | `demos/*.m`（{', '.join(dm['names'])}） |")
    L.append("| Rust 测试函数数 | 待实跑 | [需 cargo 实跑] | `grep -rn '#\\[test\\]' crates apps tools --include=*.rs`（静态 grep 可近似，但 target 数需 `cargo test -- --list`） |")
    L.append("| 测试通过数 / FAIL 数 | 待实跑 | [需 cargo 实跑] | `cargo test --workspace -j 1`，统计 `test result:` 行 |")
    L.append("| toolbox 对拍用例数 | 待实跑 | [需 cargo 实跑] | `node tests/toolbox_compare.mjs --no-matlab` 输出的用例总数 |")
    L.append("| GUI 断言数 | 待实跑 | [需 cargo 实跑] | `node apps/tl-desktop/ui/tests/gui_smoke.mjs` 的 `check(` 通过数 |")
    L.append("")
    L.append("## 四、需要实跑才能写入的数字（禁止手填）")
    L.append("")
    L.append("| 项 | 应跑命令 | 判据 |")
    L.append("|---|---|---|")
    L.append("| 分层门 | `cargo xtask layers` | 退出码 0 且输出 `layering invariants hold` |")
    L.append("| 格式门 | `cargo fmt --all -- --check` | 退出码 0、无 diff |")
    L.append("| 测试门 | `cargo test --workspace -j 1` | 所有 `test result: ok`，FAIL=0 |")
    L.append("| 对拍门 | `node tests/toolbox_compare.mjs`（无 MATLAB 时加 `--no-matlab`） | FAIL 列全 0；无 MATLAB 时 SKIP 需显式标注 |")
    L.append("| GUI 门 | `node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser <path>` | 退出码 0 |")
    L.append("")
    L.append("## 五、权威文档清单（自动生成，供索引核对）")
    L.append("")
    L.append("| 路径 | 行数 |")
    L.append("|---|---:|")
    for p in authoritative_docs():
        try:
            n = len(p.read_text(encoding="utf-8", errors="ignore").splitlines())
        except OSError:
            n = 0
        L.append(f"| `{rel(p)}` | {n} |")
    L.append("")
    return "\n".join(L)


def main(argv: list[str]) -> int:
    if "--check-index" in argv:
        return check_index()
    text = render()
    if "--stdout" in argv:
        print(text)
        return 0
    FACTS_OUT.write_text(text, encoding="utf-8")
    print(f"wrote {rel(FACTS_OUT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
