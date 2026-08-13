# Skill 与 MCP 的协作

Skill 和 MCP 单独看都很清楚，真正的难点在于**如何把它们组合成一个完整、可复用、可维护的 Agent Workflow**。这正是本项目的核心竞争力所在。

## 1. 职责边界

一句话记住：

> **Skill 是大脑，MCP 是手脚。Skill 决定怎么做，MCP 决定能访问什么。**

```text
Agent
 ├── Skill：指导 Agent 怎么做（workflow / 领域知识 / 约束）
 └── MCP：提供 Agent 能访问什么（数据 / 工具 / API / 仓库 / 运行时）
```

错误的做法是把两者职责混杂：

- ❌ 把「调用哪个 MCP 工具、怎么解析返回」硬编码成 Skill 里的固定步骤，导致换个 MCP 就得重写 Skill。
- ❌ 把工作流（先做什么、后做什么、怎么判断）塞进 MCP 的能力描述里。

正确的做法是：**Skill 描述工作流与判断标准，MCP 提供所需的数据来源；Agent 在两者之间充当调度者。**

## 2. 四问框架

每设计一个「Skill + MCP」组合，先回答四个问题：

1. **解决什么问题？** —— 真实使用场景。
2. **为什么需要 Skill？** —— 它负责 workflow / reasoning / 领域知识 / 约束。
3. **为什么需要 MCP？** —— 它提供什么外部能力（数据 / 工具 / API / 仓库 / 数据库 / 运行时）。
4. **Skill 和 MCP 如何协作？** —— 画出数据流与分工。

本仓库三个组合案例都遵循这个框架，见各自 README。

## 3. 组合模式

典型的组合是「一个 Skill + 一个或多个 MCP」，Skill 在关键节点声明「需要哪类数据」，MCP 负责提供：

```text
用户需求
   ↓
Skill 工作流（阶段 1 → 阶段 2 → 阶段 3）
   │         ↓           ↓
   │      MCP A       MCP B
   │    （读仓库）   （读历史）
   ↓         ↓           ↓
   └──── 汇总数据 → Agent 推理 → 结论
```

一个 Skill 可以独立存在（无需 MCP），也可以被多个组合复用；一个 MCP 也可以服务多个 Skill。

## 4. 三个组合案例解析

### 案例一：Go 后端调试（OOM）

```text
用户：「这个 Go 服务 OOM 了，帮我分析」
        ↓
go-performance-debug Skill
        ↓
 ┌──────┴──────┐
 ↓             ↓
filesystem    github
 ↓             ↓
代码 + profile  commit 历史
 └──────┬──────┘
        ↓
Agent 分析 → 根因 + 修复方案 + 测试方案
```

- **Skill 负责**：OOM 诊断工作流、pprof 分析方法、根因判断标准、修复与验证步骤。
- **MCP 负责**：`filesystem` 读代码与 profile 文件，`github` 读 commit 历史定位「引入问题的提交」。
- **协作**：Skill 告诉 Agent「先看 heap profile 找到内存增长点，再查 commit 历史定位谁改的」，Agent 用两个 MCP 拿到数据后按标准推理。

### 案例二：GitHub Issue 根因分析

```text
Issue → 问题理解 → 复现条件 → 代码定位 → 根因 → 修复 → 测试
              ↓                         ↓
           github MCP               filesystem MCP
```

- **Skill 负责**：七步分析工作流、根因判断与修复/测试方案模板。
- **MCP 负责**：`github` 读 Issue 上下文与关联 PR/Commit，`filesystem` 读本地代码定位。
- **协作**：Skill 定义「从现象到根因」的推理路径，MCP 提供每一步需要的原料。

### 案例三：中文文档研读

```text
技术文档 → 架构理解 → 核心 API → 依赖关系 → 使用方式 → 潜在问题
                ↓                          ↓
             fetch MCP                 filesystem MCP
```

- **Skill 负责**：文档分析框架、API 抽取方法、潜在问题检查清单。
- **MCP 负责**：`fetch` 抓取远程文档，`filesystem` 读本地文档/代码。
- **协作**：Skill 规定「读文档要抽什么、怎么评估」，MCP 提供文档内容本身。

## 5. 常见反模式

| 反模式 | 问题 | 正确做法 |
| --- | --- | --- |
| 把 MCP 调用写死进 Skill | 换 MCP 就要改 Skill | Skill 只描述「需要哪类数据」 |
| 把 workflow 塞进 MCP | MCP 变成「会思考的工具」 | MCP 只提供能力，不定义流程 |
| Skill 与 MCP 职责混杂 | 不可维护、不可复用 | 严守「大脑 / 手脚」边界 |
| 只堆 Skill 或只堆 MCP | 没有真实 workflow | 用组合案例串起来 |

> 项目成功的标志不是「我会写 Skill」，而是「我能把 Skill、MCP 和真实开发工作流组合成可复用、可运行、可维护的 Agent 能力」。
