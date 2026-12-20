#!/usr/bin/env node
/**
 * TL-L5-ERR-STDERR-DOUBLE-WRITE 第二阶段：按"错误消息核心串"计数。
 *
 * 为什么要第二阶段：第一阶段的标记计数（"Error"/"错误"/"出错"）会把 MATLAB 的**栈帧**与
 * TL 的**会话级消息**也数进去，不能直接当"同一条消息打了几次"。本阶段只数**消息核心串**，
 * 且每个 (case, side) 可登记**多条**待数串（"同一条消息"与"另一条不同消息"分列）。
 *
 * 输出：<rawdir>/stderr-dw-msgcore-<N>rows-<M>records.tsv（已存在则 REFUSE OVERWRITE，exit 2）
 * 列：id side tag core_utf8_len occurrences err_bytes
 */
const fs = require("node:fs");
const path = require("node:path");

const rawDir = path.resolve(process.argv[2] || "docs/review/2026-12-08-stderr-double-write/raw");

// 两侧串刻意不同（本地化原文）；用 \u 转义写，规避源文件编码干扰。
const CORE = {
  E1: {
    ML: [{ tag: "msg", str: "\u8bed\u53e5\u4e0d\u5b8c\u6574\u6216\u4e3a\u7a7a" }],
    TL: [{ tag: "msg", str: "unexpected end of input" }],
  },
  E2: {
    ML: [{ tag: "msg", str: "\u7d22\u5f15\u8d85\u8fc7\u6570\u7ec4\u5143\u7d20\u7684\u6570\u91cf" }],
    TL: [{ tag: "msg", str: "Index must not exceed 1" }],
  },
  E3: {
    ML: [{ tag: "msg", str: "\u8f93\u5165\u53c2\u6570\u7684\u6570\u76ee\u4e0d\u8db3" }],
    TL: [{ tag: "msg", str: "expected at least 1 args" }],
  },
  E4: {
    ML: [{ tag: "msg", str: "boom_q1" }],
    TL: [{ tag: "msg", str: "boom_q1" }],
  },
  E5: {
    // ML 侧不能只用函数名当计数串：源码回显行 `z = nosuchfn_q1(1);` 里也有函数名，
    // 会把"消息 + 源码行"数成 2。故 ML 用消息里独有的「无法识别」，TL 用自己的完整消息。
    ML: [{ tag: "msg", str: "\u65e0\u6cd5\u8bc6\u522b" }],
    TL: [{ tag: "msg", str: "Undefined function: nosuchfn_q1" }],
  },
  E6: {
    ML: null,
    TL: [
      { tag: "line1-cancelled", str: "Execution cancelled by user" },
      { tag: "line2-timedout", str: "execution timed out after 200 ms" },
    ],
  },
  E7: {
    ML: null,
    TL: [
      { tag: "line1-boom", str: "boom_repl" },
      { tag: "line2-session", str: "REPL line(s) failed in a non-interactive session" },
    ],
  },
};

const rows = [];
for (const f of fs.readdirSync(rawDir).filter((x) => x.endsWith(".json")).sort()) {
  const rec = JSON.parse(fs.readFileSync(path.join(rawDir, f), "utf8"));
  const id = rec.probe_id;
  const m = id.match(/E(\d)/);
  const key = m ? `E${m[1]}` : null;
  const side = rec.side;
  const entries = key && CORE[key] ? CORE[key][side] : null;
  const errBuf = fs.readFileSync(path.join(rawDir, f.replace(/\.json$/, ".err.bin")));
  const text = errBuf.toString("utf8");
  if (!entries) {
    rows.push({
      id,
      side,
      tag: "(not registered for this side)",
      core_utf8_len: "",
      occurrences: "",
      err_bytes: errBuf.length,
    });
    continue;
  }
  for (const e of entries) {
    rows.push({
      id,
      side,
      tag: e.tag,
      core_utf8_len: Buffer.byteLength(e.str, "utf8"),
      occurrences: text.split(e.str).length - 1,
      err_bytes: errBuf.length,
    });
  }
}

const cols = Object.keys(rows[0]);
const lines = [cols.join("\t")];
for (const r of rows) lines.push(cols.map((c) => String(r[c])).join("\t"));
const nRecords = new Set(rows.map((r) => r.id)).size;
const outTsv = path.join(rawDir, `stderr-dw-msgcore-${rows.length}rows-${nRecords}records.tsv`);
if (fs.existsSync(outTsv)) {
  console.error(`REFUSE OVERWRITE: ${outTsv}`);
  process.exit(2);
}
fs.writeFileSync(outTsv, lines.join("\n") + "\n", "utf8");
for (const l of lines) console.log(l);
