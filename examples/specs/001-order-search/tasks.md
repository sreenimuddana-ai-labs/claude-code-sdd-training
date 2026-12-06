# Tasks: Search orders by status and date range

- **Spec:** ./spec.md · **Plan:** ./plan.md
- Legend: `[P]` = can run in parallel with other `[P]` tasks in the same phase.

## Phase 1: Data
- [ ] **T001** Add Flyway migration `V<next>__order_search_index.sql` with the composite index. *Verify:* `./mvnw -q test -Dtest=FlywayMigrationIT`

## Phase 2: Persistence & service
- [ ] **T002** Make `OrderRepository` extend `JpaSpecificationExecutor<Order>`; add `OrderSpecifications` (customer, statuses, created range). *Verify:* `./mvnw -q test -Dtest=OrderSpecificationsTest`
- [ ] **T003** [P] `OrderRepositorySearchIT` with Testcontainers covering FR-1, FR-3 and the edge cases. *Verify:* `./mvnw -q verify -Dit.test=OrderRepositorySearchIT`
- [ ] **T004** `OrderQueryService.search(criteria, pageable)`, read-only transaction, logs user + filters. *Verify:* `./mvnw -q test -Dtest=OrderQueryServiceTest`

## Phase 3: API
- [ ] **T005** `OrderSearchRequest` record with validation (from ≤ to, size ≤ 100), `OrderSummaryDto`, mapper method. *Verify:* `./mvnw -q test -Dtest=OrderSearchRequestTest`
- [ ] **T006** `GET /api/orders` in `OrderController` + springdoc annotations. *Verify:* `./mvnw -q test -Dtest=OrderControllerSearchTest`
- [ ] **T007** Restrict endpoint to SUPPORT/ADMIN. *Verify:* 403 test in `OrderControllerSearchTest`

## Phase 4: Polish
- [ ] **T008** Review the diff against spec.md with the `code-reviewer` subagent; fix must-fix items. *Verify:* `./mvnw -q verify`

## Traceability
| Requirement | Tasks |
|---|---|
| FR-1 | T002, T003, T006 |
| FR-2 | T005, T006 |
| FR-3 | T002, T003 |
| FR-4 | T005, T006 |
| FR-5 | T007 |
| FR-6 | T005 |
