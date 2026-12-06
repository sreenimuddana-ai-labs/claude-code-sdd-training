# 3. Extending Claude Code (7 min)

Six extension points, each plugging into a different part of the loop from section 1.

| Feature | Lives in | Loads / runs | Context cost | One-line purpose |
|---|---|---|---|---|
| **CLAUDE.md / rules** | `CLAUDE.md`, `.claude/rules/` | Every session (rules: when matching files are touched) | Every request | What Claude should *always know* |
| **Skill** | `.claude/skills/<name>/SKILL.md` | Description always; body when invoked (`/name`) or when Claude decides it's relevant | Low until used | Reusable *know-how* and *workflows* |
| **Subagent** | `.claude/agents/<name>.md` | When spawned, in its **own** context window | Isolated; only the summary comes back | A *specialist worker* that keeps noise out of your session |
| **Hook** | `hooks` in `.claude/settings.json` | On lifecycle events (`PreToolUse`, `PostToolUse`, `Stop`, `SessionStart`…) | Zero unless it returns output | *Guaranteed* automation and guardrails |
| **MCP server** | `.mcp.json` / `claude mcp add` | Tool names at start, schemas on demand | Low until used | Connect *external systems* (Jira, DB, Confluence, browser) |
| **Plugin** | Installed via `/plugin` from a marketplace | Wherever enabled | Sum of what it bundles | *Package & share* skills + agents + hooks + MCP across repos |

Bonus: **output styles** change *how* Claude responds (tone, length, role) for a whole session.

## Skills

A folder with a `SKILL.md` (YAML frontmatter + instructions), plus optional supporting files
(templates, scripts, reference docs).

```markdown
---
name: add-rest-endpoint
description: Add a new REST endpoint to a Spring Boot service following team conventions
  (controller → service → repository, DTO + mapper, validation, tests). Use when asked to
  add or change an API endpoint.
argument-hint: "[HTTP method] [path] [short description]"
---
1. Read the closest existing controller in the same module and copy its style…
2. …
Templates: see [templates/ControllerTest.java](templates/ControllerTest.java)
```

- **Two kinds**: *reference* skills (knowledge, e.g. "our error-handling standard") and
  *action* skills (workflows, e.g. `/add-rest-endpoint`, `/release`).
- **Who invokes**: by default both you (`/add-rest-endpoint GET /orders/{id}…`) and Claude
  (matching the description). `disable-model-invocation: true` = only you (use for anything
  with side effects). `user-invocable: false` = only Claude (background knowledge).
- **Useful fields**: `allowed-tools` (pre-approve, e.g. `Bash(./mvnw test *)`), `context: fork`
  (run the skill in a subagent), `paths` (only activate for matching files), `model`, `effort`.
- **Arguments**: `$ARGUMENTS`, `$0`, `$1`… Inject live data with `` !`git diff --stat` ``.
- **Where**: `~/.claude/skills/` (you, all repos) · `.claude/skills/` (team, commit it) · plugin.
- Older `.claude/commands/*.md` files still work; prefer skills for new work.
- `/skills` lists what's available. The description is *everything* for auto-invocation: put
  the "use when…" first.

## Subagents

A Markdown file with frontmatter defining a specialist with its own system prompt, tools,
model and context window.

```markdown
---
name: code-reviewer
description: Reviews a diff for correctness, Spring pitfalls and missing tests. Use
  proactively after a feature is implemented.
tools: Read, Grep, Glob, Bash
model: sonnet
---
You are a senior Spring Boot reviewer. Review only the current diff…
```

- **Built-ins** you already use: **Explore** (read-only codebase search), **Plan** (research in
  plan mode), general-purpose.
- **Create**: ask Claude ("create a read-only code-reviewer subagent for this repo") or write the file. Older
  versions (≤ v2.1.197) have an interactive `/agents` → *Create new agent* wizard (scope, purpose, tools, color).
- **Invoke**: Claude delegates based on `description`, or you ask explicitly:
  "use the code-reviewer subagent on this diff", or `@code-reviewer`.
- **Why**: parallelism (3 subagents at once), keeping noisy output out of your session (it reads 40
  files or a full test run, you get 10 lines back), an **independent reviewer** that never saw your
  reasoning, least privilege (`tools: Read, Grep, Glob`, enforced by the harness), cheaper model
  (`model: haiku`) for simple jobs.
- **Not** for a smarter answer: same model, same task, same answer. They cost tokens, and a fresh one
  re-gathers context, so it can even be slower.
- **Options**: `skills` (preload skills), `isolation: worktree` (own git worktree), `memory`
  (persistent notes), `permissionMode`, `maxTurns`, `hooks`.
- `/usage` shows what share of your usage each subagent type takes.
- For bigger fan-outs, Claude Code can also run **dynamic workflows** (a script that orchestrates
  many subagents) and **agent teams**. Mention, don't demo.

## Hooks

Your command (or HTTP call, prompt, MCP tool) run by the harness at a lifecycle event.
**Deterministic**: they fire whether or not the model "remembers".

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Edit|Write",
        "hooks": [{ "type": "command",
                    "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/protect-files.sh" }] }
    ],
    "PostToolUse": [
      { "matcher": "Edit|Write",
        "hooks": [{ "type": "command",
                    "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/format-java.sh" }] }
    ]
  }
}
```

- Input arrives as JSON on stdin (`tool_name`, `tool_input.file_path`, …).
- **Exit 0** = proceed. **Exit 2** = block (`PreToolUse`) or "keep working" (`Stop`); stderr goes back to Claude as the reason. **Any other code** = a non-blocking error: shown, but the action goes ahead.
- Configure in `/hooks` or `settings.json`; commit `.claude/settings.json` to share with the team, and reference scripts via `$CLAUDE_PROJECT_DIR`.
- Older Claude Code versions also had a `MultiEdit` tool; if you're on one, match `Edit|MultiEdit|Write`.
- Common events: `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `Stop`,
  `SubagentStop`, `Notification`, `PreCompact`.
- `command`, `http`, `mcp_tool` hooks are deterministic; `prompt`/`agent` hooks ask another model, so they're not.
  `onFailure: "block"` also blocks when the hook itself crashes (e.g. a secrets scanner).
- Spring Boot ideas: block edits to `src/main/resources/db/migration/` for merged migrations,
  block `application-prod.yml`, run Spotless / google-java-format after edits, `Stop` hook that
  runs `./mvnw -q compile` so Claude can't finish with a broken build, desktop notification when
  Claude needs input.
- `/hooks` shows what's active. Hooks run with *your* permissions; review them like code.

## MCP (Model Context Protocol)

Open protocol for giving Claude extra tools backed by external systems.

```bash
claude mcp add --transport http <name> <https-url>              # remote server (e.g. your Jira/Confluence connector)
claude mcp add --transport stdio <name> -- <command> [args...]  # local server process
claude mcp list        # or /mcp inside a session
```

- Scopes: local (you), project (`.mcp.json`, committed), user.
- Ideas for us: Jira/Confluence (read the ticket → write the spec), a read-only DB, GitHub, a
  browser for UI or Swagger-UI checks. Example (stdio): `claude mcp add playwright -- npx @playwright/mcp@latest`.
- Pre-approve a trusted server's tools in `.claude/settings.local.json`: `"allow": ["mcp__playwright"]`
  (note the double underscore).
- **Pair with a skill**: MCP gives the *ability*, a skill gives the *know-how* ("our Jira
  fields mean…").
- Transports: **HTTP** (remote service) or **stdio** (a local process). Manage with `/mcp`.
- **Context cost**: tool definitions take context. Claude Code defers full schemas and uses *tool
  search* when there are many tools, but it still adds up. Disable servers you don't use, and prefer
  a CLI Claude already knows (`gh`, `aws`, `kubectl`) or a skill when that does the job.
- Only connect servers you trust; check your company's approved list.

## Plugins

A plugin bundles skills + subagents + hooks + MCP servers (plus LSP servers, monitors, themes)
into one installable, versioned unit. **Use when the second repo or the second person wants the
same setup**, instead of copy-pasting `.claude/` folders that drift apart.

**Using plugins**
```text
/plugin                                        # browse the Discover tab, manage installed plugins
/plugin install github@claude-plugins-official # install one by name@marketplace
/plugin marketplace add your-org/claude-plugins  # add the team's private marketplace once
```
- **Read before you install.** A plugin runs code with *your* privileges, and its hooks fire on
  every matching tool call. Check its hooks, agents and MCP servers in the details view first.
  Listed in a marketplace ≠ trusted.
- Components run **alongside** yours: hooks stack (both fire); skills/agents are namespaced
  (`/team-java:add-rest-endpoint`) so they never clash.

**Packaging your own** (no rewrite needed, just move files):
```
team-java/
├── .claude-plugin/plugin.json   # {"name": "team-java", "version": "0.1.0", ...}; name is the only required field
├── skills/<skill>/SKILL.md
├── agents/<agent>.md
├── hooks/hooks.json             # the "hooks" object moved out of settings.json
└── .mcp.json
```
Test it with `claude --plugin-dir ./team-java`. When it works, remove the originals from
`.claude/` and `settings.json`, or each hook runs twice. Version it like any dependency. See
[`examples/team-java-plugin/`](../examples/team-java-plugin/).

## Claude Code in GitHub (CI)

`/install-github-app` installs the Claude GitHub App and can add GitHub Actions workflows:
- **`@claude` mentions** in issues and PRs: Claude plans, makes the change and replies there.
- **Automatic PR review** on every pull request.

Customise the workflow with setup steps (e.g. `./mvnw -q -DskipTests install`), custom
instructions, MCP config and an explicit list of allowed tools. In CI there's no one to approve
prompts, so every tool must be allowed explicitly. The same CLAUDE.md and `.claude/` apply there.

---

## The decision guide (the slide people will photograph)

| You notice… | Reach for |
|---|---|
| Claude gets a convention or command wrong **twice** | A line in **CLAUDE.md** |
| The rule only matters for some files (tests, controllers, migrations) | A path-scoped **rule** in `.claude/rules/` |
| You keep typing the same multi-step prompt | A **skill** you invoke with `/name` |
| You paste the same reference doc / playbook into chat | A **reference skill** |
| A side task floods your session with output you won't look at again | A **subagent** |
| You want a second opinion that didn't see your reasoning (review, tests) | A **subagent** (or `/code-review`) |
| It must happen **every time**, no exceptions | A **hook** (or a permission deny rule) |
| You keep copy-pasting from Jira / DB / a browser tab | An **MCP server** (+ a skill on how to use it) |
| Another repo needs the same setup | A **plugin** |

**Rules of thumb**
- CLAUDE.md is a *request*; a hook is a *guarantee*. If you keep adding "IMPORTANT!!" to a line, make it a hook.
- Skill vs subagent: a skill adds knowledge **to** a context; a subagent **is** a separate context. They combine (`skills:` in an agent, `context: fork` in a skill).
- Skill vs hook: a skill needs judgment; a hook needs none.
- Start with CLAUDE.md, add the others when a trigger above actually happens.

## Speaker notes

- Spend most of the 7 minutes on the decision guide; the demo shows the syntax.
- Ask the room for one real annoyance each and classify it live with the table.
