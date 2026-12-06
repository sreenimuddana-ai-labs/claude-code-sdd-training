# 4. Best practices (recap ~3 min + Q&A; backup slides for questions)

Based on the official guide, [Best practices for Claude Code](https://code.claude.com/docs/en/best-practices),
plus the Claude Code 101 / Claude Code in Action courses, applied to a Spring Boot team.

The headline from the official page: **the defaults are good**. A new terminal or VS Code session
starts in auto mode, delegates to subagents when useful and compacts on its own. Setup pays off
only where your project has knowledge, rules or constraints Claude can't see from the code.

## When a session goes wrong, it's almost always one of four things

| Symptom | Cause | Fix |
|---|---|---|
| Built something different from what you meant, or rediscovers the same fact every session | Missing information it can't get from the repo | **Tell Claude what it can't see** (prompt, CLAUDE.md, rules, skills, tools) |
| Said "done" and it wasn't quite | No way to check its own work | **Give Claude a check to run** |
| Did something that must never happen, or skipped something that must always happen | A prompt can't guarantee either | **Enforce it** (hook, deny rule, sandbox, managed settings) |
| Right answer, but too much time, tokens or permission prompts | A default doesn't fit this task | **Change a default** (mode, effort, model, subagents) |

## 1. Tell Claude what it can't see

**Test before writing anything down:** *Could it find this by reading the code? Would it actually
go and look?* If both are yes, leave it out.

**Write specific prompts.** Name the file, describe the symptom, say what "fixed" looks like.

| Instead of | Try |
|---|---|
| "fix the order search bug" | "support reports `GET /api/orders?status=PAID` returns cancelled orders. Look at `OrderSpecifications`, write a failing `@DataJpaTest` that reproduces it, then fix it" |
| "add an export endpoint" | "follow the pattern in `CustomerExportController` and add CSV export for orders, streamed, max 50k rows. No new libraries" |

- Hand things over instead of describing them: `@path` for files, paste a screenshot, or pipe
  output in: `./mvnw test 2>&1 | tail -80 | claude -p "why is this failing?"`.
- Say **"be ambitious"** when you want the fuller version (edge cases, error states, follow-ons).
  Claude otherwise builds the smallest thing that satisfies the request.
- "think step by step" / "be thorough" are ordinary text, not switches. **Effort** is the control.
- Not sure what you want yet? **Brainstorm first**: "Interview me until you could write the spec,
  then write it to SPEC.md." Then start a *fresh* session to build from it. (This is SDD in miniature.)

**Keep CLAUDE.md short.** It should hold:
- How to confirm work: exact test / compile / lint commands, including one test class.
- Places where the code is misleading: a legacy package that's still live but must not be copied.
- Decisions not in the repo: which exception type to use, how deploys work, what needs migration review.
- Anything you've had to correct twice.

Not "our architecture and file layout": Claude reads the repo itself. `/init` drafts it, then you
mostly *delete* lines. `/doctor` suggests cuts; `/doctor prompt-audit` flags stale or
contradictory instructions; `/context all` confirms it loaded. Personal preferences go in
`CLAUDE.local.md` (gitignored). If a line keeps being ignored, adding IMPORTANT won't fix it:
the file is too long, or the line should be a hook.

**Scope rules** to part of the codebase with `.claude/rules/*.md` + `paths:`.

**Put team procedures in skills** (release, incident runbook, "how we write API docs"). Lighter
on context than CLAUDE.md. Side-effecting workflows get `disable-model-invocation: true`.

**Connect the tools.** A CLI is usually the easiest way in (`gh`, `aws`, `kubectl`; for an unknown
CLI, point Claude at `--help`). Use MCP for systems without a CLI and turn off servers you don't
need. For Java, a **code intelligence (LSP) plugin** lets Claude jump to definitions instead of
reading many files.

## 2. Give Claude a check to run

Claude stops when work *looks* done. Give it something that comes back pass/fail: a test class,
`./mvnw -q compile`, a script diffing output against a fixture, a screenshot of the UI. **The most
useful line in CLAUDE.md is the command that runs it.**

From "Claude decides" to "Claude Code enforces":
- **In the prompt:** "run `OrderSearchIT` after, keep going until it passes".
- **As a goal:** `/goal all tests in orders pass and the build compiles` (a separate model checks after every turn; mostly for long background runs).
- **As a `Stop` hook:** the turn can't end while the check fails (our `stop-compile-check.sh`).
- **By someone who didn't write it:** `/code-review`, a read-only reviewer subagent, or a second session.

Always ask for **evidence**: the command and its output. After it says done, `/verify` has
Claude build and run the app and look at the result.

**Review against the spec**, not "for bugs in general":
```text
use a subagent to review the order search diff against specs/001-order-search/spec.md, check every
requirement is implemented and the listed edge cases have tests, report gaps that affect correctness and skip style
```
Keep "skip style": a reviewer asked to find problems always finds *something*.

### Reviewing Claude's diff yourself

`/diff` (or your IDE) before you accept or commit. Red flags:

| Red flag | Why it matters |
|---|---|
| Changes you didn't ask for (refactors, renamed methods, "cleanups", a config value) | Bigger diff, hidden risk |
| Tests weakened, `@Disabled`, deleted, or assertions loosened to go green | The check no longer checks |
| New dependencies in `pom.xml` | Licensing, security, version conflicts |
| Hard-coded values (URLs, IDs, credentials, `localhost`) | Breaks in other environments; security |
| Swallowed exceptions, broad `catch (Exception e)` | Hides failures |

Triage review findings into **Fix now / Ask why / Leave it**. To "ask why", quote the finding back
and ask Claude to check again: reviewers reading cold can be wrong. Re-review if a fix grows large.
Use human + Claude review when a change is bigger than you can hold in your head, touches something
sensitive, or before handing it to a teammate.

Ship: ask Claude to commit with a Conventional Commit message and open a PR (some plugins add a
`/commit-push-pr`-style skill). Later, `claude --from-pr <number>` finds the sessions linked to that PR.

## 3. Enforce the rules that can't have exceptions

**Deterministic vs non-deterministic.** Your prompt, CLAUDE.md and skills are read by the *model*,
which usually follows them. Hooks, deny rules, the sandbox and managed settings are applied by the
*harness*, every time.

| | Claude decides | Claude Code enforces |
|---|---|---|
| What to do | prompt, CLAUDE.md, skills | hooks; skills only you can start |
| What it can touch | auto mode's classifier | deny rules, sandbox, managed settings |
| When it's done | asking for evidence, `/goal`, `/code-review` | tests, `Stop` hook, CI |
| How much it spends | effort, its own pace | `--max-turns`, `--max-budget-usd`, spend limits |
| Last word | Claude's summary | branch protection, a human approving the merge |

- **Hooks**: `command`, `http` or `mcp_tool` hooks are deterministic; `prompt`/`agent` hooks ask
  another model, so they aren't. Add `onFailure: "block"` when a crashed hook should also stop the
  action (e.g. a secrets scanner). You can ask Claude: "write a hook that blocks edits to
  `src/main/resources/db/migration`".
- **Permission rules**: `deny` holds in *every* mode, including auto. Use `ask` for things like
  `Bash(git push *)`. Rules match tool calls, not intent: a `Read(./.env)` deny also covers
  `cat .env`, but not a script that opens the file.
- **Sandbox** (`/sandbox`): OS-level limits on the file and network access of Claude's shell
  commands; picks up your deny rules. For anything security-related, use both.
- **Auto mode is a classifier, not a rule.** "Never" belongs in deny rules or hooks.
- **Who it applies to:** `.claude/settings.local.json` / `~/.claude/settings.json` = you;
  `.claude/settings.json` = everyone in the repo (allow rules wait for each person's trust dialog);
  managed settings = the organization, can't be overridden.
- **Keep the enforced set small.** Forty hooks means most are preferences Claude could weigh itself.

## 4. Change a default (only when a task costs too much)

Start with **`/usage`** to see where time and tokens went.

- **Permission mode**: Manual is safe but you start approving without reading; `bypassPermissions`
  only belongs in a disposable container. **Auto** sits between: a classifier blocks risky things
  (`curl | bash`, prod deploys and migrations, force pushes, data sent out, actions driven by content
  Claude read). Blocks show in `/permissions` → Recently blocked. Routine things it keeps blocking:
  describe your trusted infra in `autoMode` in `~/.claude/settings.json` (keep `"$defaults"`).
  Too many prompts in Manual: `/fewer-permission-prompts`.
- **Effort** (default `medium`): `/effort high`/`xhigh` for bugs in code you didn't write, flaky
  tests, schema changes with many readers. `low` for quick back-and-forth. `max` only for hard
  unattended problems. One tricky turn: `ultrathink`.
- **Model**: Opus handles most coding; Sonnet is cheaper on routine work; Haiku for simple subagents.
- **Subagents cost tokens**, and a fresh one has to re-gather context, so it can be *slower*. Worth
  it for: parallel work, keeping long output (full test runs, wide searches) out of your session,
  an independent reviewer, fewer tools (`tools: Read, Grep, Glob` = a reviewer that *can't* edit).
  They don't give a smarter answer. Use `model: haiku` for simple jobs and ask for short summaries.
- **Cost & context**: `/clear` between unrelated tasks (`/clear order-search` names the old
  session); `/compact <focus>` on long ones (itself a big request); watch background work (`/loop`,
  `/goal`, subagents).

## 5. Steer the session

**Watch the first minute. `Esc` the moment it drifts. After two failed corrections, `/clear` and
write a better prompt instead of a third.** A third correction just adds to a conversation that
already contains two failed attempts.

- `Esc`: stop and redirect, keeping the work so far.
- `Esc Esc` / `/rewind`: roll back code and/or conversation, so trying the bolder approach first is low-risk.
  Checkpoints only cover files Claude edited with its own file tools; files changed by a Bash command
  (a formatter, `sed`, an install) aren't restored. Use alongside git.
- `/btw <question>`: quick side question, not added to history.
- Multi-day work: `/rename order-search`, later `claude --resume order-search`.

## 6. Let Claude run without you

Before a run goes unattended, answer five questions:
1. **Does it know what done looks like?** A spec, a goal, a failing test to turn green.
2. **Can it check its own work?** Tests, a `Stop` hook, a review step.
3. **What may it touch?** Permission rules, `dontAsk`, sandbox, a worktree, one branch.
4. **What stops it?** `--max-turns`, `--max-budget-usd`, a spend limit.
5. **Where does the result go and who signs off?** A PR, and a person approving the merge.

Tools for it:
- **Headless**: `claude -p "…" --allowedTools "Read,Edit,Bash(./mvnw -q test *)" --permission-mode dontAsk --max-turns 20 --output-format json`.
  Try on three items first, fix the prompt, then run the rest.
- **On a schedule / event**: `/loop 15m check CI on this branch, fix and push if red` (in-session);
  `/schedule` for cloud scheduled tasks. Protect `main` with a branch rule first.
- **In parallel**: `claude -w feature-x` starts a session in its own git worktree (list gitignored
  files it needs in `.worktreeinclude`); `/batch` splits a big mechanical change (e.g. "migrate every
  controller to ProblemDetail") into units, each in its own worktree and PR.
- **GitHub**: `/install-github-app` for `@claude` in issues/PRs and automatic PR review.
- A **second session** is the easiest independent reviewer.

## 7. What you can stop doing

| Old advice | Why it's gone |
|---|---|
| Manage the context window aggressively | Most current models have a 1M-token window and compaction is automatic. Still `/clear` between tasks: focused context is better and cheaper. |
| IMPORTANT / ALL CAPS on rules Claude misses | Current models follow plain lines; emphasis makes them over-apply. Must-hold rule → hook/deny. Lost line → shorter file. |
| Use subagents to protect your context | Rarely the problem now. Use them for parallelism, noisy output, independent review. |
| Delegate to a subagent for a better answer | Same model, same task, same answer. A *fresh reviewer* is what helps. |
| "think hard", "be thorough" | Effort is the control; `ultrathink` for one turn. |
| "Keep going, don't be lazy" | Causes over-work. Give it a check to pass; for unattended runs use `/goal` or a `Stop` hook. |
| Describe architecture and file layout in CLAUDE.md | Claude reads the repo. Only write what isn't there. |

## Anti-patterns to call out

- One giant prompt for a whole feature with no plan, no spec and no test command.
- A 600-line CLAUDE.md copied from the internet, or one that re-describes the package layout.
- A third and fourth correction in the same polluted session instead of `/clear` + a better prompt.
- Accepting "all tests pass" without checking whether the tests were changed to pass.
- Skills with vague descriptions ("helper for stuff"), so they never trigger.
- Installing plugins or MCP servers without reading what they run.
- Unattended runs with no definition of done, no cap and no human sign-off.

## Prompt patterns that work

```text
Explain how order pricing works end to end, starting from OrderController. Don't change anything.

I want to add rate limiting to the public API but haven't thought it through. Interview me until
you could write the spec, then write it to specs/002-rate-limit/spec.md.

/plan Add <X>. Follow the style of <ExistingClass>. Done = <tests> pass and <behaviour>. Be ambitious:
validation errors, empty results and paging limits, not just the happy path.

Implement the plan. After each step run ./mvnw -q test -Dtest=<Test> and fix failures.
Show me the final command output.

Use a subagent to review the diff against specs/<feature>/spec.md: check every requirement is
implemented and every edge case has a test. Report gaps only; skip style.
```
