// 最小 MCP（Model Context Protocol）stdio 服务器框架。
// 传输：stdin/stdout 上的 NDJSON（MCP stdio transport）；无第三方依赖。
import { createInterface } from "node:readline";

export const PROTOCOL_VERSION = "2024-11-05";

function send(msg) {
  process.stdout.write(JSON.stringify(msg) + "\n");
}

function ok(id, result) {
  send({ jsonrpc: "2.0", id, result });
}

function fail(id, code, message) {
  send({ jsonrpc: "2.0", id, error: { code, message } });
}

/**
 * @param {object} opts
 * @param {string} opts.name        服务名（出现在 serverInfo）
 * @param {string} opts.version     版本
 * @param {string} [opts.instructions] 给 agent 的使用说明
 * @param {Array<{name:string,title?:string,description:string,inputSchema:object,handler:(args:object)=>any}>} opts.tools
 */
export function serve({ name, version, instructions, tools }) {
  const byName = new Map(tools.map((t) => [t.name, t]));

  const rl = createInterface({ input: process.stdin, terminal: false });
  process.stderr.write(`[${name}] MCP server ready (stdio)\n`);

  rl.on("line", async (line) => {
    const text = line.trim();
    if (!text) return;
    let msg;
    try {
      msg = JSON.parse(text);
    } catch {
      fail(null, -32700, "parse error");
      return;
    }
    const { id, method, params } = msg;

    // 通知（无 id）不需要回复
    if (id === undefined || id === null) return;

    try {
      switch (method) {
        case "initialize":
          ok(id, {
            protocolVersion: PROTOCOL_VERSION,
            capabilities: { tools: { listChanged: false } },
            serverInfo: { name, version },
            instructions,
          });
          return;
        case "ping":
          ok(id, {});
          return;
        case "tools/list":
          ok(id, {
            tools: tools.map(({ name: n, title, description, inputSchema }) => ({
              name: n,
              title: title || n,
              description,
              inputSchema,
            })),
          });
          return;
        case "tools/call": {
          const toolName = params?.name;
          const tool = byName.get(toolName);
          if (!tool) {
            fail(id, -32602, `unknown tool: ${toolName}`);
            return;
          }
          const args = params?.arguments || {};
          try {
            const result = await tool.handler(args);
            ok(id, {
              content: [
                {
                  type: "text",
                  text: typeof result === "string" ? result : JSON.stringify(result, null, 2),
                },
              ],
            });
          } catch (err) {
            // 工具级错误：按 MCP 约定仍返回 result，但标记 isError
            ok(id, {
              content: [{ type: "text", text: `ERROR: ${err?.message || String(err)}` }],
              isError: true,
            });
          }
          return;
        }
        default:
          fail(id, -32601, `method not found: ${method}`);
      }
    } catch (err) {
      fail(id, -32603, `internal error: ${err?.message || String(err)}`);
    }
  });
}
