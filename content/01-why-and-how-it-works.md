# 1. Why Claude Code exists & how it works (7 min)

## Why it exists: the before / after

**Before (chat-based AI coding):**
copy a class into a chat → get a snippet back → paste it into the IDE → run `mvn test` →
copy the stack trace back into chat → repeat. *You* are the integration layer: you carry
context in, carry results out, and you are the test runner.

**After (an agent in your repo):**
"Add a `status` filter to `GET /orders` with paging, follow our controller conventions,
and make the tests pass." Claude finds `OrderController`, reads the service and repository,
edits the files, runs `./mvnw test`, reads the failure, fixes it, runs it again, and shows
you the diff.

The shift: from **a model that suggests text** to **a model that uses tools in a loop until a
check passes**. Everything else in this talk is about steering that loop.

**Alternatives, honestly:** IDE autocomplete (Copilot-style inline completion) is great for the
next few lines; chat assistants are great for questions. Agentic tools (Claude Code, and
others in the same category) are for multi-file tasks where something needs to be *run* to
know it's done.

## Architecture: model + tools + harness

```
                 ┌──────────────────────────── Claude Code (the "harness") ─────────────────────────────┐
                 │                                                                                       │
 You ──prompt──▶ │  Context window                                                                       │
   ▲             │  ┌───────────────────────────────────────────────┐                                    │
   │ interrupt   │  │ system prompt · CLAUDE.md + rules · skill     │      ┌──────── Tools ─────────┐    │
   │ (Esc)       │  │ descriptions · MCP tool names · conversation  │      │ Read / Edit / Write    │    │
   │             │  │ · file contents · command output              │      │ Glob / Grep            │    │
   │             │  └───────────────┬───────────────────────────────┘      │ Bash (mvn, git, …)     │    │
   │             │                  ▼                                      │ WebSearch / WebFetch   │    │
   │             │          ┌──────────────┐   tool call                   │ Agent (subagents)      │    │
   │             │          │ Claude model │ ─────────▶ permission check ─▶│ Skill                  │    │
   │             │          │ (reasons)    │ ◀───────── result ◀────────── │ MCP tools (Jira, DB…)  │    │
   │             │          └──────────────┘   (hooks fire before/after)   └────────────────────────┘    │
   │             │                                                                                       │
   └── answer ── │  Checkpoints (file snapshots)   ·   Permission modes & rules   ·   Hooks             │
                 └───────────────────────────────────────────────────────────────────────────────────────┘
```

- **Model** (Claude Opus / Sonnet / Haiku, switch with `/model`): decides what to do next.
- **Tools**: the only way it *acts*. File ops, search, shell, web, subagents, MCP.
- **Harness** (Claude Code itself): builds the context, enforces permissions, runs hooks,
  snapshots files for undo, compacts the conversation when it fills up.

Java analogy: the model is your business logic; the harness is the Spring container
around it. It wires in context (like dependency injection), applies cross-cutting concerns
(hooks ≈ AOP advice / servlet filters, permissions ≈ Spring Security), and manages the
lifecycle.

## The design flow: what happens when you press Enter

1. **Assemble context.** System prompt + every CLAUDE.md from your working dir up to the root
   (+ `~/.claude/CLAUDE.md`) + skill *descriptions* + MCP tool *names* + your message.
   (`UserPromptSubmit` hook fires here.)
2. **Model reasons** and either answers or emits a **tool call** (e.g. `Grep "OrderController"`).
3. **Harness checks permissions** for that call (permission mode, allow/deny rules).
   (`PreToolUse` hook fires; it can block.)
4. **Tool runs**; its output is appended to the context. Edits are checkpointed.
   (`PostToolUse` hook fires: e.g. run the formatter.)
5. **Loop** back to 2. Gather context → take action → verify (run tests) → repeat.
6. **Model decides it's done** and answers. (`Stop` hook fires; it can send Claude back to work
   if, say, the build is red.)
7. If the context window fills up, the harness **compacts** (summarises) older turns. Early
   chat instructions can be lost; CLAUDE.md is reloaded, so durable rules belong there.

> Debugging tip for attendees: when Claude "ignores" something, ask *which step* failed. Was
> the rule never in context (step 1)? Was it lost in compaction (step 7)? Was it a guideline
> the model chose to skip (step 2) when it should have been a hook (steps 3/4/6)?

## The context window

- Everything above shares one window: CLAUDE.md, files read, test output. Most current models have
  a 1M-token window and compaction is automatic, so running out is rare. But every request re-sends
  the whole conversation, so unrelated history still costs tokens and attention.
- `/context` shows what's using space. `/compact <focus>` summarises on purpose; `/clear` starts fresh.
- Skills load **on demand** (only the description is always present). Subagents run in a
  **separate** window and return only a summary: useful for parallel work, noisy output and
  independent review.

## Where it runs

Same agent, several surfaces: terminal CLI, VS Code & JetBrains extensions, desktop app,
web (claude.ai/code) and headless (`claude -p "..."` for scripts/CI, GitHub Actions). Your
`.claude/` folder and CLAUDE.md travel with the repo, so they apply everywhere.

## How it has evolved (the "why" behind recent features)

| Change | Why |
|---|---|
| Custom slash commands (`.claude/commands/*.md`) → **skills** (`.claude/skills/<name>/SKILL.md`) | Skills add supporting files, auto-invocation by description, and on-demand loading. Commands still work. |
| Subagents added (`.claude/agents/`) | Long sessions filled the context with exploration noise; isolation keeps the main thread focused. |
| Hooks added | Teams needed *guarantees* (format, block secrets) that instructions can't give. |
| Plugins & marketplaces | Same skills/agents/hooks needed in many repos; plugins package and version them. |
| Auto mode (classifier-reviewed actions) became the starting mode in terminal & VS Code | Fewer approval prompts without going to "skip all permissions"; deny rules and hooks still hold. |
| 1M-token context windows + automatic compaction | "Manage context aggressively" became "`/clear` between tasks"; subagents are for parallelism and fresh eyes, not survival. |

## Speaker notes

- Keep this to 7 minutes. Draw the loop; everything later maps back to it.
- Ask: "How many of you have watched Claude run your tests, fail, and fix itself?" That's the loop.
- Land the line: **"CLAUDE.md is a request; a hook is a guarantee."** You'll repeat it in section 3.
