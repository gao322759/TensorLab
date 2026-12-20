#!/usr/bin/env node
// LLM 用量哨兵：统计 hermes request_dump（每次 API 调用一条），按小时聚合，
// 超过阈值（默认 120 次/小时）→ 写发件箱 alert + 暂停管道。
// 由 runtime 的定时器每 30 分钟调一次（--check），或人工直接运行查看报表。
//
// 用法：
//   node tools/agents/llm_usage.mjs                 # 报表
//   node tools/agents/llm_usage.mjs --check         # 哨兵检查（超阈值 → alert + pause 文件）
//   node tools/agents/llm_usage.mjs --budget 800 --window 60
import { readdirSync, readFileSync, existsSync, writeFileSync, appendFileSync } from "node:fs";
import { join } from "node:path";

const dir = join(process.env.LOCALAPPDATA || "", "hermes", "profiles", "tensorlab_worker", "sessions");
const args = process.argv.slice(2);
const arg = (n, d = null) => {
  const i = args.indexOf(n);
  return i >= 0 ? args[i + 1] : d;
};
const check = args.includes("--check");
const budget = Number(arg("--budget", process.env.TL_LLM_HOURLY_BUDGET || 120));
const windowMin = Number(arg("--window", 60));

const AGENT_DIR = process.env.TL_AGENT_DIR || join(process.cwd(), ".agents");
const OUTBOX = join(AGENT_DIR, "outbox", "messages.jsonl");
const PAUSE_FILE = join(AGENT_DIR, "pipeline.paused");

const files = readdirSync(dir).filter((f) => f.startsWith("request_dump_local-"));
// 文件名时间戳 = 本地时间（与 runtime.log 已对齐验证）
const stamps = files.map((f) => {
  const m = f.match(/_(\d{8})_(\d{2})(\d{2})(\d{2})/);
  return m ? { d: m[1], hh: m[2], mm: m[3], ss: m[4], f } : null;
}).filter(Boolean);

// 小时直方图
const hourly = new Map();
for (const s of stamps) {
  const key = `${s.d}_${s.hh}`;
  hourly.set(key, (hourly.get(key) || 0) + 1);
}
const sorted = [...hourly.entries()].sort();
for (const [k, v] of sorted.slice(-24)) console.log(`${k}  ${String(v).padStart(4)} calls`);

// 最近 N 分钟窗口计数（哨兵）
let recent = 0;
const now = new Date();
const pad = (n) => String(n).padStart(2, "0");
const cutoff = new Date(now.getTime() - windowMin * 60000);
const cutoffKey = `${cutoff.getFullYear()}${pad(cutoff.getMonth() + 1)}${pad(cutoff.getDate())}_${pad(cutoff.getHours())}${pad(cutoff.getMinutes())}${pad(cutoff.getSeconds())}`;
for (const s of stamps) {
  const t = `${s.d}_${s.hh}${s.mm}${s.ss}`;
  if (t >= cutoffKey) recent += 1;
}
console.log(`\n最近 ${windowMin} 分钟: ${recent} 次调用（预算 ${budget}）`);

if (check && recent > budget) {
  const msg = `🛑 LLM 调用超预算：最近 ${windowMin} 分钟 ${recent} 次（预算 ${budget}），管道暂停。检查是否有重试风暴（tools/agents/llm_usage.mjs 看直方图），处理后删除 .agents/pipeline.paused 恢复。`;
  appendFileSync(OUTBOX, JSON.stringify({ id: `out:llm-budget:${Date.now()}`, taskId: null, kind: "alert", text: msg, at: now.toISOString(), delivered: false }) + "\n", "utf8");
  writeFileSync(PAUSE_FILE, JSON.stringify({ reason: `LLM 调用超预算：${windowMin} 分钟内 ${recent} 次（预算 ${budget}）`, at: now.toISOString() }, null, 2));
  console.error(msg);
  process.exit(1);
}
