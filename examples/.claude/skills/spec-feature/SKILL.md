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

Research notes waiting for a spec:
!`ls specs/*/research.md 2>/dev/null || echo "(none)"`

Work through the phases below **one at a time**. At the end of each phase, show me a short
summary and the file path, then **stop and wait** for "next", or for my edits. Never skip ahead
to code.

## Input: research.md (optional)
If the request names a `research.md`, or a folder listed above under "Research notes" clearly
matches this feature (for example one written by `/virtual-thread-audit`), **reuse that folder**
instead of creating a new one, and read `research.md` fully before Phase 1. Treat it as
reviewed input:
- Its findings (`VT-01`, `R-1`…) and "Suggested scope" seed the requirements. Don't redo the
  discovery it already did; only explore to fill gaps it marks "not verified".
- Its open questions become `[NEEDS CLARIFICATION]` markers unless already answered.
- Link it from every file you write (`- **Research:** ./research.md`).

## Phase 1: Specify (WHAT and WHY, no technology)
- Pick the next number `NNN` and a short kebab-case name; create `specs/NNN-name/`
  (or reuse the research folder, see above).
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
- With a `research.md`: say how each Blocker / Must-fix finding is handled (or why it's
  deferred), citing its ID.

## Phase 4: Tasks
- Write `tasks.md` from [templates/tasks-template.md](templates/tasks-template.md).
- Each task: one small, independently testable change, with the test command that proves it.
  Order: migration/entities → repository → service → API → docs. Mark parallel-safe tasks `[P]`.
- Every FR in the spec must map to at least one task. Add a traceability table.
- With a `research.md`: every Blocker / Must-fix finding must map to a task or to an explicit
  "out of scope" line in the spec.

## After Phase 4
Tell me how to implement: "Implement T001 from specs/NNN-name/tasks.md", one task at a time,
and suggest using the `code-reviewer` subagent to review the diff against `spec.md` at the end.
