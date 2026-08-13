# Changelog

本文件记录本项目的变更历史。版本遵循 [Semantic Versioning](https://semver.org/)。

## [0.1.0] - 2026-08-14

第一阶段发布：完整骨架 + 4 个 Skill + 3 个社区 MCP + 3 个组合案例。

### Added

- 根 `plugin.json`（Agent Plugins v1.0.0 封闭 schema）与 `mcp.json`（3 个社区标准 MCP server）。
- 4 个 Skill：
  - `go-code-review` — Go 后端代码审查。
  - `go-performance-debug` — Go 服务性能 / OOM 调试。
  - `github-issue-analysis` — GitHub Issue 根因分析。
  - `zh-doc-analysis` — 中文技术文档分析。
- 3 个组合案例（Skill + MCP → workflow）：
  - `go-backend-debugging`
  - `github-issue-root-cause`
  - `zh-doc-research`
- `docs/` 六篇文档：getting-started / skills / mcp / skill-and-mcp / security / contribution。
- `NOTICE` 与 `LICENSE`（Apache-2.0，含 upstream attribution）。
