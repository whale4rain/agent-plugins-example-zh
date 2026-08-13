# 组合案例：Go 后端调试（OOM / 性能）

本案例演示如何用一个 Skill + 两个 MCP，把一句「这个 Go 服务 OOM 了」推进到「根因 + 修复 + 测试」。

## ① 解决什么问题

Go 服务出现 OOM、内存泄漏、性能劣化时，从症状出发，采集并分析性能数据、定位引入问题的提交，最终产出可落地的根因、修复与验证方案。

## ② 为什么需要 Skill

- **Skill**：[`go-performance-debug`](../../skills/go-performance-debug/SKILL.md)
- **负责**：OOM 诊断工作流、pprof 分析方法、根因判断标准、修复与验证模板。
- 没有 Skill 时，Agent 面对一堆 profile 数据不知道该「按什么顺序、用什么标准」判断；Skill 提供了这条推理路径。

## ③ 为什么需要 MCP

| MCP | 提供什么 | 为什么需要 |
| --- | --- | --- |
| `filesystem` | 读仓库源码、读采集到的 profile 文本 | 定位分配点 / 泄漏点所在的代码 |
| `github` | 查文件 / 目录的 commit 历史 | 定位「哪个提交引入 / 放大」了问题，把内存增长时间线对齐到代码变更 |

## ④ Skill 和 MCP 如何协作

```text
用户：「这个 Go 服务 OOM 了，帮我分析」
        ↓
go-performance-debug Skill（工作流 + 判断标准）
        ↓
 ┌──────┴──────┐
 ↓             ↓
filesystem    github
 ↓             ↓
代码 + profile  commit 历史
 └──────┬──────┘
        ↓
Agent 推理 → 根因 + 修复方案 + 测试方案
```

- **Skill 决定怎么做**：先采 heap/goroutine profile → 找 top 函数 → 读源码 → 查历史。
- **MCP 决定能访问什么**：`filesystem` 供代码与 profile，`github` 供历史。
- **Agent 居中调度**：按 Skill 的步骤，调用 MCP 拿数据，再按 Skill 的标准推理。

## 前置依赖

- Go 工具链（运行 `scripts/collect-go-profile.sh` 用 `go tool pprof`）。
- 目标 Go 服务暴露了 pprof 端点（或已有 profile 文件）。
- Node.js（`filesystem` / `github` MCP 通过 `npx` 运行）。
- （可选）`github` MCP 认证 token，见 [`docs/mcp.md`](../../docs/mcp.md)。

## 使用步骤

1. **加载** Skill `go-performance-debug`，并连接 `filesystem` 与 `github` 两个 MCP。
2. **准备数据**：确认目标服务 pprof 端点可达，或准备好 profile 文件。
3. **向 Agent 提出**：

   ```text
   这个 Go 服务 OOM 了，帮我分析。
   服务地址（pprof）：http://localhost:6060/debug/pprof
   仓库路径：/path/to/repo
   ```

4. Agent 按 Skill 流程执行：采集 → 分析 → 读码 → 查史 → 输出报告。

## 输入示例

```text
现象：服务在压测 30 分钟后内存持续增长，最终被 OOM killer 杀掉。
环境：Go 1.22，K8s 容器 limit 512Mi。
pprof：http://localhost:6060/debug/pprof
```

## 预期输出（节选）

```text
## Go 服务 OOM / 性能诊断报告

### 现象与时间线
压测 30 分钟后内存单调上升，GC 后不回落，最终超过 512Mi 被杀。

### 证据
- heap profile top：example.com/cache.fill 的 flat 占 42%，cum 占 71%。
- goroutine 数量稳定（无泄漏信号）。
- commit 历史：3 天前 a1b2c3d 为缓存加了「无 TTL 的全局 map」。

### 根因
cache.fill 把每个请求的结果写入无界 map，且无过期/淘汰策略，
长期运行内存只增不减 → 触发 OOM。

### 修复方案
- [ ] 给缓存加容量上限 + TTL / LRU 淘汰
  （代码片段：引入带 TTL 的缓存实现）

### 测试 / 验证方案
- 压测 1 小时，观察内存曲线平稳。
- go test -bench -benchmem 对比缓存命中与分配。
```

## 权限与安全

- `filesystem` MCP 只授权 `${PLUGIN_ROOT}`（本仓库），若需读目标仓库，把目标路径显式加入授权。
- 只做**只读**分析，不修改运行中的服务；修复需用户确认后落地。
- 采集 profile 需服务已暴露端点；生产端点应内网 / 认证保护。
- 不可信仓库只做静态阅读，不执行其构建 / 脚本。

> 完整流程见 Skill 的 [`diagnostic-workflow.md`](../../skills/go-performance-debug/references/diagnostic-workflow.md)。
