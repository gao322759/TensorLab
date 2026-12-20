// MCP 路径：把 assignin 与读回拆成两次独立 tools/call（判定 session 是否保留 base 变量）
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const EXE = "F:\\软件开发\\TensorLab\\target\\artifacts\\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe";
const OUT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\";

const p = spawn(EXE, [], { cwd: "F:\\软件开发\\TensorLab", stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
const res = [];
p.stdout.on("data", (d) => {
  buf += d.toString("utf8");
  let i;
  while ((i = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, i).trim(); buf = buf.slice(i + 1);
    if (!line) continue;
    try { res.push(JSON.parse(line)); } catch { res.push({ raw: line }); }
  }
});
p.stderr.on("data", (d) => res.push({ stderr: d.toString("utf8") }));

let id = 0;
const send = (o) => p.stdin.write(JSON.stringify({ jsonrpc: "2.0", id: ++id, ...o }) + "\n");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  send({ method: "initialize", params: { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "assignin-split", version: "0" } } });
  await wait(1500);
  p.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
  await wait(500);

  const steps = [
    ["step1 assignin", "eval", { code: "assignin('base','y',5)" }],
    ["step2 vars", "vars", {}],
    ["step3 disp(y)", "eval", { code: "disp(y)" }],
    ["step4 evalin", "eval", { code: "disp(evalin('base','y'))" }],
  ];
  const out = ["# MCP：assignin 与读回拆成独立 tools/call"];
  for (const [tag, tool, args] of steps) {
    send({ method: "tools/call", params: { name: tool, arguments: args } });
    await wait(1500);
    out.push("");
    out.push("## " + tag);
    out.push(JSON.stringify(res[res.length - 1]));
    out.push("RAWCOUNT=" + res.length);
  }
  fs.writeFileSync(path.join(OUT, "TL_EVAL_MCP2.txt"), out.join("\n") + "\n", "utf8");
  console.log(out.join("\n"));
  p.kill();
  process.exit(0);
})();
