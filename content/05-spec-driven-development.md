# 5. Spec-driven development (5 min talk + 10 min demo)

## What it is

**Spec-driven development (SDD)**: before any code, you and the agent write down *what* to
build and *why* (the spec), then *how* (the plan), then *in what steps* (the tasks), and only
then implement, task by task, checking back against the spec.

The spec becomes the source of truth. Code is regenerated or changed *from* it, and reviewed
*against* it.

## Why it matters with agents

| "Vibe coding" (one big prompt) | Spec-driven |
|---|---|
| Intent lives in a chat message that gets compacted away | Intent lives in a file in the repo, reviewed like code |
| Claude fills gaps with guesses; you find out in the diff | Gaps surface as questions *before* code (`clarify`) |
| Review = "does this diff look right?" | Review = "does this diff satisfy requirement FR-3?" |
| Hard to hand over or resume | Anyone (human or a fresh session) can pick up `tasks.md` |
| Big, tangled diffs | Small, ordered tasks with tests per task |

It maps directly onto the agentic loop: **spec + plan = deliberate context gathering**,
**tasks + implement = controlled action**, **tests + review against spec = verification**.

## The artifacts

```
specs/001-order-search/
├── spec.md      WHAT & WHY: user stories, functional requirements (FR-1…), acceptance
│                criteria, edge cases, out of scope. No tech choices.
├── plan.md      HOW: architecture, endpoints, data model, libraries, test strategy,
│                risks. Checked against the project "constitution".
└── tasks.md     STEPS: small, ordered, testable tasks (T001…), [P] = can run in parallel.
```

Plus, once per repo, a **constitution**: the non-negotiable principles (e.g. "every endpoint
has an integration test", "no new dependencies without approval"). In plain Claude Code this
overlaps with CLAUDE.md.

**Humans review at every arrow**: spec → (review) → plan → (review) → tasks → (review) → implement.

## Tooling options

### A. GitHub Spec Kit (open source, works with Claude Code)

```bash
uv tool install specify-cli                 # needs Python 3.11+ and uv
cd <existing-repo>                           # on a clean branch: commit or stash first
specify init --here --force --integration claude   # adds .specify/ and .claude/skills/speckit-*/
git diff --stat                              # review what it added
#   (new project instead: specify init my-project --integration claude)
```

Then inside Claude Code:

| Command | Produces |
|---|---|
| `/speckit-constitution <principles>` | Project principles (once per repo) |
| `/speckit-specify <what & why>` | `spec.md` (+ requirements checklist) |
| `/speckit-clarify` | Asks targeted questions, records answers in the spec |
| `/speckit-plan <tech choices>` | `plan.md` and design artifacts |
| `/speckit-tasks` | `tasks.md`, dependency-ordered |
| `/speckit-analyze` | Read-only consistency check across spec / plan / tasks |
| `/speckit-implement` | Executes the tasks |
| `/speckit-converge` | Compares the code with spec/plan/tasks, appends missed work to `tasks.md` |

Notice: Spec Kit's commands *are Claude Code skills* (`.claude/skills/speckit-*/SKILL.md`).
SDD tooling is just the extension mechanism from section 3, packaged.

### B. Plain Claude Code: a `/spec-feature` skill (no installs)

[`examples/.claude/skills/spec-feature/`](../examples/.claude/skills/spec-feature/) is a single
skill with three templates. It runs specify → clarify → plan → tasks with a human checkpoint
between each, writing to `specs/NNN-feature/`. Then implement with:

```text
Implement T001 from specs/001-order-search/tasks.md. Run its tests. Tick it off. Stop.
```

### Other tools in the space (for Q&A)

AWS Kiro (spec-first IDE), Tessl, OpenSpec and similar. Same idea: requirements → design →
tasks → code.

## When *not* to use SDD

Typos, one-file bug fixes, spikes and throwaway prototypes. Use plan mode instead. SDD pays off
for features that span layers, take more than an hour, or will be handed over.

## Speaker notes

- Land: **"A spec is a prompt you can review, version and reuse."**
- Point out that the spec has *no* Spring in it: it's the business intent; Spring shows up in
  the plan. That separation is what lets you review each on its own terms.
