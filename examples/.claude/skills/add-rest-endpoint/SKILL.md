---
name: add-rest-endpoint
description: Add or change a REST endpoint in this Spring Boot service following team conventions (controller → service → repository, request/response DTOs, MapStruct mapper, validation, error handling, tests). Use when asked to add, extend or modify an API endpoint.
argument-hint: "[METHOD] [path] [what it does]"
allowed-tools: Bash(./mvnw -q test *) Bash(./mvnw -q compile *)
---

# Add a REST endpoint

Request: $ARGUMENTS

Current branch and uncommitted changes:
!`git status --short`

## Steps

1. **Find the pattern to copy.** Locate the feature package this endpoint belongs to and the
   closest existing endpoint (same resource, or same HTTP method elsewhere). Read its controller,
   service, DTOs, mapper and tests. Follow that style rather than inventing a new one.
2. **Confirm the contract** in 3–5 lines before writing code: method, path, request/query params
   with validation, response body, status codes (success, 400, 404, 409 as relevant).
   If anything is ambiguous, ask me instead of guessing.
3. **Implement bottom-up**:
   - Repository method (derived query or `@Query`); add a Flyway migration only if the schema changes
     (new `V<next>__<desc>.sql`, never edit an existing one).
   - Service method: `@Transactional(readOnly = true)` for reads; throw the existing domain
     exceptions (e.g. `NotFoundException`) rather than returning null.
   - Request/response DTOs as records with Jakarta validation annotations.
   - MapStruct mapper method.
   - Controller method: thin, `@Valid`, springdoc `@Operation`.
4. **Tests** (use [templates/ControllerTest.java](templates/ControllerTest.java) as the shape):
   - `@WebMvcTest`: happy path, validation error → 400 `ProblemDetail`, not found → 404.
   - Service unit test for each business rule.
5. **Verify**: run `./mvnw -q test -Dtest=<NewControllerTest>,<ServiceTest>` and fix until green.
   Then `./mvnw -q compile` for the whole module.
6. **Report**: list the files changed, paste the final test command and its output, and show an
   example `curl` for the new endpoint.

Do not commit. Do not touch unrelated files.
