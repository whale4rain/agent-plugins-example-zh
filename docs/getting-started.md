# 快速开始

本文帮助你从一个空目录开始，理解并运行本仓库中的 Agent Plugin 实践内容。

## 1. 先建立心智模型

一个 **Agent Plugin** 是「一个目录 + 一个 `plugin.json`」，用来把可复用的 Agent 扩展打包分发。Agent Plugins v1 只定义了两种**可移植组件**：

- **Skill**：位于 `skills/<name>/SKILL.md`，指导 Agent 怎么做（workflow、领域知识、约束）。
- **MCP server**：位于根目录 `mcp.json`，提供 Agent 能访问的外部能力（数据、工具、API）。

除此之外的 `hooks`、`agents`、`commands` 等都不是 v1 的可移植组件，只能放进客户端扩展（`extensions` / 反向域名目录）。

> 心智模型一句话：**Skill 是大脑，MCP 是手脚，Plugin 是装它们的盒子。**

## 2. 前置条件

| 依赖 | 用途 | 是否必需 |
| --- | --- | --- |
| 支持 Agent Plugins v1 的客户端 | 加载 plugin | 必需 |
| [Node.js](https://nodejs.org/) + `npx` | 运行 MCP server | 仅当使用 MCP 时 |
| GitHub Personal Access Token | `github` MCP 认证 | 可选（不配则未认证、限流） |

## 3. 获取仓库

```bash
git clone https://github.com/whale4rain/agent-plugins-example-zh.git
cd agent-plugins-example-zh
```

## 4. 作为一个 Plugin 加载

本仓库的根目录就是一个合法 Plugin。确认两个关键文件：

```bash
cat plugin.json   # 封闭 manifest，只有规范允许的字段
cat mcp.json      # 3 个社区标准 MCP server
```

把仓库目录交给支持 Agent Plugins v1 的客户端即可加载。加载时客户端会：

1. 解析 `plugin.json`，校验 `$schema` 与 `name`。
2. 发现 `skills/` 下的每个立即子目录中的 `SKILL.md`。
3. 读取 `mcp.json`，按 `type` 连接每个 MCP server。
4. 对 stdio 类型的 server，注入 `PLUGIN_ROOT` / `PLUGIN_DATA` 环境变量，并展开 `${PLUGIN_ROOT}` / `${PLUGIN_DATA}` 占位符。

## 5. 单独使用一个 Skill

Skill 是纯 Markdown + 可选 `references/`、`scripts/`，**不依赖 MCP 也能用**。以 `go-code-review` 为例：

1. 打开 [`skills/go-code-review/SKILL.md`](../skills/go-code-review/SKILL.md)，理解它的工作流。
2. 把它交给一个能读取 Skill 的 Agent（或手动按其步骤执行）。
3. 遇到需要领域知识时，阅读 `references/` 下的对应文件。

各 Skill 的能力与入口见 [`skills.md`](skills.md)。

## 6. 配置 MCP

`mcp.json` 中已经声明了 3 个社区标准 MCP server，且**不含任何 secret**。这是规范要求的：secret 由客户端管理，不能写进 `mcp.json`（`env`、`headers` 都是可见的包数据，不是秘密存储机制）。

`github` server 需要认证才能获得更高的 API 限额。做法是：**在客户端侧**为 `github` MCP 注入 `GITHUB_PERSONAL_ACCESS_TOKEN` 环境变量（具体方式取决于你的客户端），而不是改 `mcp.json`。

```bash
# 验证 server 能被 npx 正常拉起（以 filesystem 为例）
npx -y @modelcontextprotocol/server-filesystem "$(pwd)"
```

更多细节见 [`mcp.md`](mcp.md)。

## 7. 运行一个组合案例

组合案例 = 一个 Skill + 一个或多个 MCP，串成完整工作流。以 [Go 后端调试](../examples/go-backend-debugging/README.md) 为例：

1. 加载 Skill `go-performance-debug`。
2. 连接 `filesystem`（读代码与 profile）与 `github`（读 commit 历史）。
3. 向 Agent 提出：*「这个 Go 服务 OOM 了，帮我分析」*。
4. Agent 按 Skill 的工作流，调用 MCP 获取数据，产出「根因 + 修复方案 + 测试方案」。

三个组合案例见 [`examples/`](../examples/) 与 [`skill-and-mcp.md`](skill-and-mcp.md)。

## 8. 权限与安全速览

- `filesystem` MCP 只授权 `${PLUGIN_ROOT}`（本仓库目录），遵循最小权限。
- 所有 secret 由客户端注入，不落盘到仓库。
- 抓取外部内容（`fetch` MCP、中文文档）需注意合规性，见 [`security.md`](security.md)。

## 9. 下一步

- 想深入 Skill 写法 → [`skills.md`](skills.md)。
- 想深入 MCP 配置 → [`mcp.md`](mcp.md)。
- 想理解两者协作 → [`skill-and-mcp.md`](skill-and-mcp.md)。
- 想贡献内容 → [`contribution.md`](contribution.md)。
