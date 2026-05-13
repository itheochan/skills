---
name: git-commit-message
description: Use when generating git commit messages, when asked to format commit output, or when writing commit logs for git operations. Triggers when user requests structured commit messages with type/scope/body format.
---

# Git Commit Message Generation

## Overview

Generate structured git commit messages following the Conventional Commits format, with Chinese subject line and bullet-point body. Output only the final message — no explanations, no alternatives.

## Format

```
<type>(<scope>): <subject>

- <change description 1>
- <change description 2>
```

### Type (auto-select by semantics)

| Type | When |
|------|------|
| `feat` | 新功能 |
| `fix` | 缺陷修复 |
| `refactor` | 重构（不改外部行为） |
| `perf` | 性能优化 |
| `test` | 测试相关 |
| `docs` | 文档 |
| `style` | 代码格式调整 |
| `chore` | 修改项目配置 |
| `build/ci` | 构建系统/CI 配置等 |

### Scope

从核心变更模块提取，全小写，不要臆造。

### Subject

- 简体中文
- 简洁明确，避免空话
- **不超过 60 个字符**

### Body

- 空行分隔
- 要点列表（每行以 `-` 开头）
- 覆盖关键改动与影响
- 多组改动时，正文优先输出"本次最核心改动"的单条消息

## Rules

1. **Output only the commit message.** No explanations, no alternatives, no "here is your commit message".
2. **Group multiple independent changes** into a single coherent message.
3. Prefer presenting the most core change in the subject line.
4. Do not fabricate scopes — extract from actual changed modules.

## Example

Good:
```
fix(auth): 修复管理端 API 令牌验证缺失

- 在 /api/admin/* 路由中添加 JWT 验证中间件
- 实现刷新令牌轮转机制
- 重构认证中间件以集成新验证器
- 添加令牌过期检查工具函数
- 更新 jsonwebtoken 依赖至最新版本
```

Bad:
```
fix: add refresh token rotation and fix admin endpoint validation

- Added refresh token rotation
- Fixed validation
```

## Red Flags

- **English subject**: STOP. Rewrite in simplified Chinese. Subject must not be English.
- **No scope**: STOP. Add `(scope)` after type. Extract from actual modules.
- **Subject > 60 chars**: STOP. Shorten it. Cut filler words, keep core meaning.
- **Multiple messages offered**: STOP. Output exactly one commit message.
- **"Here is" / "I suggest" / "Option"**: STOP. No preface. Output the message directly.

## Rationalization Table

| Excuse | Reality |
|--------|---------|
| "English is clearer for this change" | Subject must be simplified Chinese per specification |
| "The scope is obvious from context" | Always write scope explicitly in `<type>(<scope>)` format |
| "I'll provide options and let them choose" | Output exactly one message. No alternatives. |
| "Let me explain why I chose this type" | No explanation. Output only the message. |
| "This doesn't fit any scope" | Scope is extracted from changed module paths. Always find one. |
| "The subject needs more context" | Keep under 60 chars. Details go in the body. |

## Common Mistakes

- **Missing scope**: Always include `<scope>` in parentheses after type
- **English subject**: Subject must be simplified Chinese (正文中英文备注可接受)
- **Over 60 chars in subject**: Keep subject concise, under 60 characters
- **Explaining the output**: Do not preface or follow the commit message with explanations
- **Empty body**: Always include bullet-point body for non-trivial changes
- **Wrong type**: Match type to change semantics. `fix` for bugs, not `refactor`. `feat` for new functionality.
