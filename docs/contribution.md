# 贡献指南

欢迎贡献高质量 Skill、MCP 配置或组合案例。本项目的核心理念是**少而精、可运行、可解释、可复用**——5 个真正优秀的示例，胜过 50 个简单 Skill。

## 1. 可以贡献什么

- 一个真实开发场景的 **Skill**（优先中文开发者真实会遇到的问题）。
- 一个有实际意义的 **MCP 配置**（说明「Agent 为什么需要它」）。
- 一个 **Skill + MCP 组合案例**（这是项目最欢迎的内容）。
- 对现有示例的改进、纠错或文档补充。

## 2. 每个 Example 必须先回答四个问题

提交前，在对应 README / SKILL.md 中写清：

1. **解决什么问题？** —— 真实使用场景。
2. **为什么需要 Skill？** —— 它负责 workflow / reasoning / 领域知识 / 约束。
3. **为什么需要 MCP？** —— 它提供什么外部能力。
4. **Skill 和 MCP 如何协作？** —— 数据流与分工。

## 3. 质量要求

一个合格的 Example 应尽可能满足：

- ✅ 可以实际运行（或明确标记不可运行，见下）。
- ✅ 有完整 README，含使用场景、输入示例、预期输出。
- ✅ 有安装 / 配置说明、依赖说明、权限要求说明、安全注意事项。
- ✅ 有必要的环境变量 / 配置说明。
- ✅ 不依赖作者本地环境（无绝对路径、私有 API、个人环境依赖）。

如果无法完整运行，**必须**明确标记：

```text
Experimental      # 实验性，可能不完整
Reference Only    # 仅作参考，不保证可运行
```

**不要**把未经验证的内容伪装成 production-ready。

## 4. 工程化要求

### 可移植性

- 尽量不用本机绝对路径、私有 API、作者个人环境依赖。
- 路径用 `${PLUGIN_ROOT}` / `${PLUGIN_DATA}` 或 `./` 插件相对路径。

### 可维护性

- Skill 模块化，职责清晰。
- 避免巨型 Prompt，必要时拆 `references/`、提供 `scripts/`。

### 安全性

- 不写入 secret / token / API key。
- 最小化文件系统与 MCP 工具权限。
- 注意外部数据注入与 Prompt Injection。
- 见 [`security.md`](security.md)。

### 可观测性

- 对复杂 workflow，考虑说明 tool invocation / MCP call / 错误处理 / 执行轨迹。

## 5. 目录规范

- Skill 放在 `skills/<name>/`，`name` 与目录名一致，符合 Agent Skills 命名规则。
- MCP 配置追加到根 `mcp.json`，保持 `$schema` 版本与 `plugin.json` 一致。
- 组合案例放在 `examples/<name>/`，配 README。
- 文档放在 `docs/`。

## 6. 提交示例模板

```text
feat(skill): 新增 <skill-name>

- 解决的问题
- Skill / MCP 职责划分
- 四问回答
- 运行验证结果（或 Experimental / Reference Only 标记）
```

感谢你的贡献！请确保遵守上游规范的语义，且本项目为独立非官方实践内容。
