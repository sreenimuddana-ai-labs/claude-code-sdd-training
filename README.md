# Claude Code & Spec-Driven Development: 60-minute knowledge share

A ready-to-run training kit for a Java / Spring Boot team that already uses Claude Code
but wants to understand **how it works, how to extend it (CLAUDE.md, rules, skills,
subagents, hooks, MCP, plugins), when to use which, and how to do spec-driven development
with it**.

Everything was checked against the official Claude Code docs (code.claude.com/docs) and
GitHub Spec Kit docs in December 2026. Claude Code ships often: run `claude update` and
skim `/release-notes` the day before the session.

## What's in this repo

| Path | What it is | Use it for |
|---|---|---|
| [`SESSION-PLAN.md`](SESSION-PLAN.md) | Minute-by-minute agenda, learning goals, prep checklist | Your run sheet on the day |
| [`content/`](content/) | Speaker notes for each section | Read before presenting; source for the slides |
| [`slides/slides.md`](slides/slides.md) | Slide deck in Marp Markdown | Present as-is, or export to PPTX/PDF |
| [`DEMO-RUNBOOK.md`](DEMO-RUNBOOK.md) | Step-by-step live demo with exact prompts | Follow live on your work repo |
| [`examples/`](examples/) | Ready-to-copy CLAUDE.md, rules, skills (incl. a read-only `virtual-thread-audit` research skill), subagents, hooks, spec, and a `team-java` plugin skeleton | Drop into the demo repo (or show as "finished" versions) |
| [`PREPARE-WITH-CLAUDE.md`](PREPARE-WITH-CLAUDE.md) | A prompt for Claude Code on your work laptop | Tailor every example to your real repo in ~10 minutes |
| [`CHEATSHEET.md`](CHEATSHEET.md) | One-page handout | Share with attendees after the session |
| [`scripts/install-examples.sh`](scripts/install-examples.sh) | Copies `examples/` into a target repo | Fast reset before / during the demo |

## Quick start on your work laptop

```bash
# 1. Get the kit
git clone <this-repo-url> ~/claude-code-sdd-training

# 2. Go to the Spring Boot repo you will demo on, and make a throwaway branch
cd ~/work/<your-spring-boot-repo>
git switch -c demo/claude-code-training

# 3. Let Claude Code tailor the examples to this repo (see PREPARE-WITH-CLAUDE.md)
claude --add-dir ~/claude-code-sdd-training
#   then paste the prompt from PREPARE-WITH-CLAUDE.md

# 4. Rehearse DEMO-RUNBOOK.md once end to end, then reset:
git stash -u   # or: git reset --hard && git clean -fd  (on the demo branch only)
```

To present the slides:

```bash
npx @marp-team/marp-cli slides/slides.md --pptx      # PowerPoint
npx @marp-team/marp-cli slides/slides.md --pdf       # PDF
npx @marp-team/marp-cli -s slides/                   # live preview server
```

Or open `slides/slides.md` in VS Code with the "Marp for VS Code" extension.

## Two ways to run the spec-driven part

1. **With GitHub Spec Kit** (`/speckit-specify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement`).
   Needs Python 3.11+ and `uv` on the work laptop. Best if you want to show the "official" toolkit.
2. **With a plain Claude Code skill** (`/spec-feature`, in `examples/.claude/skills/spec-feature/`).
   No installs. Shows that SDD is a *practice*, and that skills are how you package a practice.

The runbook covers both; pick one before the session (Option B is the safer live demo
if installs are locked down at work).

## Don't leak work code

This kit is generic. Keep your tailored CLAUDE.md, skills and specs in your **work** repo,
not in this personal repo.
