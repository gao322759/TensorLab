#!/usr/bin/env bash
# vendor_commit.sh — 把 third_party/runmat 一次性入库并提交（P0-A 的延迟执行入口）。
#
# 背景（实测，2026-12-02）：
#   本仓库位于 Windows 盘 `F:\` 经 DrvFs 的挂载点 /workspace/TensorLab 上，
#   `git add` 每文件需要创建 loose object（写 + fsync），
#   单文件基线 7 s；关闭 fsync 后仍 ~2.1 s/文件；
#   22 个文件（runmat-lexer）耗时 46 s；3,272 个 `.rs`（含非 .rs 共更多文件）外推约 1.9 小时。
#   因此本脚本不放进普通 CI，而是在「有 ≥2 h 连续窗口」时由人工/门禁后一次性执行。
#
# 用法：
#   bash tools/vendor_commit.sh            # 正式执行
#   bash tools/vendor_commit.sh --dry-run  # 只做前置检查与体积/规模报告，不写 index
#
# 安全保证（与任务约束一致）：
#   - 只 add 唯一路径 third_party/runmat（**绝不** `git add -A` / `git add .`）
#   - 执行前要求暂存区为空，避免把工作区其它 300+ 项改动混进本次提交
#   - 执行前检测 .git/index.lock：活进程持锁则中止；确认陈旧锁才移除
#   - 只提交 third_party/runmat 与其中的 PATCHES.md，不 push

set -euo pipefail

TARGET="third_party/runmat"
MSG='chore(vendor): vendor third_party/runmat @ a26ec81 with local patches (K34/K41)'
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

# 仓库根（脚本位于 tools/ 下）
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

say() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

say "== vendor_commit: root=$ROOT target=$TARGET dry_run=$DRY_RUN"

# ---------------------------------------------------------------- 0. 路径存在性
[ -d "$TARGET" ] || die "$TARGET not found; 先确认 vendored 树已就位"
[ -f "$TARGET/PATCHES.md" ] || say "WARN: $TARGET/PATCHES.md 不存在（补丁清单缺失，建议先补齐再提交）"

# ---------------------------------------------------------------- 1. 陈旧 index.lock 检测
LOCK=".git/index.lock"
if [ -e "$LOCK" ]; then
  say "WARN: 发现 $LOCK"
  ls -l "$LOCK" || true
  if pgrep -af "git (add|commit|status|diff)" >/dev/null 2>&1; then
    pgrep -af "git (add|commit|status|diff)" || true
    die "有 git 进程正在运行，疑似活锁；请等其结束或人工确认后再跑本脚本"
  fi
  # 无 git 进程：按 mtime 判定是否陈旧（>300 s 视为陈旧）
  if [ -n "$(find "$LOCK" -mmin +5 2>/dev/null)" ]; then
    say "INFO: 无 git 进程且锁已超过 5 min → 判定为陈旧锁，移除"
    rm -f "$LOCK"
  else
    die "锁很新（<5 min）且无 git 进程，可能刚被清理/创建中；请人工确认后重跑"
  fi
fi

# ---------------------------------------------------------------- 2. 暂存区必须为空
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
if [ "$STAGED" != "0" ]; then
  say "ERROR: 暂存区已有 $STAGED 个文件，拒绝继续（避免把无关改动混进 vendor commit）"
  git diff --cached --name-only | head -20
  die "先执行: git reset（或 git restore --staged <path>）"
fi
say "OK: 暂存区为空"

# ---------------------------------------------------------------- 3. 规模与耗时预估
# 注意：DrvFs 上 `find`/`du` 递归遍历本身就可能耗时数分钟（实测 `du -sh` 曾 300 s 超时），
# 因此默认使用已核实的常量；需要重新测量时显式设 SCALE_PROBE=1。
FILES_TOTAL="3,272+ (.rs 3,272，全文件更多)"
SIZE="~65 MB (46 crates)"
if [ "${SCALE_PROBE:-0}" = "1" ]; then
  say "INFO: SCALE_PROBE=1 → 重新遍历统计（可能耗时数分钟）"
  FILES_TOTAL="$(find "$TARGET" -type f | wc -l | tr -d ' ')"
  SIZE="$(du -sh "$TARGET" 2>/dev/null | cut -f1)"
fi
say "INFO: $TARGET → 文件 ${FILES_TOTAL}、体积 ${SIZE}"
say "INFO: 预估耗时 ≈ 1.9 小时（实测 2.1 s/文件 × ~3.3k 文件；DrvFs 上 loose object 写入是瓶颈）"
say "INFO: 建议在 tmux/screen/后台任务中运行，避免终端断开中断 git add"

if [ "$DRY_RUN" = "1" ]; then
  say "DRY-RUN: 前置检查通过，未写入 index。"
  exit 0
fi

# ---------------------------------------------------------------- 4. add（唯一路径，关闭 fsync）
say "== step 1/2: git add $TARGET（core.fsync=none，预计 ~1.9 h，请勿中断）"
START=$(date +%s)
git -c core.fsync=none add -- "$TARGET"
ADD_SEC=$(( $(date +%s) - START ))
ADDED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
say "== add 完成：${ADD_SEC}s，暂存 ${ADDED} 个文件"
[ "$ADDED" -gt 0 ] || die "add 后暂存区为空，异常中止（未提交）"

# 双保险：确认没有本路径以外的文件被暂存
FOREIGN="$(git diff --cached --name-only | grep -v "^${TARGET}/" | head -20 || true)"
if [ -n "$FOREIGN" ]; then
  say "ERROR: 暂存区出现非目标路径文件："
  printf '%s\n' "$FOREIGN"
  die "中止提交；请 git reset 后重试"
fi

# ---------------------------------------------------------------- 5. commit（只提交已暂存内容）
say "== step 2/2: git commit"
git commit -m "$MSG" \
  -m "Vendored RunMat kernel fork: 46 crates, 3,272 .rs, 1,592,154 lines, ~65 MB." \
  -m "Upstream baseline: a26ec81abb2f42ad71b6983c136f7e701ecb367a (dirty=true)." \
  -m "Local patches documented in third_party/runmat/PATCHES.md: K34 (runmat-lexer tokenizer trailing-dot float), K41 (runmat-hir anonymous multi-output forwarding), plus 3 'TensorLab fork' sites (runmat-core session/run.rs static-analysis downgrade; runmat-mir dataflow + engine/state implicit varargin facts); last 3 have no dedicated canary (stated in PATCHES.md)." \
  -m "License check: 46/46 LICENSE files are Apache-2.0 text, while 41 manifests declare license=MIT (+license-file) and 5 declare Apache-2.0 without license-file; docs/attribution.md:12 says 'Apache-2.0 / MIT' — discrepancy recorded for docs owner, not changed here."

COMMIT_SEC=$(( $(date +%s) - START ))
say "== commit 完成：总耗时 ${COMMIT_SEC}s"

# ---------------------------------------------------------------- 6. 入库后核验
say "== 核验"
say "git ls-tree HEAD third_party | wc -l = $(git ls-tree HEAD third_party | wc -l)"
say "git ls-files $TARGET | wc -l       = $(git ls-files "$TARGET" | wc -l)"
say "git status --porcelain \\| grep third_party = $(git status --porcelain | grep third_party || echo '(none)')"
say "HEAD: $(git log --oneline -1)"
say "提示：本脚本不 push。需要推送时请人工确认后执行 git push。"
