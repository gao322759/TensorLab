#!/usr/bin/env python3
"""检索边界检查（P2-7）：禁止在衍生副本目录里做文档一致性断言 / 检索。

背景：仓库里有 281 份 Markdown **副本**（frozen/ 62、dist/ 8、.tmp/ 130、.agents/ 68、
third_party/ 13）。它们是历史或第三方快照，**不是现行文档**。任何脚本若在副本目录里
遍历/读取 md 并据此断言"文档是否一致"，都会把过期副本当成现行事实（2019 年的 v0.1
镜像会"证明"今天的能力），是典型的假证据来源。

本脚本做两件事：

  1) 静态检查：扫描 tools/ tests/ .github/ 下的脚本，凡「遍历/读取类调用」与副本目录
     字面量出现在同一行，即判越界（红）。确需引用（例如生成统计里要列出副本总数）
     必须在该行加允许标记 `retrieval-boundary: allow` 并写明理由。
  2) 行为检查：导入 gen_facts，断言权威文档集合里**不含**任何副本路径；再以
     `--no-derived` 子进程跑一次，断言 总数 == 权威文档数（证明副本完全被排除）。

用法：
  python3 tools/docs/check_retrieval_boundary.py            # 检查仓库（0=绿，1=红）
  python3 tools/docs/check_retrieval_boundary.py --self-test  # 演示"越界报红 / 合规报绿"两类情形
  python3 tools/docs/check_retrieval_boundary.py --verbose
"""

from __future__ import annotations

import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# 与 tools/docs/gen_facts.py 的 DERIVED_TOPS 保持一致
COPY_DIRS = ("frozen", ".tmp", "dist", ".agents", "third_party")

SCAN_ROOTS = ("tools", "tests", ".github", "crates", "apps")
SCAN_SUFFIXES = (".py", ".sh", ".ps1", ".mjs", ".js", ".yml", ".yaml", ".rs", ".toml")
SKIP_DIR_NAMES = {".git", "target", "node_modules", "cargo-target", ".venv", "__pycache__"}

ALLOW_MARK = "retrieval-boundary: allow"

# 「遍历 / 读取文档」族的调用：与副本目录字面量同行出现即视为越界
TRAVERSAL_RE = re.compile(
    r"\b(rglob|glob|scandir|walk|read_text|readFileSync|readdirSync|find|grep|open)\b\s*\("
)
# 副本目录字面量：`frozen/`、`".tmp/"`、Path("dist")… 允许无斜杠写法（后接引号/斜杠）
COPY_RE = re.compile(r"(?P<q>['\"`])(?P<dir>" + "|".join(re.escape(d) for d in COPY_DIRS) + r")(?:/|\\)?(?P=q)")


def rel(p: Path) -> str:
    try:
        return p.relative_to(ROOT).as_posix()
    except ValueError:
        return str(p)


def iter_files() -> list[Path]:
    out: list[Path] = []
    for root in SCAN_ROOTS:
        base = ROOT / root
        if not base.is_dir():
            continue
        for dirpath, dirnames, filenames in os_walk(base):
            for fn in filenames:
                if fn.endswith(SCAN_SUFFIXES):
                    out.append(Path(dirpath) / fn)
    return sorted(out)


def os_walk(base: Path):
    """带剪枝的遍历（慢挂载下不能整仓 rglob：target/ 与 .agents/cargo-target 有几十万条目）。"""
    for dirpath, dirnames, filenames in __import__("os").walk(base):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIR_NAMES]
        yield dirpath, dirnames, filenames


def scan_text(text: str) -> list[tuple[int, str]]:
    """返回越界行：(行号, 原文)。"""
    hits: list[tuple[int, str]] = []
    for i, line in enumerate(text.splitlines(), 1):
        if ALLOW_MARK in line:
            continue
        if not COPY_RE.search(line):
            continue
        if not TRAVERSAL_RE.search(line):
            continue
        # 纯注释行也拦：注释里写「到 frozen/ 里 grep 一下」正是要防的误导
        hits.append((i, line.rstrip()))
    return hits


def check_repo(verbose: bool = False) -> int:
    failures = 0
    scanned = 0
    for f in iter_files():
        scanned += 1
        try:
            text = f.read_text(encoding="utf-8", errors="replace")
        except OSError as e:  # 不可读不算越界，但要可见
            print(f"[WARN] 读取失败 {rel(f)}: {e}")
            continue
        for lineno, line in scan_text(text):
            failures += 1
            print(f"[BOUNDARY-VIOLATION] {rel(f)}:{lineno}: {line.strip()}")

    # ---- 行为检查：权威集合不得含副本路径；--no-derived 下总数==权威数
    sys.path.insert(0, str(ROOT / "tools" / "docs"))
    import gen_facts  # noqa: E402  (延迟导入，便于 --self-test 在不依赖仓库时运行)

    auth = [gen_facts.rel(p) for p in gen_facts.authoritative_docs()]
    leaked = [p for p in auth if p.split("/")[0] in COPY_DIRS]
    if leaked:
        failures += len(leaked)
        for p in leaked:
            print(f"[BOUNDARY-VIOLATION] 权威文档集合混入副本路径: {p}")

    proc = subprocess.run(
        [sys.executable, str(ROOT / "tools" / "docs" / "gen_facts.py"), "--no-derived", "--stdout"],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        failures += 1
        print(f"[BOUNDARY-VIOLATION] gen_facts.py --no-derived 退出码 {proc.returncode}: {proc.stderr.strip()[:400]}")
    else:
        m_total = re.search(r"\| Markdown 总数 \| (\d+) \|", proc.stdout)
        m_auth = re.search(r"\| 权威文档数 \| (\d+) \|", proc.stdout)
        if not (m_total and m_auth):
            failures += 1
            print("[BOUNDARY-VIOLATION] gen_facts.py --no-derived 输出缺少数行，无法校验")
        else:
            total, authoritative = int(m_total.group(1)), int(m_auth.group(1))
            if total != authoritative:
                failures += 1
                print(
                    f"[BOUNDARY-VIOLATION] --no-derived 下 Markdown 总数({total}) != 权威文档数({authoritative})，"
                    "说明仍有副本目录被纳入检索"
                )
            elif verbose:
                print(f"[OK] --no-derived: total={total} == authoritative={authoritative}（副本已完全排除）")

    print(f"\n扫描文件 {scanned} 个；越界 {failures} 处；副本目录：{', '.join(COPY_DIRS)}")
    if failures:
        print("结果：RED（检索边界被破坏）")
        return 1
    print("结果：GREEN（未发现越界检索）")
    return 0


def self_test() -> int:
    """在临时目录演示两类情形：越界 → 红；合规 → 绿。不触碰仓库文件。"""
    print("== 情形 A：故意越界（在 frozen/ 里遍历 md 做文档一致性断言）==")
    bad = (
        "from pathlib import Path\n"
        "def check():\n"
        "    for p in Path('frozen').rglob('*.md'):\n"  # retrieval-boundary: allow - 自测样本，故意越界
        "        assert 'version = 0.3.0' in p.read_text()\n"
    )
    hits_a = scan_text(bad)
    for lineno, line in hits_a:
        print(f"[BOUNDARY-VIOLATION] selftest/bad.py:{lineno}: {line.strip()}")
    ok_a = len(hits_a) == 1

    print("\n== 情形 B：合规（只扫 docs/，副本目录有允许标记）==")
    good = (
        "from pathlib import Path\n"
        "for p in Path('docs').rglob('*.md'):   # retrieval-boundary: allow - 只扫权威目录\n"
        "    print(p)\n"
        "# retrieval-boundary: allow - 统计副本总数，不做一致性断言\n"
        "COPY_DIRS = ('frozen', '.tmp', 'dist', 'third_party')\n"
    )
    hits_b = scan_text(good)
    for lineno, line in hits_b:
        print(f"[BOUNDARY-VIOLATION] selftest/good.py:{lineno}: {line.strip()}")
    ok_b = len(hits_b) == 0

    print("\n== 情形 C：脚本真的落到磁盘上跑一遍（证明不是只在内存里判）==")
    with tempfile.TemporaryDirectory() as td:
        f = Path(td) / "bad.py"
        f.write_text(bad, encoding="utf-8")
        print(f"  临时文件：{f}（仅用于本自测，不写入仓库）")
        print(f"  该文件越界行数：{len(scan_text(f.read_text(encoding='utf-8')))}")

    print()
    print(f"情形 A 期望红：{'PASS' if ok_a else 'FAIL'}")
    print(f"情形 B 期望绿：{'PASS' if ok_b else 'FAIL'}")
    if ok_a and ok_b:
        print("自测结论：GREEN（两类情形均符合预期）")
        return 0
    print("自测结论：RED（检查器自身行为不符合预期）")
    return 1


def main(argv: list[str]) -> int:
    if "--self-test" in argv:
        return self_test()
    return check_repo(verbose="--verbose" in argv)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
