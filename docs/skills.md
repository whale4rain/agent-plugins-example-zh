# 理解 Skill

Skill 是 Agent Plugin 里「指导 Agent **怎么做**」的组件。它的职责是提供 workflow、reasoning guidance、领域知识、指令与约束——而不是直接访问外部世界。

## 1. Skill 的目录结构

在 Agent Plugins v1 中，每个 Skill 是 `skills/` 下的一个**立即子目录**（不再递归），其中必须包含一个名为 `SKILL.md` 的文件：

```text
skills/
└── go-code-review/
    ├── SKILL.md          # 入口：frontmatter + 工作流
    ├── references/       # 领域知识，按需拆分，避免巨型 prompt
    │   ├── goroutine-and-channel.md
    │   └── ...
    └── scripts/          # 可选：可执行的辅助脚本
```

- `SKILL.md`：被客户端发现的最小单位，承载工作流与引用指针。
- `references/`：把领域知识拆出去，让 `SKILL.md` 保持简短、可维护。
- `scripts/`：需要确定性逻辑（采集、转换、校验）时用脚本，而不是让模型猜测。

## 2. SKILL.md 的 frontmatter

本仓库遵循 Agent Skills 规范，`SKILL.md` 以 YAML frontmatter 开头：

```yaml
---
name: go-code-review          # 与目录名一致
description: ...              # 描述「何时使用」，帮助 Agent 正确触发
license: Apache-2.0
metadata:
  version: "0.1.0"
---
```

`description` 不是摆设——它决定了 Skill 能否在正确场景被调用。好的 `description` 要写清**触发条件**（「Use when ...」），而不是泛泛而谈。

## 3. 什么是好的 Skill Engineering

一个高质量的 Skill 不是「一段很长的 Prompt」，而是结构化的能力单元：

| 特征 | 好 | 差 |
| --- | --- | --- |
| 结构 | 分阶段工作流，每阶段有明确产出 | 一整段巨型 Prompt |
| 职责 | 单一职责，边界清晰 | 什么都想干 |
| 知识组织 | 领域知识拆进 `references/` | 全部塞进 `SKILL.md` |
| 确定性逻辑 | 交给 `scripts/` | 让模型「凭空」执行 |
| 约束 | 明确「不做什么」与安全边界 | 只说不做什么或完全不说 |

本仓库刻意**不做** Hello World / Calculator / Weather 这类 Skill，而是选择真实开发工作流（Go 代码审查、Issue 分析、文档研读、性能调试）。

## 4. 本仓库的 4 个 Skill

| Skill | 解决的问题 | 入口 |
| --- | --- | --- |
| `go-code-review` | Go 后端代码审查，覆盖并发、错误处理、内存、SQL、Redis、可观测性 | [`../skills/go-code-review/SKILL.md`](../skills/go-code-review/SKILL.md) |
| `go-performance-debug` | Go 服务 OOM / 性能问题定位 | [`../skills/go-performance-debug/SKILL.md`](../skills/go-performance-debug/SKILL.md) |
| `github-issue-analysis` | 从 Issue 到根因、修复、测试方案 | [`../skills/github-issue-analysis/SKILL.md`](../skills/github-issue-analysis/SKILL.md) |
| `zh-doc-analysis` | 中文技术文档的架构、API、依赖、用法分析 | [`../skills/zh-doc-analysis/SKILL.md`](../skills/zh-doc-analysis/SKILL.md) |

## 5. 如何改造一个 Skill

以 `go-code-review` 为例，典型改造路径：

1. 复制 `skills/go-code-review/` 到你自己的 plugin。
2. 修改 `SKILL.md` 的 `name`（保持与目录名一致）和 `description`。
3. 增删 `references/` 里的领域知识文件，并在 `SKILL.md` 中同步引用。
4. 若需要确定性逻辑（如格式化、采集），放到 `scripts/` 并在工作流中说明调用方式。
5. 校验：`name` 合法、目录与 `name` 一致、`SKILL.md` 能被正常解析。

> Skill 的格式规范以 [Agent Skills specification](https://agentskills.io/specification) 为准；Agent Plugins 只定义它**如何被发现**（`skills/` 下的 `SKILL.md`）。
