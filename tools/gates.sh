#!/usr/bin/env bash
# TensorLab P0-A 门禁执行包（Linux / macOS / WSL）
#
# 用途：在**具备工具链的机器**上逐条实跑四项门禁 + 两条可选门禁，把
#       「命令 + 退出码 + 尾部 40 行输出」追加到 docs/review/P0A-gates-raw.md。
#
# 本脚本不安装任何东西、不联网、不做任何暂存或提交动作、不修改源码。
#
# 用法：
#   bash tools/gates.sh preflight # 只写环境/版本/HEAD 到 raw（每次运行都会自动先跑）
#   bash tools/gates.sh deps      # 只检查前置依赖（不安装、不判 PASS/FAIL）
#   bash tools/gates.sh fmt       # cargo fmt --all -- --check
#   bash tools/gates.sh check     # cargo check --workspace
#   bash tools/gates.sh test      # cargo test --workspace -j 2
#   bash tools/gates.sh layers    # cargo run -p xtask -- layers
#   bash tools/gates.sh compare   # 构建 tl-cli 后跑 toolbox 对拍（默认 --no-matlab）
#   bash tools/gates.sh gui       # 桌面端 GUI smoke（需 node + Chrome/Edge）
#   bash tools/gates.sh all       # deps + fmt + check + layers + test + compare + gui
#   bash tools/gates.sh local     # 本机可得的部分：deps + fmt，其余 5 个 stage 记"环境阻断未执行"
#   bash tools/gates.sh --help
#
# 环境变量：
#   JOBS=1              test 步骤的 -j 值（默认 2；链接 OOM 时改 1）
#   EXCLUDE_DESKTOP=1   test 步骤加 --exclude tl-desktop（会显式记录"排除了什么"）
#   BROWSER=/path/to/chrome|msedge   gui 步骤的浏览器路径
#   NO_MATLAB=0         compare 步骤不传 --no-matlab（需本机 MATLAB R2026a）
#   RAW_OUT=...         原始输出落盘路径（默认 docs/review/P0A-gates-raw.md）
#
# 退出码：全部 PASS → 0；任一 FAIL → 1；仅 INFO/SKIP → 0

set -uo pipefail

# 工具链常在 ~/.cargo/bin 而不在非登录 shell 的默认 PATH（本容器实测）：
# 不补的话 `cargo` 会 127，被误读成"门禁失败"。补进 PATH，并在 preflight 里如实记录。
if [ -d "$HOME/.cargo/bin" ]; then
  case ":$PATH:" in
    *":$HOME/.cargo/bin:"*) ;;
    *) PATH="$HOME/.cargo/bin:$PATH" ;;
  esac
fi
export PATH

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT" || exit 2

RAW_OUT="${RAW_OUT:-docs/review/P0A-gates-raw.md}"
JOBS="${JOBS:-2}"
LOG="/tmp/p0a-gates-$$.log"   # 每步的完整输出暂存（不写进仓库，避免污染 git status）
RUN_ID="$(date -u '+%Y%m%dT%H%M%SZ')-$$"   # 本次运行标识：raw 是追加模式，靠它区分历次运行

declare -a SUMMARY=()          # 元素形如 "fmt|PASS|12s"

# ----------------------------------------------------------------- utilities
now_utc() { date -u '+%Y-%m-%d %H:%M:%S UTC'; }

hr() { printf '%s\n' "------------------------------------------------------------"; }

ensure_raw() {
  if [ ! -f "$RAW_OUT" ]; then
    {
      echo "# P0-A 门禁原始输出（gates.sh 自动生成）"
      echo
      echo "> 由 \`tools/gates.sh\` **追加**写入。请**整份回传**给团队，不要删改。"
      echo "> ⚠ 追加模式：本文件会保留历次运行的全部输出，**底部为最新一次**；"
      echo ">   每段以 \`## ===== 本次运行：<RUN_ID> =====\` 分隔，**不是多份不同结果**。"
      echo ">   判读某次结论时，请只看该 RUN_ID 段内的 stage 与末尾汇总表。"
      echo "> 机器：$(uname -srm 2>/dev/null)；时间：$(now_utc)"
      echo
    } >> "$RAW_OUT"
  fi
}

# run_gate <stage> <shell-command> [说明]
# 执行命令 → 追加命令/退出码/尾部 40 行到 RAW_OUT → 记入汇总
run_gate() {
  local stage="$1" cmd="$2" note="${3:-}"
  local t0 t1 rc verdict
  ensure_raw
  t0=$(date +%s)
  hr; echo "## stage: $stage"; echo "cmd: $cmd"
  [ -n "$note" ] && echo "note: $note"
  bash -o pipefail -c "$cmd" >"$LOG" 2>&1
  rc=$?
  t1=$(date +%s)
  if [ "$rc" -eq 0 ]; then verdict=PASS; else verdict=FAIL; fi
  SUMMARY+=("$stage|$verdict|$((t1 - t0))s|$rc")

  {
    hr
    echo "## stage: $stage"
    echo
    echo '```text'
    echo "\$ $cmd"
    echo '```'
    [ -n "$note" ] && { echo "> note: $note"; echo; }
    echo "- 退出码：**$rc** → **$verdict**"
    echo "- 耗时：$((t1 - t0))s"
    echo "- 尾部 40 行输出："
    echo
    echo '```text'
    tail -n 40 "$LOG" 2>/dev/null || echo "（无输出）"
    echo '```'
    echo
  } >> "$RAW_OUT"

  summary_line "$stage" "$verdict" "$((t1 - t0))s" "$rc"
  return 0   # 单步失败不中断后续步骤
}

# 记录"未执行/跳过"，也进汇总表，避免静默通过
skip_gate() {
  local stage="$1" reason="$2" verdict="${3:-SKIP}"
  ensure_raw
  SUMMARY+=("$stage|$verdict|—|—")
  {
    hr
    echo "## stage: $stage"
    echo
    echo "- 判定：**$verdict**（未执行，不是通过）"
    echo "- 原因：$reason"
    echo
  } >> "$RAW_OUT"
  summary_line "$stage" "$verdict" "—" "—"
}

# 记录"环境阻断、未执行"：必须留痕，且绝不允许写成 INFO / PASS
stage_blocked() {
  local stage="$1" reason="$2"
  ensure_raw
  SUMMARY+=("$stage|BLOCKED|—|—")
  {
    hr
    echo "## stage: $stage"
    echo
    echo "- 判定：**未执行（环境阻断）**——不是通过，也不是失败"
    echo "- 原因：$reason"
    echo
  } >> "$RAW_OUT"
  summary_line "$stage" "BLOCKED" "—" "—"
}

summary_line() {
  printf '%-10s %-6s %-6s %s\n' "$1" "$2" "$3" "rc=$4"
}

write_summary() {
  ensure_raw
  {
    echo
    echo "## 汇总表"
    echo
    echo "| stage | 判定 | 耗时 | 退出码 |"
    echo "|---|---|---|---|"
    for row in "${SUMMARY[@]:-}"; do
      IFS='|' read -r s v t c <<< "$row"
      echo "| $s | $v | $t | $c |"
    done
    echo
    echo "> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；"
    echo ">   SKIP = 前置缺件未执行（不等于通过）；BLOCKED = 环境阻断、本轮未执行（**不等于通过，也不等于失败**）。"
    echo ">   INFO = 仅信息（如 deps），不参与 PASS/FAIL。"
    echo "> 生成时间：$(now_utc)；运行 ID：$RUN_ID；仓库 HEAD：$(git rev-parse --short HEAD 2>/dev/null || echo 'n/a')"
    echo "> 未提交改动数与工具链版本见本次运行的 \`stage: preflight\`（本文件为追加模式，以上为本次运行）"
    echo
  } >> "$RAW_OUT"
  echo
  echo "=== 汇总（同时已写入 $RAW_OUT）==="
  printf '%-10s %-6s %-6s %s\n' stage 判定 耗时 退出码
  for row in "${SUMMARY[@]:-}"; do
    IFS='|' read -r s v t c <<< "$row"
    printf '%-10s %-6s %-6s %s\n' "$s" "$v" "$t" "rc=$c"
  done
}

# --------------------------------------------------------------------- stages

# 每次运行的段首：把"这是第几次运行"写死在 raw 里，防止 4 段汇总表被误读成 4 份结果
begin_run() {
  ensure_raw
  {
    hr
    echo "## ===== 本次运行：$RUN_ID（$(now_utc)）====="
    echo
  } >> "$RAW_OUT"
}

# preflight：把环境与代码版本写进 raw。没有 HEAD 的门禁结果无法绑定到代码版本，
# 因此每次运行都先写这一段（不需要用户显式选 stage）。
stage_preflight() {
  ensure_raw
  local out
  out="$(mktemp)"
  {
    echo "== preflight：环境与版本（用于把下面的门禁结果绑定到代码版本）=="
    printf '%-16s %s\n' "系统"        "$(uname -srm 2>/dev/null || echo n/a)"
    printf '%-16s %s\n' "运行 ID"     "$RUN_ID"
    printf '%-16s %s\n' "rustc -V"    "$(bash -c 'rustc -V' 2>&1 | head -1)"
    printf '%-16s %s\n' "cargo -V"    "$(bash -c 'cargo -V' 2>&1 | head -1)"
    printf '%-16s %s\n' "node -v"     "$(bash -c 'node -v' 2>&1 | head -1)"
    printf '%-16s %s\n' "git HEAD"    "$(git rev-parse --short HEAD 2>/dev/null || echo n/a)"
    printf '%-16s %s\n' "git branch"  "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo n/a)"
    printf '%-16s %s\n' "未提交改动数" "$(git status --porcelain 2>/dev/null | wc -l)"
    # 工具链落点（本容器踩过：cargo 只在 ~/.cargo/bin、shell 不 source profile → 误判"没装"；
    # 本脚本启动时已把该目录前置进 PATH，故上面 cargo -V/rustc -V 能拿到真实版本）
    printf '%-16s %s\n' "~/.cargo/bin"   "$([ -d "$HOME/.cargo/bin" ] && echo "存在（已前置进 PATH）" || echo 不存在)"
    printf '%-16s %s\n' "该目录 cargo"   "$(c="$HOME/.cargo/bin/cargo"; [ -x "$c" ] && echo "$c" || echo 无)"
    printf '%-16s %s\n' "该目录 rustc"   "$(c="$HOME/.cargo/bin/rustc"; [ -x "$c" ] && echo "$c" || echo 无)"
    printf '%-16s %s\n' "toolchain rustc" "$(h=$(ls "$HOME"/.rustup/toolchains/*/bin/rustc 2>/dev/null | head -1); echo "${h:-无（疑似半装 toolchain）}")"
  } > "$out" 2>&1
  cat "$out"
  {
    echo "## stage: preflight"
    echo
    echo '```text'
    cat "$out"
    echo '```'
    echo
  } >> "$RAW_OUT"
  rm -f "$out"
  return 0
}

stage_deps() {
  local missing=0 out
  out="$(mktemp)"
  {
    echo "== 前置依赖检查（只检查，不安装）=="
    chk() { # chk <名字> <命令> <最低要求>
      local name="$1" cmd="$2" need="$3" res
      if res=$(bash -c "$cmd" 2>&1 | head -1) && [ -n "$res" ]; then
        printf '  [OK]   %-12s %-40s (要求：%s)\n' "$name" "$res" "$need"
      else
        printf '  [MISS] %-12s %-40s (要求：%s)\n' "$name" "未找到：$res" "$need"
        missing=$((missing + 1))
      fi
    }
    chk "cargo"   "cargo --version"   ">=1.78（Cargo.lock v4 格式）"
    chk "rustc"   "rustc --version"   ">=1.78"
    chk "rustfmt" "cargo fmt --version" "随 stable toolchain"
    chk "cmake"   "cmake --version"   "hdf5-metno 静态构建需要"
    chk "cc"      "cc --version"      "C 编译器（hdf5-metno）"
    chk "c++"     "c++ --version"     "C++ 编译器"
    chk "pkg-config" "pkg-config --version" "仅 Linux 桌面端需要"
    chk "node"    "node --version"    ">=18（compare / gui 需要）"

    if [ "$(uname -s)" = "Linux" ]; then
      if pkg-config --exists webkit2gtk-4.1 2>/dev/null; then
        echo "  [OK]   webkit2gtk-4.1  $(pkg-config --modversion webkit2gtk-4.1)  (tl-desktop 需要)"
      else
        echo "  [MISS] webkit2gtk-4.1  未找到  → tl-desktop 会编译失败，请装 libwebkit2gtk-4.1-dev libgtk-3-dev libsoup-3.0-dev librsvg2-dev"
        missing=$((missing + 1))
      fi
    fi

    if [ -n "${BROWSER:-}" ] && [ -e "$BROWSER" ]; then
      echo "  [OK]   browser        $BROWSER"
    else
      echo "  [MISS] browser        未通过 BROWSER 指定 Chrome/Edge 路径（gui 步骤会判 SKIP/FAIL）"
      missing=$((missing + 1))
    fi

    echo
    echo "缺失项计数：$missing（缺失不等于门禁失败，但相关 stage 会 FAIL/SKIP）"
  } > "$out" 2>&1

  cat "$out"
  # 明细必须落盘：deps 的用途就是解释"后面的 stage 为什么跑不了"，只打控制台等于白跑
  ensure_raw
  {
    hr
    echo "## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）"
    echo
    echo '```text'
    cat "$out"
    echo '```'
    echo
  } >> "$RAW_OUT"
  rm -f "$out"

  # deps 本身不参与 PASS/FAIL，只登记 INFO
  SUMMARY+=("deps|INFO|—|—")
  return 0
}

stage_fmt()   { run_gate fmt   'cargo fmt --all -- --check'; }

stage_check() { run_gate check 'cargo check --workspace'; }

stage_layers() {
  run_gate layers 'cargo run -p xtask -- layers' \
    "期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账"
}

stage_test() {
  # 只跑本轮 P1-1 的 demo 断言（unit test，位于 crates/tl-commands/src/lib.rs）：
  #   cargo test -p tl-commands demo_reports_have_expected_shape -- --exact
  # 全量测试（默认）覆盖它；上面这条用于快速定位 demo 断言回归。
  # 内核数值 canary（`cargo test --workspace` 已覆盖，均为数值断言、非 happy-path）：
  #   crates/tl-kernel/tests/k28_continue_semantics.rs   → K28 continue 语义（s==9 等 5 例）
  #   crates/tl-kernel/tests/k41_anonymous_multioutput.rs → K41 匿名函数多输出转发
  #   third_party/runmat/runmat-lexer/tests/operators.rs → K34 尾随点浮点不吃元素级算子
  # 单独复跑某一条：cargo test -p tl-kernel --test k28_continue_semantics
  local cmd="cargo test --workspace -j $JOBS" note="JOBS=$JOBS"
  if [ "${EXCLUDE_DESKTOP:-0}" = "1" ]; then
    cmd="cargo test --workspace --exclude tl-desktop -j $JOBS"
    note="**已显式排除 tl-desktop**（EXCLUDE_DESKTOP=1）：该 crate 依赖 webkit2gtk pkg-config，缺库会中断整个 workspace 测试。排除不等于通过。"
  fi
  run_gate test "$cmd" "$note"
}

stage_compare() {
  if ! command -v node >/dev/null 2>&1; then
    skip_gate compare "未找到 node，对拍未执行（不等于通过）" SKIP
    return 0
  fi
  if [ "${NO_MATLAB:-1}" = "0" ]; then
    run_gate compare 'cargo build -p tl-cli && node tests/toolbox_compare.mjs' \
      "目录：tests/toolbox_cases/*.json；未加 --no-matlab，需本机 MATLAB R2026a（默认路径 D:/Program Files/MATLAB/R2026a/bin/matlab.exe）"
  else
    run_gate compare 'cargo build -p tl-cli && node tests/toolbox_compare.mjs --no-matlab' \
      "仅跑 TensorLab 侧（无 MATLAB）；用例数见输出，勿手写"
  fi
}

# GUI 门禁的"不静默通过"约定（实现即下面四处 skip_gate 分支）：
#   - 缺 node / 缺浏览器 / BROWSER 路径不存在 / 脚本缺失 → 一律 skip_gate 记 SKIP 并写明原因，
#     汇总表显示 SKIP（不是 PASS），raw 文件里同时写明"未执行 ≠ 通过"；
#   - 只有在真的调用 gui_smoke.mjs 且脚本返回非 0 时才记 FAIL；
#   - 脚本退出码仅由 FAIL 决定（SKIP 不当失败，但也绝不当通过）。
stage_gui() {
  local bin="$ROOT/apps/tl-desktop/ui/tests/gui_smoke.mjs"
  if [ ! -f "$bin" ]; then
    skip_gate gui "未找到 apps/tl-desktop/ui/tests/gui_smoke.mjs" SKIP
    return 0
  fi
  if ! command -v node >/dev/null 2>&1; then
    skip_gate gui "未找到 node（需 >=18），GUI 断言未执行（不等于通过）" SKIP
    return 0
  fi
  if [ -z "${BROWSER:-}" ]; then
    skip_gate gui "未通过 BROWSER 指定 Chrome/Edge 可执行文件路径；脚本内置候选仅为 Windows 路径（msedge.exe / chrome.exe），Linux/macOS 必须显式指定。未执行 ≠ 通过。" SKIP
    return 0
  fi
  if [ ! -e "$BROWSER" ]; then
    skip_gate gui "BROWSER=$BROWSER 不存在；未执行（不等于通过）" SKIP
    return 0
  fi
  run_gate gui "node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser '$BROWSER'" \
    "真实 index.html + 无头浏览器 + CDP；断言条数见输出"
}

usage() {
  sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'
}

# ----------------------------------------------------------------------- main
cmd="${1:---help}"
case "$cmd" in
  -h|--help|help) usage; exit 0 ;;
esac

# 每次运行都先落"本次运行"分隔与 preflight（环境/版本/HEAD），
# 保证 raw 里任何 gate 结果都能绑定到代码版本，且不会把多段汇总表误读成多份结果。
begin_run
stage_preflight

case "$cmd" in
  preflight) : ;;   # preflight 已在上面执行
  deps)    stage_deps ;;
  fmt)     stage_fmt ;;
  check)   stage_check ;;
  test)    stage_test ;;
  layers)  stage_layers ;;
  compare) stage_compare ;;
  gui)     stage_gui ;;
  all)
    stage_deps
    stage_fmt
    stage_check
    stage_layers
    stage_test
    stage_compare
    stage_gui
    ;;
  local)
    # 本容器能跑的那部分：deps 明细 + fmt（只需 rustfmt）。
    # 其余 stage 一律显式记"环境阻断"，不留空、不写 INFO/PASS。
    stage_deps
    stage_fmt
    stage_blocked check "cargo check 需要 crate 依赖缓存；本机 ~/.cargo/registry 仅 index/（无 cache/），
非 offline 会卡在 Updating crates.io index（实测 120 s 超时 REAL_RC=124），本轮不等待拉包。"
    stage_blocked layers "同 check：cargo run -p xtask -- layers 需编译 xtask（依赖 toml crate），无 crate 缓存无法构建。"
    stage_blocked test "同 check：cargo test 需编译全部被测 crate，无 crate 缓存；本机亦无 node/MATLAB，compare 输入不全。"
    stage_blocked compare "需先 cargo build -p tl-cli 且需 node（本机无 node），无 crate 缓存无法构建。"
    stage_blocked gui "需 node ≥18 + Chrome/Edge；本机 node 未安装、无浏览器，BROWSER 未指定。"
    ;;
  *) echo "未知子命令：$cmd"; echo; usage; exit 2 ;;
esac

write_summary

# 汇总判定：任一 FAIL → 1
rc=0
for row in "${SUMMARY[@]:-}"; do
  case "$row" in
    *"|FAIL|"*) rc=1 ;;
  esac
done
echo
echo "原始输出已追加到：$RAW_OUT"
echo "请把该文件**全文回传**给团队。"
exit "$rc"
