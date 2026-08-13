# 诊断工作流（结合 MCP）

本 Skill 是「大脑」，真正的外部数据来自 MCP。下面说明分工。

## 职责划分

| 角色 | 做什么 |
| --- | --- |
| Skill（本目录） | 定义诊断流程、分析标准、修复与验证模板 |
| `filesystem` MCP | 读仓库源码、读采集到的 profile 文本 |
| `github` MCP | 查文件 / 目录的 commit 历史、关联 PR |

## 端到端流程

```text
用户：「这个 Go 服务 OOM 了，帮我分析」
        ↓
Skill: 阶段 1 收集证据（症状 / 时间线）
        ↓
Skill: 阶段 2 采集 profile
        └── scripts/collect-go-profile.sh → pprof-out/*.txt
        ↓
Skill: 阶段 3 分析 profile（找 top 函数 / 泄漏信号）
        ↓
 ┌──────┴──────┐
 ↓             ↓
filesystem    github
 ↓             ↓
读 top 函数源码  查 commit 历史
 └──────┬──────┘
        ↓
Skill: 阶段 4 定位根因（证据链）
        ↓
Skill: 阶段 5/6 修复 + 测试方案
        ↓
输出报告
```

## MCP 调用示例（示意）

1. **读源码**（`filesystem`）：
   - 用 `filesystem` 打开 top 函数所在文件，定位分配点与持有路径。

2. **查历史**（`github`）：
   - 对该文件做 commit 历史查询，确认内存增长时间线对应的提交。
   - 查看该提交的 diff，判断是否引入了无界缓存 / 泄漏 / 大对象加载。

## 关键判断

- 如果 `goroutine` 数量异常增长 + 大量 goroutine 卡在 `select`：优先怀疑**缺退出信号**。
- 如果 `heap` top 集中在某个「只增不减」的 map/slice：优先怀疑**无界缓存**。
- 如果 commit 历史显示近期改了缓存 / 连接池 / 加载逻辑：把时间线对齐，形成证据链。

## 输出要求

诊断结论必须给出**证据链**，而不是孤立结论：

```text
现象 → profile 证据 → 源码位置 → 引入提交 → 根因 → 修复 → 验证
```
