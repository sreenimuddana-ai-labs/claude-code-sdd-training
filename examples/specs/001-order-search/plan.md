# Implementation plan: Search orders by status and date range

- **Spec:** ./spec.md

## Summary
Add `GET /api/orders` with optional query filters, implemented with a Spring Data JPA
`Specification` so filters compose cleanly, returning `Page<OrderSummaryDto>`. Add a
composite index to keep the customer + status + date query fast.

## Affected code
| Area | Files / packages | Change |
|---|---|---|
| API | `orders/api/OrderController`, `OrderSearchRequest`, `OrderSummaryDto`, `OrderMapper` | New endpoint, request record, response DTO, mapper method |
| Service | `orders/service/OrderQueryService` | New `search(criteria, pageable)` |
| Persistence | `orders/persistence/OrderRepository`, `OrderSpecifications` | Extend `JpaSpecificationExecutor`, add specifications |
| DB | `db/migration/V<next>__order_search_index.sql` | Composite index |
| Security | `SecurityConfig` | Restrict to SUPPORT/ADMIN |

## API contract
`GET /api/orders?customerId=&status=&status=&createdFrom=YYYY-MM-DD&createdTo=YYYY-MM-DD&page=0&size=20&sort=createdAt,desc`

- 200: `Page<OrderSummaryDto>` `{ content: [{ id, customerId, status, totalAmount, currency, createdAt }], page: {…} }`
- 400: `ProblemDetail` for invalid status, from > to, size > 100
- 403: caller lacks role

## Data model & migration
No new columns. `CREATE INDEX idx_orders_customer_status_created ON orders (customer_id, status, created_at DESC);`

## Design decisions
| Decision | Chosen | Alternatives | Why |
|---|---|---|---|
| Dynamic filters | JPA `Specification` | Derived query per combination; Querydsl | Composes optional filters without a method explosion; no new dependency |
| Date type | `LocalDate` params, converted to UTC `Instant` range | `Instant` params | Matches how agents think; spec says whole days, UTC |
| Page size cap | `@Max(100)` on request + `spring.data.web.pageable.max-page-size=100` | Silent clamping | Spec FR-4 wants a clear error |

## Conventions check
Follows CLAUDE.md layering and DTO/mapper rules. No deviations.

## Test strategy
| Level | What | Class |
|---|---|---|
| Unit | Specification building, date-range conversion | `OrderSpecificationsTest` |
| Web slice | 200 paging/sorting, 400 cases, 403 | `OrderControllerSearchTest` |
| Repository | Filters combine correctly against real Postgres | `OrderRepositorySearchIT` |

## Risks & rollout
Index creation on a large table: use `CREATE INDEX CONCURRENTLY` in a non-transactional migration if the table is > 1M rows.
