# Demo runbook

Run on a throwaway branch of a real Spring Boot repo. Every step lists **what to type**, **what
to point out**, and a **fallback**. Times are targets; trim the optional steps if you run long.

Conventions: `$` = your terminal. `>` = typed into Claude Code. `KIT` = where you cloned this repo.

## Before you start (off-screen, 5 min before)

```bash
$ cd ~/work/<repo>
$ git switch demo/claude-code-training && git status       # clean
$ ./mvnw -q -o test-compile                                 # warm the Maven cache
$ ls .claude CLAUDE.md 2>/dev/null                           # decide: start from nothing, or move existing files aside
```

If the repo already has a CLAUDE.md / `.claude/`, either show it as-is ("here's ours, let's
improve it") or move it aside for the demo (`git mv CLAUDE.md CLAUDE.md.bak`).

---

<a id="part-a"></a>
## Part A: Claude Code on our repo (16 min; A7 and A9 are optional if you're short on time)

### A1. Start, and show what's in context (1 min)

```bash
$ claude
```
```
> /context
```
**Point out:** the system prompt, tools, MCP tools and memory files each take space. Right now
there's no project memory. *(Maps to step 1 of the design flow.)*

Then `Shift+Tab` to show the modes. Current versions start in **auto** mode; for the demo,
**Accept edits** is a good middle ground: the room sees each command Claude wants to run.

### A2. `/init` → a real CLAUDE.md (3 min)

```
> /init
```
While it runs: "It's using the **Explore** subagent and Grep/Read tools: the agentic loop,
gathering context."

When it's done, open `CLAUDE.md` side by side with [`examples/CLAUDE.md`](examples/CLAUDE.md):
```
> Compare CLAUDE.md with KIT/examples/CLAUDE.md. Keep only what Claude couldn't infer from the
  code: exact test commands (one class, one method), our layering rule, Flyway immutability,
  generated code. Remove anything generic. Keep it under 80 lines.
```
**Point out:** short beats complete. Commit it: this file is for the whole team.

Optional (30 s): show that you can update memory in plain words:
`> Add to CLAUDE.md: always use ./mvnw, never mvn`, then `/memory` to open the file.

**Fallback:** `cp KIT/examples/CLAUDE.md .` and edit live.

### A3. A path-scoped rule (1 min)

```bash
$ mkdir -p .claude/rules && cp KIT/examples/.claude/rules/*.md .claude/rules/
```
Show `rest-controllers.md`'s `paths:` frontmatter. "This loads only when Claude touches a controller. That's how
you stop CLAUDE.md from growing forever."

### A4. Plan mode on a real change (3 min)

Pick a *small* real improvement in the repo (an endpoint that's missing validation, a missing
filter, a TODO). Press **Shift+Tab** until *plan mode*, then:

```
> Add <small change> to <Controller/endpoint>. Follow the style of <existing similar endpoint>.
  Done means <test class> covers the new behaviour and passes.
```
**Point out:**
- It reads but does not write (plan mode = read-only).
- Edit the plan before accepting it ("also add a 400 test").
- Accept → it implements and runs `./mvnw -q test -Dtest=…` itself. That's the *verify* step
  of the loop, possible only because CLAUDE.md told it the command.

Then show undo: **Esc Esc** → pick the checkpoint before the change → *Restore code*. "Checkpoints
are not git; they don't undo a DB write or a push."

**Fallback:** if it's slow, interrupt with **Esc** and say "this is exactly when you steer".
Rule from the official best practices: *watch the first minute; after two failed corrections,
`/clear` and write a better prompt instead of a third.*

### A5. Create a project skill (3 min)

```bash
$ mkdir -p .claude/skills && cp -r KIT/examples/.claude/skills/add-rest-endpoint .claude/skills/
```
Open `SKILL.md`. Walk through: `description` (how Claude decides to use it), `argument-hint`,
`$ARGUMENTS`, the `` !`git status --short` `` line (live data injected before Claude sees it),
`allowed-tools` (pre-approved test runs), and the supporting template file.

Better: have Claude tailor it to this repo:
```
> Look at .claude/skills/add-rest-endpoint/SKILL.md and templates/ControllerTest.java.
  Adapt both to this repo's real packages, base test classes, exception types and test
  fixtures. Keep the same structure.
```
Then run it:
```
> /add-rest-endpoint GET /api/<resource>/{id}/<sub-resource> returns <thing> for <resource>
```
(Let it get as far as the contract summary in step 2 and the first files; you don't need to
wait for the whole thing. Press **Esc** and move on if time is short.)

```
> /skills
```
**Point out:** skill vs CLAUDE.md: this loads only when needed. Skill vs a saved prompt: it has
files, arguments, tool permissions, and Claude can pick it up itself from the description.

### A6. Subagents (3 min)

```bash
$ mkdir -p .claude/agents && cp KIT/examples/.claude/agents/*.md .claude/agents/
```
Show `code-reviewer.md`: `tools` (no Edit/Write: least privilege), `model`, the system prompt.

First note the current usage:
```
> /context
```
Then run two in parallel to make the isolation visible:
```
> In parallel: use the codebase-explainer subagent to explain how <an existing feature> flows
  end to end, and the code-reviewer subagent to review the current diff.
```
**Point out:**
- Each runs in its **own context window**; you see their tool calls in the transcript, but only
  their summaries land in your conversation. Run `/context` again: it barely moved.
- `codebase-explainer` is on `haiku`: cheap model for read-only grunt work.
- The reviewer never saw *why* the code was written, which makes it a better reviewer.
- You can also `@`-mention a subagent to run it for one task.

### A7. Review the diff like a pro: `/diff` + `/code-review` triage (2 min)

Use the change from A4 (or A5). First, look at it yourself:
```
> /diff
```
Walk the room through the red-flag checklist: **unrequested changes**, **weakened or skipped
tests**, **new dependencies** in `pom.xml`, **hard-coded values**.

Then get a clean-context review:
```
> /code-review low
```
Triage the findings live into **Fix now / Ask why / Leave it**. Pick one "Fix now":
```
> Fix finding <n>. Run the affected tests and show me the output.
```
**Point out:** the reviewer never saw your conversation, so it isn't swayed by Claude's own
reasoning. Ask for *evidence*, not "done". And `/rewind` would undo the code, but not a
dependency install or a migration you ran.

### A8. Hooks: from request to guarantee (2 min)

```bash
$ mkdir -p .claude/hooks && cp KIT/examples/.claude/hooks/*.sh .claude/hooks/ && chmod +x .claude/hooks/*.sh
$ cp KIT/examples/.claude/settings.json .claude/settings.json      # or merge into your existing one
```
In Claude Code, `/hooks` to show them loaded. Then try to break a rule:
```
> Change the server port in src/main/resources/application-prod.yml to 9090
```
**Point out:** the `PreToolUse` hook exits 2 → the edit is blocked and Claude gets the reason.
No amount of prompt wording would *guarantee* that; the hook does. Same for an already-merged
Flyway migration.

Then show a **deny rule** (from the same `settings.json`):
```
> Read src/main/resources/application-prod.yml and tell me the DB host
```
Claude Code refuses the Read. Deny rules hold in every permission mode, auto included. "Claude
decides" vs "Claude Code enforces" in one minute.

Mention (don't wait for it): the `PostToolUse` hook formats every edited `.java` file; the `Stop`
hook won't let Claude finish while the module fails to compile.

**Fallback:** if `jq` is missing, show the scripts and settings and explain; install `jq` later.

### A9. Optional: package it as a plugin (1 min, only if ahead of time)

Show [`examples/team-java-plugin/`](examples/team-java-plugin/): the same skills, agents and hooks,
plus a `plugin.json` and `hooks/hooks.json`. Then:
```bash
$ claude --plugin-dir KIT/examples/team-java-plugin
> /skills          # skills now appear as /team-java:…
```
**Point out:** "read before you install": a plugin's hooks run with your privileges on every
matching tool call, and they stack with your own hooks.

### A10. Wrap Part A (30 s)

```bash
$ git status --short
```
"Everything we just added is in `.claude/` and `CLAUDE.md`: commit it, review it in a PR, and the
whole team gets the same setup. When a second repo wants it, that's a plugin." That's the
**explore → plan → code → verify → commit** workflow end to end.

---

<a id="part-b"></a>
## Part B: Spec-driven development on the same repo (10 min)

Pick **one** feature that is real but small (1–2 endpoints). Write its one-paragraph description
in advance (a Jira ticket text is perfect). `KIT/examples/specs/001-order-search/` shows what
the finished artifacts look like if you need a safety net.

Start a fresh context first: "new task, new context."
```
> /clear
```

Optional opener (1 min) if your feature is still fuzzy, straight from the official best practices:
```
> I want to <feature> but haven't thought it through. Interview me until you could write the
  spec, then write it to specs/<NNN-name>/spec.md.
```
Answer two or three of its multiple-choice questions, then continue with Option A or B.

### Option A: GitHub Spec Kit

Set up beforehand (it changes files, so do it on the branch, and commit before the session):
```bash
$ uv tool install specify-cli
$ specify init --here --force --integration claude
$ git add -A && git commit -m "chore: add spec kit"
```

Live:
```
> /speckit-constitution Principles: every endpoint has a @WebMvcTest and a service unit test;
  follow CLAUDE.md layering; no new dependencies without approval; Flyway migrations are immutable.
```
(Or show a pre-made constitution and skip this to save time.)

```
> /speckit-specify <paste the ticket paragraph: who, what, why. No tech.>
```
**Point out:** open the generated `spec.md`: user stories, testable FRs, edge cases,
`[NEEDS CLARIFICATION]` markers. No Spring anywhere: it's intent.

```
> /speckit-clarify
```
Answer one or two questions live.

```
> /speckit-plan Spring Boot <version>, existing <module> package, Spring Data JPA Specification
  for filters, Flyway for schema changes, tests per CLAUDE.md.
> /speckit-tasks
```
**Point out:** `plan.md` is where Spring shows up; `tasks.md` is small, ordered, testable steps.

```
> /speckit-implement      (stop it after the first task or two)
```

### Option B: plain Claude Code skill (no installs)

```bash
$ cp -r KIT/examples/.claude/skills/spec-feature .claude/skills/
```
```
> /spec-feature <paste the ticket paragraph>
```
It stops after each phase. Say `next` to move on, or edit the file first:
1. `spec.md` → show the FRs and `[NEEDS CLARIFICATION]` markers.
2. Clarify → answer a question live.
3. `plan.md` → note it used Explore to find the real packages first.
4. `tasks.md` → show the traceability table (every FR maps to a task).

Then implement one task:
```
> Implement T001 from specs/<NNN-name>/tasks.md. Run its verify command, tick it [x], then stop.
```

### Optional: research first, then spec (2 min, or as a take-home)

For a change that is mostly *investigation*, such as moving to Java 21 virtual threads, start
with a read-only research skill and feed its output into `/spec-feature`:
```bash
$ cp -r KIT/examples/.claude/skills/virtual-thread-audit .claude/skills/
```
```
> /virtual-thread-audit
```
It searches in two passes (open discovery, then a checklist with `file:line` evidence), writes
`specs/NNN-virtual-threads/research.md`, and **stops**. It never edits code: `Edit` is
disabled and a skill hook blocks any write except `research.md`.
Review the file, fix anything wrong, then:
```
> /clear
> /spec-feature Migrate to virtual threads. Use specs/NNN-virtual-threads/research.md as input.
```
**Point out:** the skills don't chain themselves. The human review between research and spec
is the checkpoint, and `research.md` is the hand-off, so a fresh session (or a colleague) can
pick it up. `spec-feature` reuses that folder and maps every Blocker/Must-fix finding to a task.

### Close the loop: review against the spec (both options, 2 min)

```
> Use the code-reviewer subagent to review the diff against specs/<NNN-name>/spec.md:
  mark each FR implemented / partial / missing, list gaps that affect correctness, skip style.
```
**Point out:** review is now "does it meet FR-3?", not "does it look OK?". The unfinished FRs
become the next tasks. A fresh session, or a colleague, can resume from `tasks.md` tomorrow.

---

## Reset after the session

```bash
$ git switch -              # leave the demo branch
$ git branch -D demo/claude-code-training   # if you don't want to keep it
```
Keep the parts worth keeping (CLAUDE.md, rules, skills, agents, hooks) and open a real PR for them.
