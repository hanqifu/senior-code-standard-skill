# senior-code-standard-skill

> **Senior-level code standard for AI** — component reuse + five-dimension checklist + pre-delivery closed-loop self-check (discipline layer), plus M1–M7 defenses against six industrial-grade AI coding pitfalls (system layer). Zero-dependency, pure Markdown, installable on 17 agent platforms.

🌐 **Language:** [English](./README.md) | [简体中文](./README.zh-CN.md)

Makes AI-written front-end / web / mini-program code reach senior-developer level: the **discipline layer** keeps the code shape professional (reuse / states / edge cases), and the **system layer** keeps the code alive (context cliff / over-engineering / concurrency bombs / dependency hallucination / fake tests / skill atrophy).

## Features

- **Zero-dependency, pure Markdown** — SKILL.md / AGENTS.md are the whole logic; any agent can read them, no runtime required.
- **Agent Skills Open Standard compliant** — frontmatter only requires `name` + `description`; description is trigger-only (Use when…).
- **Two-layer system** — discipline layer (Component Reuse Five Iron Laws + Five-Dimension Checklist + pre-delivery closed-loop self-check) + system layer (M1–M7 defenses).
- **Plug-and-play** — ships cross-platform installers for 17 agents (Claude Code / Codex / Copilot / Gemini / Cursor / Cline / OpenCode / Goose / Roo, etc.).

## The Two-Layer System

| Layer | Module | Solves |
|---|---|---|
| Discipline | Component Reuse Five Iron Laws | One instance across pages / zero magic values via tokens / wrapped components only / extend over create / check the library before writing |
| Discipline | Five-Dimension Checklist | State coverage / interaction feedback / page-flow logic / UI consistency / edge cases |
| Discipline | Pre-Delivery Closed-Loop | Walk-through → reuse audit → extreme-value tests → token check → independent review |
| System M1 | Project Map | Context cliff (modifying A forgets B's constraints) |
| System M2 | Minimum-Dependency Scorecard | Over-engineering / technical-debt trap |
| System M3 | Defensive Assertions | Concurrency logic bombs (read-then-write without invariant checks) |
| System M4 | Dependency Whitelist | Dependency drift / hallucinated packages / supply-chain poisoning |
| System M5 | Mutation Adversarial Testing | Test confirmation bias (green bars lie) |
| System M6 | Sandwich Flow | Cognitive offloading / skill atrophy |
| System M7 | Failure Case Library | Negative prompting (prohibition anchors discipline) |

## Install

### Option 1: One-click installer (17 platforms)

```bash
# mac / linux
./install.sh --all          # install to every detected agent platform

# windows
.\install.ps1 -All
```

Auto-detects installed agents, installs to each tool's native path (user-level or `-Project` project-level), and creates the universal `~/.agents/skills/` path. You can also target one platform: `./install.sh --platform cursor`, `.\install.ps1 -Platform codex`.

> The default installers ship with English comments and output. Prefer Chinese? Use `./install.zh-CN.sh` / `.\install.zh-CN.ps1` — identical logic, 中文注释与中文运行输出。

### Option 2: Manual copy (native paths)

| Agent | Path (user-level) |
|---|---|
| Claude Code | `~/.claude/skills/senior-code-standard-skill/` |
| GitHub Copilot | `~/.copilot/skills/senior-code-standard-skill/` |
| Codex CLI / Universal | `~/.agents/skills/senior-code-standard-skill/` |
| Gemini CLI | `~/.gemini/skills/senior-code-standard-skill/` |
| Cursor | `.cursor/rules/senior-code-standard-skill.mdc` (project-level, auto-converted by installer) |
| Windsurf | `~/.codeium/windsurf/skills/` or `.windsurf/rules/` (auto-converted) |
| Cline | `~/.cline/skills/` or `.clinerules/skills/` |
| Roo Code / Kilo Code | `~/.roo/skills/` / `~/.kilocode/skills/` |
| Trae | `.trae/rules/` (project-level) |
| Goose | `~/.config/goose/skills/` |
| OpenCode | `~/.config/opencode/skills/` |
| Kiro / Factory / Junie / Antigravity | `~/.kiro/skills/` etc. (handled by installer) |

### Option 3: npx (if available)

```bash
npx skills add ./senior-code-standard-skill
```

## Usage

The skill auto-triggers via its frontmatter `description` when the agent writes / refactors / reviews front-end, web, or mini-program code. You can also paste the full `SKILL.md` into context manually, or invoke `/senior-code-standard-skill`.

## Structure

```
senior-code-standard-skill/
├── SKILL.md        # Main skill: two-layer system (five iron laws + five-dimension checklist + closed-loop; M1–M7 rules with boundaries)
├── AGENTS.md       # Condensed instructions (for tools that read AGENTS.md, e.g. Codex / Zed)
├── install.sh / install.ps1   # Cross-platform one-click installer (17 platforms, English)
├── install.zh-CN.sh / install.zh-CN.ps1   # Same installers with Chinese comments & output
├── README.md       # This file (English)
├── README.zh-CN.md # 简体中文版说明
├── LICENSE         # MIT
├── CHANGELOG.md
└── evals/          # Regression evaluation: binary checks + golden cases
```

## Origin

- **Discipline layer** — from the "Prototype Machine" checklist methodology (UI/UX professional review five dimensions: state coverage / interaction feedback / page-flow logic / UI consistency + component reuse / edge cases + pre-delivery check flow).
- **System layer** — from the "Six Dilemmas of AI Writing Code" methodology (context cliff / over-engineering / concurrency logic bombs / dependency hallucination / test confirmation bias / cognitive offloading + failure case library); unverifiable numeric claims were removed after independent review, mechanisms only.
- Same route as Harness Engineering (AGENTS.md index map / separation of development and review / codifying experience into rules).

## Author

**hanqifu**

## License

[MIT](./LICENSE)

Copyright (c) 2026 hanqifu
