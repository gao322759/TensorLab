// 生成「合成变异体」：把 9 个函数的 ±0 分支恢复成修前语义（±0 不区分符号，一律取 +0 值）。
// 目的：实测 9 条新用例表达式在"修前语义"下是否真的会红（判别力），不依赖推断。
// 变异体落在 .tmp\elfun_mutants\（**不进 toolbox\**，主树保持干净）。
const fs = require("node:fs");
const path = require("node:path");
const SRC = "toolbox/ml-elfun";
const OUT = ".tmp/elfun_mutants";
fs.mkdirSync(OUT, { recursive: true });

// fn -> 修前 CONST（= 修前该函数对 +0 与 -0 给出的同一个值，取自 TL_PRIMS3.out.txt 修前实测）
const CONST = {
  acot: "pi/2",
  acotd: "90",
  acoth: "complex(0, pi/2)",
  acsch: "Inf",
  asech: "Inf",
  acsc: "complex(pi/2, -Inf)",
  acscd: "complex(90, -Inf)",
  asec: "complex(0, Inf)",
  asecd: "complex(0, Inf)",
};

for (const [fn, konst] of Object.entries(CONST)) {
  const p = path.join(SRC, fn + ".m");
  let s = fs.readFileSync(p, "utf8");
  const lines = s.split("\n");
  // 文件最后的 'end' 是函数体结束
  let lastEnd = -1;
  for (let i = lines.length - 1; i >= 0; i -= 1) {
    if (lines[i].trim() === "end") { lastEnd = i; break; }
  }
  if (lastEnd < 0) throw new Error("no final end: " + fn);
  const mut = [
    "    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\\）====",
    "    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 " + konst,
    "    if numel(x) == 1",
    "        if abs(x) == 0",
    "            y = " + konst + ";",
    "        end",
    "    else",
    "        i0m = find(abs(x) == 0);",
    "        if ~isempty(i0m)",
    "            y = complex(real(y), imag(y));",
    "            y(i0m) = " + konst + ";",
    "        end",
    "    end",
  ];
  lines.splice(lastEnd, 0, ...mut);
  fs.writeFileSync(path.join(OUT, fn + ".m"), lines.join("\n"), "utf8");
}
console.log("mutants=" + Object.keys(CONST).length);
