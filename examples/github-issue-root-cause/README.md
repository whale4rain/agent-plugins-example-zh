# 组合案例：GitHub Issue 根因分析

本案例演示如何用一个 Skill + 两个 MCP，把一条模糊的 bug Issue，推进到「根因 + 修复 + 测试」。

## ① 解决什么问题

收到一条 GitHub Issue（可能是中文或英文，信息不完整），需要定位根因并给出可落地的修复与测试方案。

## ② 为什么需要 Skill

- **Skill**：[`github-issue-analysis`](../../skills/github-issue-analysis/SKILL.md)
- **负责**：七步分析工作流（理解 → 复现 → 定位 → 根因 → 修复 → 测试）、根因判断方法、报告模板。
- 没有 Skill 时，Agent 容易被 Issue 描述带偏，或直接跳到「猜一个修复」；Skill 强制走完「证据链」流程。

## ③ 为什么需要 MCP

| MCP | 提供什么 | 为什么需要 |
| --- | --- | --- |
| `github` | 读 Issue 全文、评论、关联 PR / Commit | 还原问题上下文，定位「谁最近改过这里」 |
| `filesystem` | 读本地 checkout 的代码 | 从报错栈 / 日志精确定位到文件与行 |

## ④ Skill 和 MCP 如何协作

```text
Issue → 问题理解 → 复现条件 → 代码定位 → 根因 → 修复 → 测试
              ↓                         ↓
           github MCP               filesystem MCP
        （Issue/PR/Commit）         （读代码定位）
```

- **Skill 决定怎么做**：按七步走，且每一步要求「证据」。
- **MCP 决定能访问什么**：`github` 提供 Issue 与历史，`filesystem` 提供本地代码。
- **Agent 居中调度**：按 Skill 流程调用 MCP，形成「现象 → 代码 → 历史」的证据链。

## 前置依赖

- 目标 Issue 所在的仓库（`github` MCP 可访问）。
- （可选）本地 checkout 的目标仓库，供 `filesystem` 精确定位。
- Node.js（MCP 通过 `npx` 运行）；`github` MCP 认证见 [`docs/mcp.md`](../../docs/mcp.md)。

## 使用步骤

1. **加载** Skill `github-issue-analysis`，连接 `github` 与 `filesystem` 两个 MCP。
2. **向 Agent 提出**：

   ```text
   帮我分析这个 Issue：<issue URL>
   本地仓库路径：/path/to/repo
   ```

3. Agent 按七步流程产出根因分析报告。

## 输入示例

```text
Issue: https://github.com/example/project/issues/1234
标题: 并发请求时偶发 504，日志显示连接池耗尽
本地仓库: /path/to/project
```

## 预期输出（节选）

```text
## Issue 根因分析报告

### 问题陈述
并发请求下偶发 504；期望稳定返回，实际连接池耗尽导致超时。

### 复现条件
- 并发数 > 100 时偶发（时序相关，需 -race / 压测验证）。

### 代码定位
- db/client.go:88 错误路径提前 return，未关闭 rows。

### 根因
- 直接原因：连接未归还，连接池耗尽。
- 根本原因：错误路径缺少 defer rows.Close()，且无 linter 拦截。

### 修复方案
- [ ] 在取得 rows 后立即 defer rows.Close()（代码片段）。

### 测试方案
- 压测并发 100+，观察连接数回落。
- 单测覆盖错误路径的资源释放。
```

## 权限与安全

- 只读分析 Issue 与代码，不写评论、不改代码（除非用户要求）。
- `github` MCP 使用最小权限（只读 Issue / PR / Commit）。
- 不可信仓库只静态阅读，不执行其脚本 / 构建。

> 根因方法见 [`root-cause-template.md`](../../skills/github-issue-analysis/references/root-cause-template.md)。
