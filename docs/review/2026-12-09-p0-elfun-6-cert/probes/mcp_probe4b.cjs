// MCP 权威重采 v5：按 request id 精确配对响应（不靠 delta），逐格判定
// 关键实验：干净 assignin 是否落库 / 同 snippet 静态读是否把 assignin 也一起拖死（vars 佐证）
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const EXE = "F:\\软件开发\\TensorLab\\target\\artifacts\\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe";
const OUT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\";

let id = 0;
const p = spawn(EXE, [], { cwd: "F:\\软件开发\\TensorLab", stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
const byId = new Map();
p.stdout.on("data", (d) => {
  buf += d.toString("utf8");
  let i;
  while ((i = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, i).trim(); buf = buf.slice(i + 1);
    if (!line) continue;
    try {
      const o = JSON.parse(line);
      if (o.id !== undefined) byId.set(o.id, o);
    } catch { /* ignore non-json */ }
  }
});
const send = (o) => p.stdin.write(JSON.stringify(o) + "\n");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const call = (tool, args) => {
  const myId = ++id;
  send({ jsonrpc: "2.0", id: myId, method: "tools/call", params: { name: tool, arguments: args } });
  return myId;
};
const textOf = (o) => {
  if (!o || !o.result) return "(无响应)";
  const r = Array.isArray(o.result) ? o.result : o.result.content;
  if (!r) return JSON.stringify(o.result);
  return r.map((x) => (x && x.text !== undefined ? x.text : JSON.stringify(x))).join("");
};

(async () => {
  send({ jsonrpc: "2.0", id: ++id, method: "initialize", params: { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "v5", version: "0" } } });
  await wait(1600);
  send({ jsonrpc: "2.0", method: "notifications/initialized" });
  const tlId = ++id;
  send({ jsonrpc: "2.0", id: tlId, method: "tools/list", params: {} });
  await wait(1600);

  const steps = [
    ["C1 vars 起点", "vars", {}, "确认起始无 w / q"],
    ["C2 eval 字面量", "eval", { code: "disp(eval('1+1'))" }, "应 2"],
    ["C3 eval 变量实参", "eval", { code: "s = '1+1'; disp(eval(s))" }, "应 2"],
    ["C4 eval 花括号实参", "eval", { code: "c = {'1+1'}; disp(eval(c{1}))" }, "预期 ERR DynamicWorkspace"],
    ["C5 evalin 常量名", "eval", { code: "x = 42; disp(evalin('base','x'))" }, "应 42"],
    ["C6 evalin 花括号名", "eval", { code: "nm = {'z'}; z = 9; disp(evalin('base',nm{1}))" }, "MATLAB 为 9；TL 预期 ERR"],
    ["C7 assignin 干净调用（无静态读）", "eval", { code: "assignin('base','w',3)" }, "应无错"],
    ["C8 vars（w 是否落库）", "vars", {}, "应出现 w"],
    ["C9 disp(w) 另一次 call", "eval", { code: "disp(w)" }, "若持久化应 3"],
    ["C10 同 snippet：assignin + 静态读 q", "eval", { code: "assignin('base','q',7); disp(q)" }, "MATLAB OK；TL 预期 ERR"],
    ["C11 vars（q 是否落库）", "vars", {}, "若 assignin 未执行则无 q ← 关键佐证"],
  ];

  const ids = [];
  for (const [tag, tool, args] of steps) {
    ids.push(call(tool, args));
    await wait(2200);
  }
  await wait(2500);

  const out = ["# MCP 权威重采 v5（按 request id 精确配对，不靠 delta）",
               "# 采集器：probes\\mcp_probe4b.cjs；exe：tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe",
               "# 判定规则：每格输出 = 该格 request id 对应的 result[0].text 原文"];
  steps.forEach(([tag, , , expect], i) => {
    const r = byId.get(ids[i]);
    out.push("");
    out.push(`## ${tag}    [预期: ${expect}]`);
    out.push("REQ_ID=" + ids[i] + "   GOT=" + (r ? "yes" : "NO_RESPONSE"));
    out.push(textOf(r));
  });
  fs.writeFileSync(path.join(OUT, "TL_EVAL_MCP_V5.txt"), out.join("\n") + "\n", "utf8");
  console.log(out.join("\n"));
  p.kill();
  process.exit(0);
})();
