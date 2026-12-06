# Tailor this kit to your repo with Claude Code (≈10 min)

Run this on your **work laptop**, in the Spring Boot repo you'll demo on, on a throwaway branch.

```bash
cd ~/work/<repo>
git switch -c demo/claude-code-training
claude --add-dir ~/claude-code-sdd-training
```

Then paste this prompt (enter plan mode first with Shift+Tab, so you can review before anything is written):

```text
I'm preparing a live Claude Code training demo on this repository. A generic training kit is at
~/claude-code-sdd-training (read README.md, DEMO-RUNBOOK.md and everything under examples/).

Please:
1. Explore this repo (use the Explore subagent) and summarise: build tool and wrapper, Java and
   Spring Boot versions, module/package layout, persistence (JPA/JDBC, Flyway/Liquibase), test
   stack (JUnit, Testcontainers, base test classes, fixtures), formatter (Spotless etc.),
   exception handling, security, and any generated code.
2. Produce tailored copies of the kit's examples for THIS repo, written to
   ~/claude-code-sdd-training-tailored/ (not into this repo yet):
   - CLAUDE.md: real commands, real packages, real gotchas. Under 100 lines.
   - .claude/rules/*.md with `paths:` globs that match this repo's real layout.
   - .claude/skills/add-rest-endpoint/ adapted to real base classes, exception types and fixtures.
   - .claude/skills/spec-feature/ unchanged unless something conflicts with this repo.
   - .claude/agents/*.md with checks relevant to this stack.
   - .claude/hooks/ and settings.json: protected paths that exist here; the formatter we actually
     use (or remove format-java.sh if none); a Stop hook command that compiles this repo quickly.
3. Suggest 3 candidate small changes for demo step A4 (plan mode) and 3 candidate features for
   Part B (spec-driven), each doable in under an hour, with the files they'd touch.
4. List anything in DEMO-RUNBOOK.md that won't work as written in this repo, and how to adjust it.

Don't modify any file in this repository.
```

Review the tailored files, then rehearse [DEMO-RUNBOOK.md](DEMO-RUNBOOK.md) using
`~/claude-code-sdd-training-tailored/` wherever it says `KIT/examples/`.

> Keep tailored files (they contain work details) on the work laptop. Don't push them to this personal repo.
