// MCP 路径（沿用 probe1 已验证可用的握手结构）：assignin 与读回拆成独立 tools/call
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
const send = (o) => p.stdin.write(JSON.stringify(o) + "\n");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  send(push("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "assignin-split", version: "0" } }));
  await wait(1500);
  send({ jsonrpc: "2.0", method: "notifications/initialized" });
  send(push("tools/list", {}));
  await wait(1500);

  const out = ["# MCP：assignin 与读回拆成独立 tools/call（握手沿用已验证结构）"];
  const steps = [
    ["step1 eval(assignin)", "eval", { code: "assignin('base','y',5)" }],
    ["step2 vars", "vars", {}],
    ["step3 eval(disp(y))", "eval", { code: "disp(y)" }],
    ["step4 eval(disp(evalin))", "eval", { code: "disp(evalin('base','y'))" }],
  ];
  for (const [tag, tool, args] of steps) {
    const before = responses.length;
    send(push("tools/call", { name: tool, arguments: args }));
    await wait(2600);
    const got = responses.slice(before).filter((r) => r.id !== undefined && !r.result || (r.result && !r.result.tools));
    out.push("");
    out.push("## " + tag);
    out.push(JSON.stringify(responses[responses.length - 1]));
  }
  fs.writeFileSync(path.join(OUT, "TL_EVAL_MCP2.txt"), out.join("\n") + "\n", "utf8");
  console.log(out.join("\n"));
  p.kill();
  process.exit(0);
})();
