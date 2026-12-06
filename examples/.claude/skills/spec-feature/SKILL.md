---
name: spec-feature
description: Spec-driven development workflow. Turns a feature idea or ticket into specs/NNN-name/spec.md, plan.md and tasks.md with a human review between each step. Use when starting a new feature that spans more than a couple of files, or when asked to "write a spec".
argument-hint: "[feature idea or ticket text]"
disable-model-invocation: true
---

# Spec-driven feature workflow

Feature request: $ARGUMENTS

Existing specs:
!`ls specs 2>/dev/null || echo "(none yet)"`

Work through the phases below **one at a time**. At the end of each phase, show me a short
summary and the file path, then **stop and wait** for "next", or for my edits. Never skip ahead
to code.

## Phase 1: Specify (WHAT and WHY, no technology)
- Pick the next number `NNN` and a short kebab-case name; create `specs/NNN-name/`.
- Write `spec.md` from [templates/spec-template.md](templates/spec-template.md).
- Requirements must be testable (`FR-1: The system MUST…`). No class names, frameworks or SQL.
- Mark anything unclear as `[NEEDS CLARIFICATION: question]`. Max 5.

## Phase 2: Clarify
- Ask me the `[NEEDS CLARIFICATION]` questions one at a time, each with a recommended answer.
- Record answers in a `## Clarifications` section and remove the markers.

## Phase 3: Plan (HOW)
- Explore the codebase first (use the Explore subagent for broad searches) to find the feature
  package, similar endpoints, entities and test setup.
- Write `plan.md` from [templates/plan-template.md](templates/plan-template.md): affected
  modules, API contract, data model and migration, design decisions with alternatives, test
  strategy, risks. Check it against CLAUDE.md conventions and call out any deviation.

## Phase 4: Tasks
- Write `tasks.md` from [templates/tasks-template.md](templates/tasks-template.md).
- Each task: one small, independently testable change, with the test command that proves it.
  Order: migration/entities → repository → service → API → docs. Mark parallel-safe tasks `[P]`.
- Every FR in the spec must map to at least one task. Add a traceability table.

## After Phase 4
Tell me how to implement: "Implement T001 from specs/NNN-name/tasks.md", one task at a time,
and suggest using the `code-reviewer` subagent to review the diff against `spec.md` at the end.
