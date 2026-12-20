#!/usr/bin/env node
// 独立看门狗守护进程：按 TL_WATCHDOG_MS 周期巡检 worker（进程退出→标 exited→回收槽位/GPU/内核配额→派发等待队列）。
// 与 dsh-router 内置的自动巡检共用同一实现（shared/state.mjs sweepWorkers）；
// 本守护进程用于 MCP 服务进程未重启（仍跑旧代码）期间的过渡，或作为独立部署形态。
// 用法（建议经 `start /MIN` 在独立最小化控制台运行，输出重定向到 .agents/logs/watchdog-daemon.log）：
//   node tools/agents/watchdog-daemon.mjs
// 停止：关闭对应控制台窗口，或结束该 node 进程（状态文件无持久副作用，直接退出安全）。
import { mutate } from "./shared/state.mjs";
import { sweepWorkers } from "./shared/state.mjs";

const MS = Number(process.env.TL_WATCHDOG_MS || 60_000);
const STALE = Number(process.env.TL_WATCHDOG_STALE_MS || 120_000);

if (MS <= 0) {
  console.log("[watchdog-daemon] TL_WATCHDOG_MS<=0, disabled");
  process.exit(0);
}

console.log(`[watchdog-daemon] started at ${new Date().toISOString()}: every ${MS}ms, staleMs=${STALE}`);

setInterval(() => {
  try {
    const r = mutate((state) => sweepWorkers(state, STALE));
    if (r.exited.length) {
      console.log(`[${new Date().toISOString()}] exited: ${r.exited.join(", ")}`);
    }
    if (r.dispatchedFromQueue.length) {
      console.log(`[${new Date().toISOString()}] dispatched from queue: ${r.dispatchedFromQueue.join(", ")}`);
    }
  } catch (err) {
    console.error(`[${new Date().toISOString()}] sweep error: ${err.message}`);
  }
}, MS);

// 保持进程常驻（setInterval 已有 ref，不需要额外句柄）
