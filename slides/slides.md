---
marp: true
theme: default
paginate: true
size: 16:9
style: |
  section { font-size: 26px; }
  h1 { color: #C15F3C; }
  h2 { color: #333; }
  table { font-size: 20px; }
  code { font-size: 0.9em; }
  section.lead h1 { font-size: 56px; }
  .small { font-size: 18px; color: #666; }
---

<!-- _class: lead -->

# Claude Code & Spec-Driven Development

From "it writes code" to "we steer an agent"

<span class="small">Knowledge share · 60 min · Claude Code vX.Y (run `claude --version`)</span>

---

## Quick poll

- Who uses Claude Code daily?
- Who has had Claude **ignore a rule** in CLAUDE.md?
- Who has written a **skill**, a **subagent**, or a **hook**?

---

## Today

1. Why Claude Code & **how it works** (7)
2. Core concepts & features (7)
3. Extending it: skills, subagents, hooks, MCP, plugins + **when to use which** (7)
4. **Live: our repo** (16)
5. Spec-driven development (5)
6. **Live: SDD on our repo** (10)
7. Best practices + Q&A (5)

---

<!-- _class: lead -->

# 1. Why Claude Code exists & how it works

---

## Before → after

**Before:** copy class into chat → paste snippet into IDE → run `mvn test` → paste stack trace back → repeat.
*You* are the integration layer and the test runner.

**After:** "Add a status filter to `GET /orders`, follow our conventions, make the tests pass."
Claude finds the code, edits it, runs `./mvnw test`, reads the failure, fixes it, shows the diff.

> From a model that **suggests text** to a model that **uses tools in a loop until a check passes**.

---

## Architecture: model + tools + harness

```
 You ─▶ ┌──────────────── Claude Code (harness) ────────────────┐
  ▲     │ Context: system · CLAUDE.md · rules · skill descs ·   │
  │Esc  │          MCP tool names · conversation · tool output  │
  │     │                     │                                 │
  │     │              ┌──────▼──────┐  tool call  ┌──────────┐ │
  │     │              │ Claude model│ ─▶ perms ─▶ │  Tools   │ │
  │     │              │  (reasons)  │ ◀─ result ◀ │ Read/Edit│ │
  │     │              └─────────────┘  hooks fire │ Bash/Grep│ │
  │     │                                          │ Agent/MCP│ │
  └─────│ Checkpoints · Permission modes · Hooks   └──────────┘ │
        └───────────────────────────────────────────────────────┘
```

Java analogy: model = business logic · harness = Spring container (DI of context, AOP-style hooks, security).

---

## What happens when you press Enter

1. **Assemble context**: CLAUDE.md (all levels) + skill descriptions + MCP tool names + prompt  · `UserPromptSubmit`
2. **Model reasons** → answer or **tool call**
3. **Permission check** (mode + allow/deny rules) · `PreToolUse` (can block)
4. **Tool runs**, output appended, edits checkpointed · `PostToolUse`
5. **Loop**: gather context → act → verify → repeat
6. **Done** · `Stop` (can send it back to work)
7. Context full → **compaction** (early chat instructions can be lost)

---

## When Claude "ignores" you, ask which step failed

| Symptom | Step | Fix |
|---|---|---|
| Never knew the rule | 1 | Put it in CLAUDE.md / a rule |
| Knew it early, forgot later | 7 | CLAUDE.md, not chat; `/compact <focus>` |
| Knew it, chose not to | 2 | Make it a **hook** or deny rule |
| Stopped before it was done | 6 | Give it a test command; `Stop` hook |

---

## The context window

- One window for everything: CLAUDE.md, files read, test output
- 1M tokens on most current models + automatic compaction → running out is rare
- But every turn re-sends it all: `/clear` between tasks = better answers, lower cost
- `/context` to inspect · `/compact <focus>` · `/clear`
- **Skills** = load on demand · **Subagents** = separate window, summary back
- Runs in: terminal · VS Code / JetBrains · desktop · web · `claude -p` (CI)

---

<!-- _class: lead -->

# 2. Core concepts & features

---

## CLAUDE.md: memory that loads every session

| File | Who | Commit? |
|---|---|---|
| `~/.claude/CLAUDE.md` | me, all repos | – |
| `./CLAUDE.md` | team, this repo | ✅ |
| `./CLAUDE.local.md` | me, this repo | ❌ |
| `<module>/CLAUDE.md` | loads when working there | ✅ |

- `/init` drafts it · `/memory` edits it · `@docs/x.md` imports · `@AGENTS.md` if you already have one
- **< 200 lines. Only what Claude can't infer from the code.**

---

## A good Spring Boot CLAUDE.md

```markdown
## Commands
- One test: `./mvnw -q test -Dtest=OrderServiceTest#rejectsUnknownStatus`
- IT tests need Docker: `./mvnw -q verify -Pintegration`
## Decisions (not obvious from the code)
- Controllers never call repositories. Throw `NotFoundException` & co, never return null.
- `legacy/` is live but don't copy its patterns.
## Gotchas
- Flyway migrations on main are immutable. `generated/` comes from the OpenAPI spec.
```
Test each line: *could Claude find it in the code, and would it look?* Both yes → delete it.

---

## Path-scoped rules: `.claude/rules/`

```markdown
---
paths:
  - "src/main/java/**/api/**/*.java"
---
# REST controller rules
- Thin controllers: validate → one service call → DTO
- Every endpoint: @WebMvcTest for 200 / 400 / 404
```

Loads **only** when Claude touches matching files → CLAUDE.md stays small.

---

## Permission modes: `Shift+Tab`

| Mode | No prompt for | Use when |
|---|---|---|
| **Auto** (default in terminal & VS Code) | most actions; classifier blocks risky ones | everyday work with a check to run |
| Manual | reads | unfamiliar / sensitive / step-by-step demos |
| Accept edits | file edits | you're watching diffs |
| **Plan** | nothing: read-only, proposes a plan | before multi-file changes |

Rules in `.claude/settings.json`: `allow: ["Bash(./mvnw -q test *)"]` · `ask: ["Bash(git push *)"]` · `deny: ["Read(./.env)"]`
**deny holds in every mode.** Auto mode is a judgment, not a rule. `/sandbox` for OS-level limits.

---

## Steering a session

| Situation | Do |
|---|---|
| Heading the wrong way | `Esc` → redirect |
| Same mistake again | `Esc` → `/memory` / "save that to CLAUDE.md" |
| Back to an earlier point | `Esc Esc` / `/rewind` |
| Long but still relevant | `/compact` |
| Completely different task | `/clear` (old one stays in `/resume`) |
| UI / error screen | paste a screenshot (`Ctrl+V`) |
| Hard problem | `/effort high` or `ultrathink` in one prompt |

---

## Plan mode & checkpoints

- `/plan add paging to orders` or `Shift+Tab` → Claude explores, asks questions, **you edit the plan** (`Ctrl+G` opens it in your editor), then it builds
- Every edit is snapshotted → **`Esc Esc`** or `/rewind` restores code and/or conversation
- Checkpoints ≠ git: they don't undo DB writes, deploys, pushes

---

## Commands worth knowing

`/init` `/memory` `/context` `/compact` `/clear` `/plan` `/diff` `/rewind` `/model` `/effort`
`/permissions` `/skills` `/agents` `/hooks` `/mcp` `/plugin`
`/code-review` `/security-review` `/resume` `/btw` `/doctor` `/usage` · `claude --from-pr <n>`

**Context:** `/compact` to continue the same feature · `/clear` for a new one · disable unused MCP servers

`@file` reference · `!cmd` run it yourself · `Esc` interrupt · `claude -p` headless

---

<!-- _class: lead -->

# 3. Extending Claude Code

---

## Six extension points

| | Loads | Context cost | Purpose |
|---|---|---|---|
| **CLAUDE.md / rules** | every session | every request | always know |
| **Skill** | desc always, body on use | low | know-how & workflows |
| **Subagent** | when spawned, own window | isolated | specialist worker |
| **Hook** | on lifecycle events | zero | guarantees |
| **MCP** | tool names; schemas on use | low | external systems |
| **Plugin** | where enabled | sum of parts | package & share |

---

## Skills: `.claude/skills/<name>/SKILL.md`

```markdown
---
name: add-rest-endpoint
description: Add a REST endpoint following team conventions… Use when asked to add an API endpoint.
argument-hint: "[METHOD] [path] [what]"
allowed-tools: Bash(./mvnw -q test *)
---
Request: $ARGUMENTS
Current changes: !`git status --short`
1. Find the closest existing endpoint and copy its style…
```

- You run it (`/add-rest-endpoint …`) **or** Claude picks it by `description`
- `disable-model-invocation: true` → only you · `context: fork` → runs in a subagent
- Supporting files: templates, scripts, docs

---

## Subagents: `.claude/agents/<name>.md`

```markdown
---
name: code-reviewer
description: Reviews the current diff for bugs, Spring pitfalls, missing tests. Use after implementing.
tools: Read, Grep, Glob, Bash
model: sonnet
---
You are a senior Spring Boot reviewer. You did not write this code…
```

- **Own context window** → reads 40 files, returns 10 lines
- Good for: parallel work · noisy output · **fresh-eyes review** · least privilege · `model: haiku` for simple jobs
- Not for: a smarter answer (same model, same task). They cost tokens.
- Built-ins: **Explore**, **Plan**, general-purpose · `@code-reviewer` to call one

---

## Hooks: deterministic automation

```json
"PreToolUse": [{ "matcher": "Edit|Write",
  "hooks": [{ "type": "command",
              "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/protect-files.sh" }] }]
```

- JSON on stdin · exit 0 proceed · **exit 2 = block**, stderr → Claude · other = non-blocking
- Events: `SessionStart` `UserPromptSubmit` `PreToolUse` `PostToolUse` `Stop` `SubagentStop` …
- Ours: block `application-prod.yml` & merged Flyway migrations · format `.java` after edit · `Stop` until it compiles

> **CLAUDE.md is a request. A hook is a guarantee.**

---

## MCP & plugins

**MCP**: connect external systems as tools
`claude mcp add --transport http <name> <url>` · scopes: local / project (`.mcp.json`) / user
Jira → spec · read-only DB · browser for UI checks. *Pair with a skill for the know-how.*

**Plugins**: bundle skills + agents + hooks + MCP → `/plugin install x@marketplace` · `/plugin marketplace add org/repo`
Namespaced: `/team-java:add-rest-endpoint` · hooks **stack** · **read before you install** (runs with your privileges)
Package yours: `.claude-plugin/plugin.json` + `skills/` `agents/` `hooks/hooks.json` → test with `claude --plugin-dir`

**GitHub**: `/install-github-app` → `@claude` in issues/PRs + automatic PR review

---

## Which one do I need?

| You notice… | Use |
|---|---|
| Wrong convention/command **twice** | **CLAUDE.md** |
| Only matters for some files | **Rule** (`paths:`) |
| Same multi-step prompt again | **Skill** |
| Same reference doc pasted again | **Reference skill** |
| Side task floods context · want fresh eyes | **Subagent** |
| Must happen **every time** | **Hook** / deny rule |
| Copy-pasting from Jira / DB / browser | **MCP** (+ skill) |
| Second repo needs it | **Plugin** |

---

## Skill vs subagent vs hook in one line each

- **Skill** adds knowledge *to* a context (and can be a `/command`)
- **Subagent** *is* a separate context (and can preload skills)
- **Hook** needs no judgment: the harness just runs it

Start with CLAUDE.md. Add the rest when the trigger actually happens.

---

<!-- _class: lead -->

# 4. Live: our repo

`/init` → CLAUDE.md → rule → plan mode → skill → subagents → `/diff` + `/code-review` → hook

---

## Reviewing Claude's diff

`/diff` first. Look for:
- changes you **didn't ask for**
- tests **weakened, skipped or deleted** to go green
- **new dependencies** in `pom.xml`
- **hard-coded** URLs, IDs, secrets, magic numbers

Then `/code-review` (clean context) → triage: **Fix now · Ask why · Leave it**
→ "fix it, run the tests, **show me the output**"

`/rewind` undoes code & conversation, **not** installs, migrations or pushes.

---

<!-- _class: lead -->

# 5. Spec-driven development

---

## What & why

Write down **what & why** (spec) → **how** (plan) → **steps** (tasks) → implement task by task → review **against the spec**.

| One big prompt | Spec-driven |
|---|---|
| Intent in a chat message, compacted away | Intent in a file, reviewed like code |
| Gaps filled by guesses | Gaps become questions *before* code |
| "Does the diff look right?" | "Does it satisfy FR-3?" |
| Hard to resume / hand over | Anyone resumes from `tasks.md` |

> A spec is a prompt you can review, version and reuse.

---

## The artifacts

```
specs/001-order-search/
├── spec.md    WHAT & WHY  · user stories, FR-1…, acceptance, edge cases. No tech.
├── plan.md    HOW         · API contract, data model, decisions, test strategy
└── tasks.md   STEPS       · T001…, each small + testable, [P] parallel, FR traceability
```

+ a **constitution** (once per repo): non-negotiables. Humans review **at every arrow**.

Maps to the loop: spec + plan = **gather context** · tasks = **act** · tests + spec review = **verify**

---

## Tooling

**GitHub Spec Kit** (`uv tool install specify-cli` · `specify init --here --integration claude`)
`/speckit-constitution` → `/speckit-specify` → `/speckit-clarify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-analyze` → `/speckit-implement` → `/speckit-converge`

They're installed as **Claude Code skills** in `.claude/skills/speckit-*/`.

**Or no install:** our `/spec-feature` skill: same phases, stops for review after each.

Also in this space: Kiro, Tessl, OpenSpec.

---

## When not to bother

Typos · one-file bug fixes · spikes · throwaway prototypes → just use **plan mode**.

SDD pays off when a feature spans layers, takes > 1 hour, or will be handed over.

---

<!-- _class: lead -->

# 6. Live: SDD on our repo

spec → clarify → plan → tasks → implement T001 → review against spec

---

<!-- _class: lead -->

# 7. Best practices

---

## When a session goes wrong, it's one of four things

| Symptom | Fix |
|---|---|
| Built the wrong thing / rediscovers the same fact | **Tell Claude what it can't see** |
| Said "done", wasn't | **Give it a check to run** |
| Did a never / skipped an always | **Enforce it**: hook, deny rule, sandbox |
| Right, but too slow / costly / many prompts | **Change a default**: mode, effort, model (`/usage` first) |

<span class="small">Source: code.claude.com/docs/en/best-practices. The defaults are good; set up only what Claude can't see.</span>

---

## Tell Claude what it can't see

| Instead of | Try |
|---|---|
| "fix the order search bug" | "`GET /api/orders?status=PAID` returns cancelled orders. Look at `OrderSpecifications`, write a failing `@DataJpaTest`, then fix it" |
| "add an export endpoint" | "follow `CustomerExportController`, CSV for orders, streamed, max 50k rows. No new libraries" |

- Hand it over: `@file` · screenshot · `./mvnw test 2>&1 | claude -p "why?"`
- **"be ambitious"** when you want edge cases & follow-ons, not the minimum
- Unsure? **"Interview me until you could write the spec, then write SPEC.md"** → fresh session builds it
- Tools: CLIs first (`gh`, `aws`), MCP for the rest, a **Java LSP plugin** for navigation

---

## Claude decides vs Claude Code enforces

| | Claude decides | Claude Code enforces |
|---|---|---|
| What to do | prompt, CLAUDE.md, skills | hooks |
| What it can touch | auto-mode classifier | **deny rules**, sandbox, managed settings |
| When it's done | "show me the output", `/goal`, `/code-review` | tests, **`Stop` hook**, CI |
| How much it spends | effort | `--max-turns`, `--max-budget-usd` |
| Last word | Claude's summary | branch protection, **a human merge** |

Adding IMPORTANT to a line again? It belongs in a hook. Forty hooks? Most are preferences.

---

## Steer, and change defaults

- **Watch the first minute.** `Esc` the moment it drifts.
- **Two failed corrections → `/clear` + a better prompt**, not a third correction
- `Esc Esc` makes the bold attempt cheap (but Bash-changed files aren't restored)
- `/effort high` for bugs in code you didn't write, flaky tests, schema changes · `low` for quick back-and-forth · `ultrathink` for one turn
- Opus for most coding · Sonnet cheaper on routine · Haiku for simple subagents
- `/rename order-search` → `claude --resume order-search` tomorrow

---

## Before you let it run unattended

1. Does it know what **done** looks like? (spec, goal, failing test)
2. Can it **check** its own work? (tests, `Stop` hook, review)
3. What may it **touch**? (permissions, `dontAsk`, sandbox, worktree, one branch)
4. What **stops** it? (`--max-turns`, `--max-budget-usd`)
5. Where does the result go, and **who signs off**? (PR + human merge)

`claude -p` in CI · `/loop` · `/schedule` · `claude -w` worktrees · `/batch` for big mechanical changes

---

## What you can stop doing

| Old advice | Now |
|---|---|
| Manage context aggressively | 1M window + auto-compaction; just `/clear` between tasks |
| IMPORTANT / ALL CAPS | Plain lines work; must-hold → hook |
| Subagents to protect context / for better answers | Use them for parallelism, noisy output, fresh-eyes review |
| "think hard", "be thorough" | `/effort` (or `ultrathink` for one turn) |
| "keep going, don't be lazy" | Give it a check; `/goal` or `Stop` hook unattended |
| Describe architecture in CLAUDE.md | Claude reads the repo; write only what isn't there |

---

## Ten habits

1. Explore → **plan** → code → verify → **commit**; success criteria up front
2. Give it a **check to run**; ask for the output as evidence
3. Be specific: the class, the example to copy, what "done" means; "be ambitious" when you mean it
4. CLAUDE.md = only what it can't find; "save that fix to CLAUDE.md" when it errs twice
5. Guidelines in CLAUDE.md, **guarantees in hooks & deny rules**
6. `/clear` between tasks; two failed corrections → `/clear` + better prompt
7. **Interrupt early** (`Esc`), rewind (`Esc Esc`)
8. Fresh-eyes review against the spec: `/code-review` or a read-only subagent; skip style
9. Third repeat → skill; second repo → plugin; commit `.claude/`
10. **You own the merge.** Normal PR review & CI still apply

---

## Next steps for us

- [ ] PR the CLAUDE.md, rules, skills, agents and hooks from today into `<repo>`
- [ ] Each team: one skill for your most repeated task
- [ ] Try `/spec-feature` (or Spec Kit) on your next medium-sized ticket
- [ ] Later: a shared `team-java` plugin for all our services

Kit, runbook & cheat sheet: `<link to this repo>`

---

<!-- _class: lead -->

# Q&A

<span class="small">Docs: code.claude.com/docs · Spec Kit: github.github.io/spec-kit</span>
