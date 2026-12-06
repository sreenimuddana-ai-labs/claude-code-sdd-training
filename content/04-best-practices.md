# 4. Best practices (recap, ~3 min + Q&A)

## The ten that matter most

1. **Explore → plan → code → verify.** Use plan mode (or a spec) for anything touching more than
   a couple of files. Reviewing a plan is 10× cheaper than reviewing a wrong diff.
2. **Give Claude a check it can run.** `./mvnw -q test -Dtest=…`, a compile, a curl against the
   running app. Put the exact command in CLAUDE.md. Ask for *evidence* (the command and its
   output), not "all tests pass".
3. **Be specific in prompts.** Name the class, the endpoint, the existing example to copy, and
   what "done" means. "Like `CustomerController#search`" beats a paragraph of description.
4. **Keep CLAUDE.md short and true.** < 200 lines, only what Claude can't infer. When Claude gets
   something wrong twice, add a line. Prune quarterly (`/doctor` helps).
5. **Guidelines in CLAUDE.md, guarantees in hooks/deny rules.** Secrets, prod config, merged
   Flyway migrations, formatting: enforce, don't ask.
6. **Manage context.** `/clear` between unrelated tasks, `/compact <focus>` in long ones, `/context`
   to see what's heavy. Push exploration into subagents.
7. **Course-correct early.** `Esc` to interrupt the moment it heads the wrong way; `Esc Esc` /
   `/rewind` to undo. Don't let it dig a deeper hole.
8. **Fresh eyes for review.** `/code-review`, or a reviewer subagent, reviews the diff without
   the reasoning that produced it. Review *against the spec* and say "skip style".
9. **Turn repetition into assets.** Third time you type the same prompt → skill. Second repo
   needs it → plugin. Commit `.claude/` so the team improves it together.
10. **You own the merge.** Read every diff. Claude Code is a very fast pair, not a reviewer of
    its own work. Normal PR review and CI still apply.

## Anti-patterns to call out

- One giant prompt for a whole feature with no plan and no tests.
- A 600-line CLAUDE.md copied from the internet.
- "IMPORTANT: NEVER…" repeated five times instead of a hook.
- Letting a session run for hours across unrelated tasks (context rot).
- Skills with vague descriptions ("helper for stuff"), so they never trigger.
- Subagents for tiny tasks (they cost tokens and lose your context).
- Connecting every MCP server you can find. Each one adds surface area; use approved ones.

## Prompt patterns that work

```text
Explain how <feature> works end to end, starting from <Controller>. Don't change anything.

/plan Add <X>. Follow the style of <ExistingClass>. Done = <tests> pass and <behaviour>.

Implement the plan. After each step run ./mvnw -q test -Dtest=<Test> and fix failures.
Show me the final command output.

Use a subagent to review the diff against specs/<feature>/spec.md: check every
requirement is implemented and every edge case has a test. Report gaps only; skip style.
```
