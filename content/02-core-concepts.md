# 2. Core concepts & features (7 min)

## Memory: CLAUDE.md and friends

CLAUDE.md files are plain Markdown that Claude Code loads into **every** session. They are
*additive*: all levels are concatenated, root first, so the file closest to where you launched
Claude is read last.

| File | Scope | Commit it? | Put in it |
|---|---|---|---|
| `~/.claude/CLAUDE.md` | You, all projects | n/a | Personal preferences ("explain diffs briefly") |
| `./CLAUDE.md` (or `./.claude/CLAUDE.md`) | Team, this repo | **Yes** | Build/test commands, architecture, conventions, gotchas |
| `./CLAUDE.local.md` | You, this repo | No (gitignore) | Your local DB URL, sandbox profile |
| `<module>/CLAUDE.md` | A sub-folder | Yes | Module-specific notes; loads when Claude works there |
| `.claude/rules/*.md` | Team, optionally path-scoped | Yes | Rules that only matter for some files (see below) |

- Create one with **`/init`**: Claude scans the repo and drafts it. Then *edit it down*.
- Edit with **`/memory`**, or just tell Claude "add to CLAUDE.md that we use `./mvnw`, not `mvn`".
- Import other files with `@path/to/file.md` (e.g. `@docs/architecture.md`).
- **AGENTS.md**: if the repo already has one (for other coding agents), Claude Code reads it when
  there's no CLAUDE.md. Once you add a CLAUDE.md, put `@AGENTS.md` at its top instead of duplicating it.
- In prompts too: `How does order pricing work? @src/main/java/com/acme/orders/pricing`
- Keep it **under ~200 lines**. Every line costs context on every request.
- **Auto memory**: Claude can also keep its own notes across sessions (toggle in `/memory`).

### Path-scoped rules (`.claude/rules/`)

```markdown
---
paths:
  - "src/main/java/**/controller/**/*.java"
---
# REST controller rules
- Controllers are thin: validate, delegate to a service, map to a DTO.
- Return `ResponseEntity<…>`; errors go through `@RestControllerAdvice`.
```

Loads only when Claude reads or edits a matching file. Great for "test rules", "Flyway
migration rules", "controller rules", without bloating CLAUDE.md.

### What a good Spring Boot CLAUDE.md has

1. **Commands** that are hard to guess: `./mvnw -q test -Dtest=OrderServiceTest`, how to run one module, which profile for local.
2. **Decisions that aren't visible in the code**: "controllers never call repositories", which exception type to use, what needs a migration review. *Not* a description of the package layout: Claude reads that itself.
3. **Conventions** that differ from defaults: constructor injection, MapStruct, `Optional` returns, test naming.
4. **Gotchas & misleading code**: "Testcontainers needs Docker running", "never edit `generated/`", "Flyway migrations are immutable once merged", "`legacy/` is still live but don't copy its patterns".

Test for every line: *Could Claude find this by reading the code, and would it go and look?* If both are yes, delete it.

See [`examples/CLAUDE.md`](../examples/CLAUDE.md).

## Permission modes (Shift+Tab cycles them)

| Mode | What Claude can do without asking | When to use |
|---|---|---|
| **Auto** (the starting mode in terminal & VS Code on current versions) | Most actions; a classifier blocks risky ones (`curl \| bash`, prod deploys, force pushes, data sent out) | Everyday work with a check to run |
| **Manual** | Read-only actions | Unfamiliar repo, sensitive work, demos where you want to show each step |
| **Accept edits** | Edit files + common file-system commands | You're watching and reviewing diffs |
| **Plan** | Read and explore only; asks clarifying questions, proposes a plan | Before any non-trivial change |

Auto mode is a model's judgment, not a rule: put your "never" rules in deny rules or hooks.
`bypassPermissions` only belongs in a disposable container.

Plus **permission rules** in `.claude/settings.json` (team) / `.claude/settings.local.json` (you):

```json
{ "permissions": {
    "allow": ["Bash(./mvnw test *)", "Bash(./mvnw -q test *)", "Bash(git status)", "Bash(git diff *)"],
    "ask":   ["Bash(git push *)"],
    "deny":  ["Read(./.env)", "Read(**/application-prod.yml)"] } }
```

`deny` holds in every mode, auto included. Manage interactively with `/permissions`; for OS-level
limits on shell commands' file and network access, turn on `/sandbox`. Settings scopes:
`.claude/settings.json` (team, committed) · `.claude/settings.local.json` and `~/.claude/settings.json`
(you) · managed settings (organization, can't be overridden).

## Plan mode

`Shift+Tab` until "plan mode", or `/plan add paging to the orders API`. Claude explores
(often via the built-in **Plan** subagent), then shows a plan you can edit before it touches
anything. Use it for anything that spans more than a couple of files. It's a lightweight
cousin of spec-driven development.

## Checkpoints & undo

Every file edit is snapshotted. **`Esc` `Esc`** (on an empty prompt) or **`/rewind`** to roll
back code, conversation, or both. Checkpoints are *not* git: they don't undo shell side effects
(a dependency install, a migration you ran against a DB, a deployment, a push). Commit early anyway.

## Steering a session

| Situation | Do |
|---|---|
| Claude is heading the wrong way | **`Esc`**, then redirect to a smaller, more specific task |
| It keeps making the same mistake | **`Esc`**, then `/memory` (or "save that rule to CLAUDE.md"), then continue |
| Go back to an earlier point, dropping a dead-end debugging detour | **`Esc Esc`** / `/rewind` |
| Precise UI or error-screen problem | Paste a **screenshot** (`Ctrl+V`; `Cmd+V` in iTerm2; `Alt+V` on Windows) |
| Want to edit the plan or a long prompt properly | **`Ctrl+G`** opens it in your editor |
| Hard bug or tricky design | Raise `/effort`, or put **`ultrathink`** in one prompt for deeper reasoning on that turn only |
| Reopen an earlier conversation | `/resume` |

## Context hygiene

| Situation | Do |
|---|---|
| Long session, **same** feature | `/compact focus on the order search API` |
| Starting a **different** feature | `/clear` |
| "Why is it slow / forgetting things?" | `/context` to see what's heavy |
| MCP servers you're not using | Disable them in `/mcp` |

## Commands worth knowing

| Command | What it does |
|---|---|
| `/init` | Draft a CLAUDE.md for this repo |
| `/memory` | Edit CLAUDE.md files, toggle auto memory |
| `/context` | Show what's using the context window |
| `/compact [focus]` · `/clear` | Summarise the conversation · start fresh |
| `/model` · `/effort` | Switch model · reasoning effort |
| `/plan [task]` | Enter plan mode |
| `/diff` | Review all changes in the working tree, including Claude's edits |
| `/rewind` (Esc Esc) | Undo to a checkpoint |
| `/permissions` | Allow/deny rules |
| `/skills` · `/agents` · `/hooks` · `/mcp` · `/plugin` | Inspect / manage extensions |
| `/code-review` · `/security-review` | Review the current diff in a fresh context |
| `/resume` · `claude -c` | Resume a past session |
| `claude --from-pr <n>` | Find the sessions linked to a pull request |
| `/btw <question>` | Side question without polluting the conversation |
| `/doctor` | Diagnose setup, including oversized CLAUDE.md |
| `/usage` | Session cost and plan usage |
| `!<cmd>` | Run a shell command yourself, output goes into context |
| `@path` | Reference a file in your prompt |

## Speaker notes

- Ask: "Whose CLAUDE.md is longer than 200 lines?" Then: "Which lines would you notice if they vanished?" Delete the rest.
- Key line: **CLAUDE.md is for what Claude can't guess from the code.** Don't document what `pom.xml` already says.
