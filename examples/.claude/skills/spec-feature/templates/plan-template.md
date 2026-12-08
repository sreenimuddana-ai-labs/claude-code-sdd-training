# Implementation plan: <Feature name>

- **Spec:** ./spec.md · **Research:** ./research.md (if present)

## Summary
<2–3 sentences: the approach.>

## Affected code
| Area | Files / packages | Change |
|---|---|---|

## API contract
<method, path, params with validation, request/response JSON, status codes>

## Data model & migration
<entities, columns, indexes, `V<next>__<desc>.sql`; or "no schema change">

## Design decisions
| Decision | Chosen | Alternatives considered | Why |
|---|---|---|---|

## Conventions check
<Confirm alignment with CLAUDE.md; list any deviation and why.>

## Test strategy
| Level | What | Class |
|---|---|---|
| Unit | | |
| Web slice (`@WebMvcTest`) | | |
| Repository (`@DataJpaTest` + Testcontainers) | | |

## Risks & rollout
<performance, backwards compatibility, feature flag, data backfill>
