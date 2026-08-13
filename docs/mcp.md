# 理解 MCP

MCP（Model Context Protocol）server 是 Agent Plugin 里「提供 Agent **能访问什么**」的组件：数据、工具、API、仓库、数据库、运行时信息。它负责触达外部世界，而不是定义思考方式。

## 1. MCP 在 Agent Plugins 里的位置

Agent Plugins 用一个根目录的 `mcp.json` 声明 MCP server，且**不放在** `plugin.json` 里（`plugin.json` 的 schema 是封闭的）。`mcp.json` 结构：

```json
{
  "$schema": "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json",
  "mcpServers": {
    "<server-name>": { "type": "...", "...": "..." }
  }
}
```

## 2. 三种 transport

每个 server 必须声明 `type`，且只能是三种之一：

| type | 用途 | 关键字段 |
| --- | --- | --- |
| `stdio` | 本地启动一个子进程 | `command`、`args`、`env`、`cwd` |
| `streamable-http` | 连接远程 HTTP 端点 | `url`、`headers` |
| `sse` | 旧版 HTTP+SSE 传输（已废弃，可选支持） | `url`、`headers` |

本仓库全部使用 `stdio`，通过 `npx` 启动本地社区 server：

```json
{
  "type": "stdio",
  "command": "npx",
  "args": ["-y", "@modelcontextprotocol/server-github"]
}
```

> `command` 必须是**单个可执行 token**（裸命令名或 `./` 开头的插件相对路径），不能是 shell 命令字符串。这里 `npx` 是裸命令名，`args` 单独传参。

## 3. 占位符：`${PLUGIN_ROOT}` 与 `${PLUGIN_DATA}`

规范只允许展开这两个占位符，且只作用于 stdio server 的 `args`、`env`、`cwd`：

- `${PLUGIN_ROOT}`：插件根目录的绝对路径，指向**打包进仓库的只读资源**。
- `${PLUGIN_DATA}`：客户端管理的、持久化可写目录，指向**运行期状态**（依赖、缓存、生成物）。

本仓库用 `${PLUGIN_ROOT}` 让 `filesystem` server 只授权访问仓库自身目录：

```json
{
  "type": "stdio",
  "command": "npx",
  "args": ["-y", "@modelcontextprotocol/server-filesystem", "${PLUGIN_ROOT}"],
  "cwd": "${PLUGIN_ROOT}"
}
```

## 4. Secret 管理：为什么 token 不写进 `mcp.json`

这是本项目刻意示范的一个**反模式纠正**：

- 规范明确：`env` 与 `headers` 是**可见的包数据**，不是秘密存储机制，**禁止**在其中嵌入凭据。
- 因此 `mcp.json` 里**没有** `GITHUB_PERSONAL_ACCESS_TOKEN`。

正确做法：**secret 由客户端管理**（在客户端侧注入环境变量 / 走客户端的授权流程）。认证失败只是该 server 的连接失败，不是无效配置。这既符合规范，也避免把 token 提交进 git 历史。

## 5. 本仓库的 3 个 MCP

| MCP | 提供的能力 | 组合案例用途 |
| --- | --- | --- |
| `github` | 读 Issue / PR / Commit / 代码检索 | Issue 分析、定位引入问题的提交 |
| `filesystem` | 读 / 写仓库内文件 | 读代码、读 profile、写分析结果 |
| `fetch` | 抓取远程网页 / 文档 | 中文技术文档研读 |

它们都是 `@modelcontextprotocol/*` 社区标准 server，通过 `npx -y` 运行，**不依赖作者本地环境**。

## 6. 如何替换 / 新增一个 MCP

1. 在 `mcp.json` 的 `mcpServers` 下新增一条，声明 `type` 与必要字段。
2. 确认 `$schema` 与 `plugin.json` 的版本一致（都是 v1.0.0）。
3. 若需要可写状态，用 `${PLUGIN_DATA}`；若只读打包资源，用 `${PLUGIN_ROOT}`。
4. 不要写入任何 secret。
5. 用 `npx -y <package>` 手动验证 server 能被拉起。

> MCP 的线协议与生命周期语义以 [Model Context Protocol specification](https://modelcontextprotocol.io/specification) 为准；Agent Plugins 只定义 `mcp.json` 的配置格式与发现规则。
