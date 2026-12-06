# Session plan: Claude Code & Spec-Driven Development (60 min)

**Audience:** Java / Spring Boot engineers who already use Claude Code day to day, but
are unsure how it works inside, and when to reach for CLAUDE.md vs rules vs skills vs
subagents vs hooks vs MCP.

**By the end, attendees can:**
1. Explain the agentic loop and what fills the context window, so they can predict and debug Claude's behaviour.
2. Pick the right extension point for a given need using one decision guide.
3. Write a CLAUDE.md, a project skill, a subagent and a hook for a Spring Boot repo.
4. Run a spec → plan → tasks → implement cycle with Claude Code and explain why it beats one big prompt.

## Agenda

| Time | Min | Section | Format | Notes / slides |
|---|---|---|---|---|
| 0:00 | 3 | Hook: "Who has had Claude ignore a rule in CLAUDE.md?" + goals | Talk, show of hands | slides 1–3 |
| 0:03 | 7 | **Why Claude Code & how it works** — agentic loop, model + tools + harness, context window, compaction | Talk + diagram | [content/01](content/01-why-and-how-it-works.md), slides 4–9 |
| 0:10 | 7 | **Core concepts & features** — CLAUDE.md hierarchy, rules, permission modes, plan mode, checkpoints, key commands | Talk | [content/02](content/02-core-concepts.md), slides 10–17 |
| 0:17 | 7 | **Extending Claude Code** — skills, subagents, hooks, MCP, plugins + the decision guide | Talk | [content/03](content/03-extending-claude-code.md), slides 18–25 |
| 0:24 | 16 | **Live demo 1: our repo** — `/init` → CLAUDE.md, a rule, plan mode, create a skill, run a subagent, review the diff, add a hook | Live | [DEMO-RUNBOOK Part A](DEMO-RUNBOOK.md#part-a), slides 26–27 |
| 0:40 | 5 | **Spec-driven development** — what, why, the 4 artifacts, where humans review | Talk | [content/05](content/05-spec-driven-development.md), slides 28–32 |
| 0:45 | 10 | **Live demo 2: SDD on the same repo** — spec → plan → tasks → implement one task → review against spec | Live | [DEMO-RUNBOOK Part B](DEMO-RUNBOOK.md#part-b), slide 33 |
| 0:55 | 5 | **Best practices recap + Q&A**: the four reasons a session goes wrong, "Claude decides vs Claude Code enforces", what you can stop doing | Talk | [content/04](content/04-best-practices.md), slides 34–43 (show 35, 37, 40, 41; 36, 38, 39 are backup for Q&A) |

**If you run long:** skip the review triage (A7) or the hook demo (A8) and show `examples/.claude/settings.json` instead;
in Part B, show the pre-written `examples/specs/001-order-search/` and only run `/speckit-tasks` or
the implement step live.

**Backup slides** 36, 38, 39 (specific prompts, steering & defaults, unattended runs) are there for questions; skip them by default.

**If you run short:** run `/code-review` on the demo diff, or show `/context` before and after a
subagent to prove the context isolation point.

## Architecture focus per section

The talk hangs off one diagram (slide 6: the agentic loop and the layers around it). Each
section points at a part of it:

| Section | Part of Claude Code's architecture it exercises |
|---|---|
| Why & how it works | The loop itself: model ↔ tools ↔ harness; the context window |
| Core concepts | What the harness loads at start (CLAUDE.md, rules) and what it gates (permissions, checkpoints) |
| Extending | Each extension's hook-in point: skills (on-demand context), subagents (separate context), hooks (lifecycle events), MCP (extra tools) |
| Demo 1 | All of the above on a real Spring Boot repo |
| SDD | Using the loop deliberately: separate context-gathering (spec/plan) from action (implement) and verification (tests + review vs spec) |

## Prep checklist (day before)

- [ ] `claude update`; note the version (`claude --version`) for the intro slide.
- [ ] Pick the demo repo and a **small, real** feature for Part B (1–2 endpoints, < 1 hour human work).
- [ ] Create branch `demo/claude-code-training`; make sure `./mvnw test` passes on it.
- [ ] Run [`PREPARE-WITH-CLAUDE.md`](PREPARE-WITH-CLAUDE.md) to tailor the examples, then review and edit what it wrote.
- [ ] Decide SDD option A (Spec Kit) or B (`/spec-feature` skill). If A: `uv tool install specify-cli` and `specify integration install claude` on a scratch branch to confirm it works behind the corporate proxy.
- [ ] Rehearse the runbook once with a timer. Save the transcript (`/export`) as a fallback.
- [ ] Reset the branch. Keep a "finished" branch (`demo/finished`) to switch to if a live step goes wrong.
- [ ] Terminal font size ≥ 18pt, light theme, close Slack/notifications.
- [ ] Confirm `jq` is installed (hooks use it). On Windows, hooks need Git Bash or WSL.

## Day-of fallbacks

| If… | Then… |
|---|---|
| Claude is slow / network flaky | Narrate the saved transcript; `git switch demo/finished` to show results |
| Claude does something unexpected | Great teaching moment: `Esc` to interrupt, `Esc Esc` / `/rewind` to undo |
| A hook blocks something you didn't mean | `/hooks` to show it, explain exit code 2, then disable it in `.claude/settings.local.json` |
| Spec Kit install blocked | Switch to Option B (`/spec-feature` skill); it's already in `examples/` |
