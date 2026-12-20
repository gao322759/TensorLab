#!/usr/bin/env bash
# K13 目录级函数解析污染：最小复现 + 触发条件收窄 + 独立顶级目录隔离交付验证
#
# 用法（仓库根）：
#   bash repro/k13-isolation/repro.sh              # 跑一次（默认走 Rust canary）
#   bash repro/k13-isolation/repro.sh --repeat 3   # 连续跑 N 次逐行对比（结果须一致）
#   bash repro/k13-isolation/repro.sh --cli        # 用已构建的 CLI 跑同一组实验（无需 cargo）
#
# 两层实验，断言口径一致：
#   1) Rust canary（默认，权威）：cargo test -p tl-kernel --test k13_isolation_canary
#      每个用例一个独立 RunMatSession（0.6.2 的搜索路径是 per-session），不挂 toolbox，
#      因此只测量"同一目录里放几个语义函数定义"这一个变量。
#   2) --cli：用 target/debug/tensorlab.exe（先 cargo build -p tl-cli -j 2）跑等价矩阵；
#      适合无法编译 Rust 侧时快速复核。注意 CLI 会把整棵 toolbox 挂上路径——
#      `addpath` 是**前插**，所以夹具目录里的同名文件仍然生效。
#
# 矩阵（两层同名）：
#   control 1 定义 / 2 定义           → f = 5
#   3 定义（3 个单函数文件 / 公开+局部） → `Not enough input arguments`
#   4 定义（tri.m 含两级局部）          → 静默错值（f = 3，不报错）
#   受害者目录 + 污染者目录（跨目录 3 定义）→ f = 5（隔离可行）
#   交付坏布局：真实 fminsearch + lsqnonneg + quadprog 同目录 → `Not enough input arguments`
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -W 2>/dev/null || true)"
if [ -z "${ROOT:-}" ] || [ ! -d "$ROOT/toolbox" ]; then
    ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fi
CARGO="${CARGO_EXE:-cargo}"
EXE="${EXE:-$ROOT/target/debug/tensorlab.exe}"
MODE=canary
REPEAT=1
while [ $# -gt 0 ]; do
    case "$1" in
        --repeat) REPEAT="${2:-3}"; shift 2 ;;
        --cli) MODE=cli; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
OUT="$ROOT/target/canary-k13-repro"
mkdir -p "$OUT"

# ---------------------------------------------------------------- Rust canary
canary() {
    ( cd "$ROOT" && "$CARGO" test -p tl-kernel --test k13_isolation_canary -- --nocapture 2>&1 ) \
        | grep -E '^K13' || true
}

# ---------------------------------------------------------------- CLI 矩阵
V='function [x, f] = fminsearch(fun, x0)
    x = x0;
    f = fun(x);
end'
P='function x = quadprog(H, f)
    x = qp_core(H, f);
end

function x = qp_core(H, f)
    x = f;
end'
ONE='function y = one(x)
    y = 3;
end'
TWO='function y = two(a, b)
    y = a + b;
end'
TRI='function x = tri(v)
    x = tri_a(v);
end

function x = tri_a(v)
    x = tri_b(v);
end

function x = tri_b(v)
    x = v(1) + v(2);
end'

put() { printf '%s\n' "$2" > "$B/$1"; }

# run_case <标签> <addpath 目录...>：执行 fminsearch(@(v) v1^2+v2^2, [1 2])，正确值 f=5
run_case() {
    local label="$1"; shift
    local body=""
    for p in "$@"; do body="${body}addpath('$p');"$'\n'; done
    cat > "$B/_drv.m" <<EOF
${body}[x, f] = fminsearch(@(v) v(1)^2 + v(2)^2, [1 2]);
fprintf('f=%g\n', f);
EOF
    local out
    out="$("$EXE" run "$B/_drv.m" 2>&1 | sed 's/ *\[VM [0-9.]* ms\]//g' | tr '\n' ' ' | sed 's/  */ /g')"
    printf 'K13|%-34s| %s\n' "$label" "$out"
}

cli_matrix() {
    B="$OUT/cli"
    rm -rf "$B" 2>/dev/null
    for c in c1 c2 c3 c4 c5 iso poll a qp; do mkdir -p "$B/$c"; done
    put c1/fminsearch.m "$V"
    put c2/fminsearch.m "$V"; put c2/one.m "$ONE"
    put c3/fminsearch.m "$V"; put c3/one.m "$ONE"; put c3/two.m "$TWO"
    put c4/fminsearch.m "$V"; put c4/quadprog.m "$P"
    put c5/fminsearch.m "$V"; put c5/tri.m "$TRI"
    put iso/fminsearch.m "$V"; put poll/quadprog.m "$P"
    cp "$ROOT/toolbox/optimization/fminsearch.m" "$ROOT/toolbox/optimization/lsqnonneg.m" "$B/a/"
    put a/quadprog.m "$P"
    cp "$ROOT/repro/k13-isolation/optim_quadprog/quadprog.m" "$B/qp/quadprog.m"

    run_case "1 控制 1 定义"                 "$B/c1"
    run_case "2 控制 2 定义 / 2 文件"         "$B/c2"
    run_case "3 三定义（3 个单函数文件）"      "$B/c3"
    run_case "4 三定义（公开+同文件局部）"     "$B/c4"
    run_case "5 四定义（tri.m 两级局部）"      "$B/c5"
    run_case "6 隔离：受害者目录 + 污染者目录" "$B/iso" "$B/poll"
    run_case "7 坏布局：quadprog 进 optimization" "$B/a"

    # 交付布局：quadprog 在独立顶级目录，fminsearch/quadprog 两边都要可用
    cat > "$B/_delivery.m" <<EOF
addpath('$B/qp');
[x, f] = fminsearch(@(v) (v(1)-1)^2 + (v(2)-2)^2, [0 0]);
q = quadprog([2 0;0 2], [-3 -5]);
fprintf('fminsearch=(%g,%g) fval=%g quadprog=(%g,%g)\n', x(1), x(2), f, q(1), q(2));
EOF
    local out
    out="$("$EXE" run "$B/_delivery.m" 2>&1 | sed 's/ *\[VM [0-9.]* ms\]//g' | tr '\n' ' ' | sed 's/  */ /g')"
    printf 'K13|%-34s| %s\n' "8 交付布局：quadprog 独立顶级目录" "$out"
}

# ---------------------------------------------------------------- 主流程
if [ "$MODE" = cli ]; then
    [ -f "$EXE" ] || { echo "missing $EXE — run: cargo build -p tl-cli -j 2" >&2; exit 2; }
    echo "== K13 CLI 矩阵（EXE=$EXE）=="
    runner=cli_matrix
else
    echo "== K13 Rust canary 矩阵（cargo test -p tl-kernel --test k13_isolation_canary）=="
    runner=canary
fi

for run in $(seq 1 "$REPEAT"); do
    echo "--- run $run/$REPEAT"
    "$runner" | tee "$OUT/$MODE.$run.txt"
    if [ "$run" -gt 1 ]; then
        if diff -q "$OUT/$MODE.1.txt" "$OUT/$MODE.$run.txt" >/dev/null; then
            echo "  [stable] run $run identical to run 1"
        else
            echo "  [UNSTABLE] run $run differs from run 1:"
            diff "$OUT/$MODE.1.txt" "$OUT/$MODE.$run.txt"
        fi
    fi
done
echo "== 产物：$OUT/$MODE.*.txt =="
