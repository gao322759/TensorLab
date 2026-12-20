#!/usr/bin/env node
/** 体检 §四 明细里的名字形态：非标识符字符、大小写变体、潜在高危副作用名（只读）。 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const data = JSON.parse(fs.readFileSync(path.join(ROOT, "docs/review/2026-12-08-parity-refresh/parity_rows.json"), "utf8"));
const rows = data.rows;
const unimpl = rows.filter((r) => r.status === "未实现");

const weird = unimpl.filter((r) => !/^[A-Za-z_][A-Za-z0-9_]*$/.test(r.name));
const dotted = unimpl.filter((r) => /\./.test(r.name));

// 高危名（0 参调用的副作用/阻塞面）：先给一个语义集合，再与实际未实现名单求交
const RISKY = [
  "exit", "quit", "keyboard", "input", "pause", "system", "unix", "dos", "getenv", "setenv",
  "save", "load", "diary", "delete", "rmdir", "mkdir", "cd", "pwd", "clear", "clc", "home",
  "rehash", "restoredefaultpath", "rmpath", "userpath", "what", "who", "whos", "beep",
  "clipboard", "web", "winopen", "print", "printdlg", "uisetcolor", "inputdlg", "questdlg",
  "uigetfile", "uiputfile", "uigetdir", "listdlg", "menu", "sound", "soundsc", "audioplayer",
  "audiorecorder", "videoinput", "wavrecord", "wavplay", "mex", "mbuild", "mcc", "dos",
  "perl", "java", "py", "feature", "dbstop", "dbquit", "dbcont", "dbstep", "profile",
  "profsave", "timerfind", "timerfindall", "pause", "waitfor", "waitforbuttonpress", "ginput",
  "gtext", "rbbox", "dragrect", "selectdata", "datacursormode", "rotate3d", "pan", "zoom",
  "brush", "linkdata", "inspect", "openvar", "open", "edit", "type", "more", "page_screen_output",
  "format", "figure", "gcf", "gca", "close", "clf", "cla", "hold", "axis", "grid", "shg",
];
const riskySet = new Set(RISKY);
const riskyInUnimpl = unimpl.filter((r) => riskySet.has(r.name));

// 只在未实现名单里、且是 shell/进程/文件/对话框类的名字（供分批口径写进报告）
console.log(
  JSON.stringify(
    {
      total_rows: rows.length,
      unimplemented: unimpl.length,
      non_identifier_names: weird.map((r) => r.name),
      dotted_names: dotted.map((r) => r.name),
      risky_in_unimpl: riskyInUnimpl.map((r) => r.name),
      risky_overlap_count: riskyInUnimpl.length,
      categories_in_unimpl: Object.entries(
        unimpl.reduce((a, r) => ((a[r.category] = (a[r.category] || 0) + 1), a), {})
      ).sort((x, y) => y[1] - x[1]),
      sample_names: unimpl.slice(0, 30).map((r) => r.name),
    },
    null,
    2
  )
);
