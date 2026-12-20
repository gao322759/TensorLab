// MCP 全格重采（一份 session、逐格独立 tools/call，结果逐格落盘；不靠人眼读日志）
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const EXE = "F:\\软件开发\\TensorLab\\target\\artifacts\\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe";
const OUT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\";

let id = 0;
const push = (method, params) => {
  const msg = { jsonrpc: "2.0", id: ++id, method };
  if (params !== undefined) msg.params = params;
  return msg;
};
const p = spawn(EXE, [], { cwd: "F:\\软件开发\\TensorLab", stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
const responses = [];
p.stdout.on("data", (d) => {
  buf += d.toString("utf8");
  let i;
  while ((i = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, i).trim(); buf = buf.slice(i + 1);
    if (!line) continue;
    try { responses.push(JSON.parse(line)); } catch { responses.push({ raw: line }); }
  }
});
p.stderr.on("data", (d) => responses.push({ stderr: d.toString("utf8") }));
const send = (o) => p.stdin.write(JSON.stringify(o) + "\n");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  send(push("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "eval-full", version: "0" } }));
  await wait(1600);
  send({ jsonrpc: "2.0", method: "notifications/initialized" });
  send(push("tools/list", {}));
  await wait(1600);

  const cells = [
    ["MCP-1 eval-literal", "eval", "disp(eval('1+1'))"],
    ["MCP-2 eval-varstring", "eval", "s = '1+1'; disp(eval(s))"],
    ["MCP-3 eval-brace-inline", "eval", "c = {'1+1'}; disp(eval(c{1}))"],
    ["MCP-4 evalin-const", "eval", "x = 42; disp(evalin('base','x'))"],
    ["MCP-5 evalin-brace-inline", "eval", "names = {'z'}; z = 9; disp(evalin('base',names{1}))"],
    ["MCP-6 assignin-same-snippet", "eval", "assignin('base','w',3); disp(w)"],
    ["MCP-7 assignin-split-call", "eval", "disp(w)"],
    ["MCP-8 vars", "vars", null],
  ];

  const out = ["# MCP 全格重采（同一 session，逐格独立 tools/call）",
               "# 采集器：docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\mcp_probe4.cjs",
               "# exe：target\\artifacts\\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe"];
  for (const [tag, tool, code] of cells) {
    const before = responses.length;
    const args = code === null ? {} : { code };
    send(push("tools/call", { name: tool, arguments: args }));
    await wait(2600);
    const fresh = responses.slice(before).filter((r) => r.id !== undefined || r.raw);
    const last = fresh[fresh.length - 1];
    out.push("");
    out.push("## " + tag + (code ? "   <- " + code : ""));
    out.push("RESPONSES_DELTA=" + fresh.length);
    out.push(JSON.stringify(last === undefined ? null : last));
  }
  fs.writeFileSync(path.join(OUT, "TL_EVAL_MCP_FULL.txt"), out.join("\n") + "\n", "utf8");
  console.log(out.join("\n"));
  p.kill();
  process.exit(0);
})();
