# Claude Code cheat sheet (Spring Boot edition)

## When a session goes wrong (official best practices)
| Symptom | Fix |
|---|---|
| Built the wrong thing / rediscovers facts | Tell it what it can't see: specific prompt, CLAUDE.md, rules, skills, tools |
| Said "done", wasn't | Give it a check to run; ask for the output |
| Did a "never" / skipped an "always" | Enforce: hook, deny rule, `/sandbox` |
| Too slow / costly / many prompts | Change a default: mode, `/effort`, `/model`; check `/usage` |

Watch the first minute · `Esc` when it drifts · two failed corrections → `/clear` + better prompt ·
"be ambitious" for the full version · "interview me, then write SPEC.md" when unsure.

## Which extension do I need?
| I notice… | Use | Where |
|---|---|---|
| Claude gets a command/convention wrong twice | **CLAUDE.md** line | `./CLAUDE.md` (team), `CLAUDE.local.md` (me) |
| Rule only matters for some files | **Rule** with `paths:` | `.claude/rules/*.md` |
| I keep typing the same multi-step prompt | **Skill** (`/name`) | `.claude/skills/<name>/SKILL.md` |
| I keep pasting the same reference doc | **Reference skill** | same |
| Side task floods my context / want a fresh-eyes review | **Subagent** | `.claude/agents/<name>.md` |
| Must happen every time, no exceptions | **Hook** or **deny rule** | `.claude/settings.json` |
| I keep copying from Jira/DB/browser | **MCP server** (+ skill) | `claude mcp add …` / `.mcp.json` |
| Second repo wants the same setup | **Plugin** | `/plugin` |

*CLAUDE.md is a request. A hook is a guarantee.*

## Keys
`Shift+Tab` cycle permission modes (auto is the default; manual, accept edits, plan) · `Esc` interrupt ·
`Esc Esc` rewind · `@file` reference a file or subagent · `!cmd` run a shell command yourself ·
`Ctrl+R` history search · `Ctrl+V` paste screenshot · `Ctrl+G` edit prompt/plan in your editor ·
`ultrathink` in a prompt = deeper reasoning for that turn

## Commands
| | |
|---|---|
| `/init` | draft CLAUDE.md |
| `/memory` | edit memory files |
| `/context` | what's using the context window |
| `/compact [focus]` / `/clear` | summarise / start fresh |
| `/plan [task]` | plan mode |
| `/diff` | review all changes |
| `/rewind` | undo to checkpoint (not installs/pushes) |
| `/model`, `/effort` | model and reasoning effort |
| `/permissions` | allow/deny rules |
| `/skills` `/agents` `/hooks` `/mcp` `/plugin` | manage extensions |
| `/code-review`, `/security-review` | fresh-context review of your diff |
| `/resume`, `claude -c` | continue a session |
| `claude --from-pr <n>` | sessions linked to a PR |
| `/btw <q>` | side question |
| `/doctor` | diagnose setup, oversized CLAUDE.md |
| `/plugin install x@mkt` · `/plugin marketplace add org/repo` | plugins |
| `/install-github-app` | `@claude` in GitHub issues/PRs + PR review |
| `/usage` | cost and limits |
| `claude -p "…"` | headless / scripts / CI |

## Skill frontmatter you'll actually use
```yaml
---
name: add-rest-endpoint
description: <what + "Use when…">          # Claude matches on this
argument-hint: "[METHOD] [path]"
disable-model-invocation: true            # only I can run it (side effects)
allowed-tools: Bash(./mvnw -q test *)     # pre-approved while active
context: fork                             # run it in a subagent
disallowed-tools: Edit                    # remove tools while active (allowed-tools only pre-approves)
---
Body uses $ARGUMENTS, $0, $1 and !`shell command` for live data.
```

## Subagent frontmatter
```yaml
---
name: code-reviewer
description: <when to delegate>
tools: Read, Grep, Glob, Bash             # least privilege
model: sonnet | haiku | opus | inherit
skills: [add-rest-endpoint]               # preload skills (optional)
isolation: worktree                       # own git worktree (optional)
---
```

## Hook skeleton
```json
{ "hooks": { "PreToolUse": [ { "matcher": "Edit|Write",
  "hooks": [ { "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/protect-files.sh" } ] } ] } }
```
stdin = JSON event · exit 0 = proceed · **exit 2 = block** (stderr goes back to Claude) · other codes = non-blocking error.
Events: `SessionStart` `UserPromptSubmit` `PreToolUse` `PostToolUse` `Stop` `SubagentStop` `Notification` `PreCompact`

## Spec-driven development
`spec.md` (what/why, testable FRs) → **review** → `plan.md` (how) → **review** → `tasks.md`
(small, ordered, each with a verify command) → implement one task at a time → review the diff **against the spec**.
Spec Kit: `/speckit-specify` `/speckit-clarify` `/speckit-plan` `/speckit-tasks` `/speckit-analyze` `/speckit-implement`.
Investigation first? Run a read-only research skill (e.g. `/virtual-thread-audit` → `specs/NNN-*/research.md`), **review it**, `/clear`, then `/spec-feature … Use specs/NNN-*/research.md as input.` Skills don't chain themselves; you are the checkpoint.

## Reviewing Claude's diff
Check for: unrequested changes · weakened/skipped tests · new dependencies · hard-coded values.
`/code-review` (fresh context) → triage **Fix now / Ask why / Leave it** → "fix it, run the tests, show me the output".
`/compact` = same feature, `/clear` = new feature.

## Before an unattended run
Done looks like? · Can it check itself? · What may it touch? · What stops it (`--max-turns`, `--max-budget-usd`)? · Who signs off?

## Stop doing
ALL-CAPS IMPORTANT (→ hook) · "think hard" (→ `/effort`, `ultrathink`) · "keep going" (→ a check / `/goal`) ·
subagents for a "better answer" (→ fresh-eyes review only) · describing your package layout in CLAUDE.md.

## Habits
Explore → plan → code → verify → commit · plan before multi-file changes · give it a test command and ask for the output · `/clear` between
tasks · interrupt early · review every diff · commit `.claude/` so the team shares it.
