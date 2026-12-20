// MCP 路径探针：initialize → tools/list → 逐条 tools/call（eval / evalin / assignin 三形态）
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const EXE = "F:\\软件开发\\TensorLab\\target\\artifacts\\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe";
const OUT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\";

const reqs = [];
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
  let idx;
  while ((idx = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, idx).trim();
    buf = buf.slice(idx + 1);
    if (!line) continue;
    let obj;
    try { obj = JSON.parse(line); } catch { responses.push({ raw: line }); continue; }
    responses.push(obj);
  }
});
p.stderr.on("data", (d) => responses.push({ stderr: d.toString("utf8") }));

function send(o) { p.stdin.write(JSON.stringify(o) + "\n"); }

(async () => {
  send(push("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "eval-probe", version: "0" } }));
  await new Promise((r) => setTimeout(r, 1500));
  send({ jsonrpc: "2.0", method: "notifications/initialized" });
  send(push("tools/list", {}));
  await new Promise((r) => setTimeout(r, 1500));

  const list = responses.find((r) => r.result && r.result.tools);
  const tools = list ? list.result.tools : [];
  const evalTool = tools.find((t) => /eval/i.test(t.name)) || tools[0];
  const out = [];
  out.push("# MCP initialize / tools/list");
  out.push(JSON.stringify({ tools: tools.map((t) => ({ name: t.name, req: t.inputSchema && t.inputSchema.required })) }, null, 2));

  const codes = [
    ["eval-literal", "disp(eval('1+1'))"],
    ["evalin-base", "x = 42; disp(evalin('base','x'))"],
    ["assignin-base", "assignin('base','y',1); disp(y)"],
    ["eval-brace-inline", "c = {'1+1'}; disp(eval(c{1}))"],
  ];
  for (const [tag, code] of codes) {
    const argName = evalTool.inputSchema && evalTool.inputSchema.required && evalTool.inputSchema.required[0] || "code";
    const args = {};
    args[argName] = code;
    send(push("tools/call", { name: evalTool.name, arguments: args }));
    await new Promise((r) => setTimeout(r, 1800));
    const last = responses[responses.length - 1];
    out.push("");
    out.push("## " + tag + "  <- " + code);
    out.push(JSON.stringify(last));
  }
  fs.writeFileSync(path.join(OUT, "TL_EVAL_MCP.txt"), out.join("\n") + "\n", "utf8");
  console.log(out.join("\n"));
  p.kill();
  process.exit(0);
})();
