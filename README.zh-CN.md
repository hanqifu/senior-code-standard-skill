# senior-code-standard-skill（高级程序员代码标准）

> 让 AI 敲定的前端 / Web / 小程序代码逻辑达到高级程序员水平：**纪律层**保证"代码形状专业"（复用 / 状态 / 边界），**系统层**保证"代码能活"（防认知断崖 / 过度工程化 / 并发炸弹 / 依赖幻觉 / 测试造假 / 技能萎缩）。零依赖、纯 Markdown，可装到 17 个 agent 平台。

🌐 **语言切换：** [English](./README.md) | [简体中文](./README.zh-CN.md)

## 特性

- **零依赖、纯 Markdown**：SKILL.md / AGENTS.md 即全部逻辑，任何 agent 都能读，无需安装任何运行时。
- **符合 Agent Skills 开放标准**：frontmatter 仅 `name` + `description` 必填，description 为触发条件（Use when…）。
- **两级体系**：纪律层（组件复用五铁律 + 五维检查清单 + 交付前闭环自检）+ 系统层（M1–M7 六大工业级困境防线）。
- **即插即用**：自带跨平台安装器，一键装到 17 个主流 agent（Claude Code / Codex / Copilot / Gemini / Cursor / Cline / OpenCode / Goose / Roo 等）。

## 两级体系速览

| 层级 | 模块 | 解决 |
|---|---|---|
| 纪律层 | 组件复用五铁律 | 同一元素跨页面同一实例 / tokens 零魔法值 / 走封装层 / 扩展优先 / 复用先于书写 |
| 纪律层 | 五维检查清单 | 状态覆盖 / 交互反馈 / 流转逻辑 / UI 一致性 / 边界情况 |
| 纪律层 | 交付前闭环 | 全局走查 → 组件审计 → 极限值测试 → tokens 核对 → 独立复查 |
| 系统层 M1 | 项目地图 | 上下文认知断崖（改 A 忘 B） |
| 系统层 M2 | 最少依赖评分卡 | 过度工程化 / 技术债高利贷 |
| 系统层 M3 | 防御性断言 | 并发逻辑炸弹（先读后写无不变量校验） |
| 系统层 M4 | 依赖白名单 | 依赖漂移 / 幻觉包 / 供应链投毒 |
| 系统层 M5 | 变异对抗测试 | 测试证真偏见（绿条骗人） |
| 系统层 M6 | 三明治流程 | 团队认知卸载 / 技能萎缩 |
| 系统层 M7 | 失败案例库 | Negative Prompting（禁止式纪律锚定） |

## 安装

### 方式一：一键安装器（17 个平台）

```bash
# mac / linux
./install.sh --all          # 装到所有已检测到的 agent 平台

# windows
.\install.ps1 -All
```

自动探测并安装到已安装的 agent 原生路径（user 级或 `-Project` 项目级），并同步创建通用路径 `~/.agents/skills/`。也可指定平台：`./install.sh --platform cursor`、`.\install.ps1 -Platform codex`。

> 默认安装器为英文注释与英文输出；需要中文版请使用 `./install.zh-CN.sh` / `.\install.zh-CN.ps1`——逻辑完全一致，注释与运行输出为中文。

### 方式二：手动复制（各平台原生路径）

| Agent | 路径（user 级） |
|---|---|
| Claude Code | `~/.claude/skills/senior-code-standard-skill/` |
| GitHub Copilot | `~/.copilot/skills/senior-code-standard-skill/` |
| Codex CLI / 通用 | `~/.agents/skills/senior-code-standard-skill/` |
| Gemini CLI | `~/.gemini/skills/senior-code-standard-skill/` |
| Cursor | `.cursor/rules/senior-code-standard-skill.mdc`（项目级，安装器自动转换） |
| Windsurf | `~/.codeium/windsurf/skills/` 或 `.windsurf/rules/`（安装器自动转换） |
| Cline | `~/.cline/skills/` 或 `.clinerules/skills/` |
| Roo Code / Kilo Code | `~/.roo/skills/` / `~/.kilocode/skills/` |
| Trae | `.trae/rules/`（项目级） |
| Goose | `~/.config/goose/skills/` |
| OpenCode | `~/.config/opencode/skills/` |
| Kiro / Factory / Junie / Antigravity | `~/.kiro/skills/` 等（安装器处理） |

### 方式三：npx（如果可用）

```bash
npx skills add ./senior-code-standard-skill
```

## 使用

技能按 frontmatter `description` 自动触发（编写 / 重构 / 审查前端、Web、小程序代码时）。也可手动把 `SKILL.md` 全文注入上下文，或输入 `/senior-code-standard-skill`。

## 结构

```
senior-code-standard-skill/
├── SKILL.md        # 主技能：两级体系（纪律层五铁律+五维+闭环；系统层 M1–M7 硬规则与边界）
├── AGENTS.md       # 精简指令（面向读 AGENTS.md 的工具，如 Codex / Zed）
├── install.sh / install.ps1   # 跨平台一键安装器（17 个平台，英文注释）
├── install.zh-CN.sh / install.zh-CN.ps1   # 同逻辑的中文注释版安装器
├── README.md       # 英文说明
├── README.zh-CN.md # 本文件（简体中文说明）
├── LICENSE         # MIT
├── CHANGELOG.md
└── evals/          # 回归评估：二进制检查 + 黄金用例
```

## 起源

- **纪律层**：源自"原型机使用"清单方法论（UI/UX 专业评审五维：状态覆盖 / 交互反馈 / 流转逻辑 / UI 一致性 + 组件复用 / 边界情况 + 交付前检查流程）。
- **系统层**：源自"AI 写代码六大困境"方法论（认知断崖 / 过度工程化 / 并发逻辑炸弹 / 依赖幻觉 / 测试证真偏见 / 认知卸载 + 失败案例库），经独立审查剔除不可验证的数字性效果声明，只保留机制。
- 与 Harness Engineering 方法论同路线（AGENTS.md 索引地图 / 开发与审查分离 / 经验固化为规则）。

## 作者

**hanqifu**

## 许可证

[MIT](./LICENSE)

Copyright (c) 2026 hanqifu
