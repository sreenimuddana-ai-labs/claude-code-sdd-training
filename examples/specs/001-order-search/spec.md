# Feature spec: Search orders by status and date range

- **Spec ID:** 001-order-search
- **Ticket:** PROJ-123 (example)
- **Status:** Approved

> Worked example. Replace with a real feature from your repo for the live demo.

## Problem & goal
Support agents can only look up an order by its ID. When a customer calls about "my recent
orders that are still pending", agents ask engineering to run SQL. We want agents to search
orders by customer, status and creation date range, page through the results, and see the
newest first.

## User stories
- **US-1 (P1):** As a support agent, I want to list a customer's orders filtered by status so that I can answer "where is my order" calls without engineering help.
  - *Acceptance:* Given customer C has 3 PENDING and 2 SHIPPED orders, when I search with customer C and status PENDING, then I get exactly the 3 PENDING orders, newest first.
- **US-2 (P2):** As a support agent, I want to restrict results to a date range so that I can find orders from "last week".
  - *Acceptance:* Given orders created on Mar 1, Mar 8 and Mar 15, when I search from Mar 5 to Mar 10, then I get only the Mar 8 order.

## Functional requirements
- **FR-1:** The system MUST allow searching orders by any combination of customer ID, one or more statuses, created-from date and created-to date. All filters are optional.
- **FR-2:** Results MUST be paginated, default page size 20, maximum 100.
- **FR-3:** Results MUST be sorted by creation time, newest first, unless another supported sort is requested.
- **FR-4:** An invalid status value or a from-date after the to-date MUST be rejected with a clear validation error.
- **FR-5:** Only users with the SUPPORT or ADMIN role MAY search orders.
- **FR-6:** Each result MUST include order ID, customer ID, status, total amount, currency and creation time.

## Non-functional requirements
- p95 response time < 300 ms for a customer with up to 10,000 orders.
- Every search is logged with the user ID and filters (no PII beyond the customer ID).

## Edge cases
- No filters at all (returns most recent orders, paged).
- Date range with from == to (inclusive whole day).
- Page beyond the last page (empty page, not an error).
- Page size 0, negative or > 100.
- Unknown customer ID (empty page, not 404).

## Out of scope
- Full-text search on product names.
- Exporting results to CSV.
- UI changes.

## Clarifications
- *Are date filters inclusive?* Yes, both ends inclusive, interpreted in UTC.
- *Multiple statuses?* Yes, `status=PENDING&status=PAID`.
