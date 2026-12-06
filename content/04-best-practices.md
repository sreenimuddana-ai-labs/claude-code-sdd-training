# 4. Best practices (recap, ~3 min + Q&A)

## The ten that matter most

1. **Explore → plan → code → verify → commit.** Ask Claude to read the relevant code first ("don't
   change anything yet"), then plan (plan mode or a spec), then code, then run the checks, then
   commit with a clear message. Reviewing a plan is far cheaper than reviewing a wrong diff.
   State the **success criteria** up front: which tests pass, what the endpoint returns. Give it
   **tools** to check its own work (a test suite you trust, a browser/Playwright MCP for UI).
2. **Give Claude a check it can run.** `./mvnw -q test -Dtest=…`, a compile, a curl against the
   running app. Put the exact command in CLAUDE.md. Ask for *evidence* (the command and its
   output), not "all tests pass".
3. **Be specific in prompts.** Name the class, the endpoint, the existing example to copy, and
   what "done" means. "Like `CustomerController#search`" beats a paragraph of description.
4. **Keep CLAUDE.md short and true.** < 200 lines, only what Claude can't infer. You can start
   without one and run `/init` once you see recurring corrections. When Claude repeats a mistake,
   ask it: "save that fix to CLAUDE.md". Prune quarterly (`/doctor` helps).
5. **Guidelines in CLAUDE.md, guarantees in hooks/deny rules.** Secrets, prod config, merged
   Flyway migrations, formatting: enforce, don't ask.
6. **Manage context.** `/compact <focus>` to keep going on the *same* feature, `/clear` when you
   start a *new* one, `/context` to see what's heavy. Be specific so Claude reads less, push
   exploration into subagents, and disable MCP servers you aren't using (`/mcp`). For tools like
   GitHub or AWS, a CLI Claude already knows (`gh`, `aws`) often costs less context than an MCP server.
7. **Course-correct early.** `Esc` to interrupt the moment it heads the wrong way; `Esc Esc` /
   `/rewind` to undo. Don't let it dig a deeper hole.
8. **Fresh eyes for review.** `/code-review`, or a reviewer subagent, reviews the diff without
   the reasoning that produced it. Review *against the spec* and say "skip style".
9. **Turn repetition into assets.** Third time you type the same prompt → skill. Second repo
   needs it → plugin. Commit `.claude/` so the team improves it together.
10. **You own the merge.** Read every diff. Claude Code is a very fast pair, not a reviewer of
    its own work. Normal PR review and CI still apply.

## Reviewing Claude's changes

**Look at the diff** with `/diff` (or your IDE's diff view) before you accept or commit. Look
especially for:

| Red flag | Why it matters |
|---|---|
| Changes you didn't ask for (refactors, renamed methods, "cleanups") | Bigger diff, hidden risk, noisy PR |
| Tests that were weakened, `@Disabled`, deleted, or assertions loosened to go green | The check that proves the work no longer checks it |
| New dependencies in `pom.xml` | Licensing, security, version conflicts |
| Hard-coded values (URLs, IDs, credentials, magic numbers, test data in main code) | Breaks in other environments; security |
| Swallowed exceptions or broad `catch (Exception e)` | Hides failures |

**Get a second opinion with clean context:** `/code-review` (add a level such as `low` or `high`)
or the checked-in read-only `code-reviewer` subagent. Neither saw the reasoning that produced the code.

**Triage findings into three buckets**, don't blindly fix everything:
- **Fix now**: real bugs, spec gaps, security issues.
- **Ask why**: surprising choices; ask Claude to explain before changing.
- **Leave it**: style nits or hypothetical cases. Reviewers always find *something*.

When you ask for a fix, ask for **evidence**: "fix it, run the tests, and show me the output".

**Undo:** `Esc Esc` / `/rewind` restores code and conversation, but not shell side effects such as
a dependency install, a DB migration you ran or a `git push`.

**Ship:** ask Claude to commit with a Conventional Commit message and open a PR (some plugins add
a `/commit-push-pr`-style skill). Later, `claude --from-pr <number>` finds the sessions linked
to that PR so you can pick up review comments with full context.

## Anti-patterns to call out

- One giant prompt for a whole feature with no plan and no tests.
- A 600-line CLAUDE.md copied from the internet.
- "IMPORTANT: NEVER…" repeated five times instead of a hook.
- Letting a session run for hours across unrelated tasks (context rot).
- Skills with vague descriptions ("helper for stuff"), so they never trigger.
- Subagents for tiny tasks (they cost tokens and lose your context).
- Connecting every MCP server you can find. Each one adds surface area and context; use approved ones.
- Accepting a green test run without checking whether Claude changed the tests to make it green.

## Prompt patterns that work

```text
Explain how <feature> works end to end, starting from <Controller>. Don't change anything.

/plan Add <X>. Follow the style of <ExistingClass>. Done = <tests> pass and <behaviour>.

Implement the plan. After each step run ./mvnw -q test -Dtest=<Test> and fix failures.
Show me the final command output.

Use a subagent to review the diff against specs/<feature>/spec.md: check every
requirement is implemented and every edge case has a test. Report gaps only; skip style.
```
