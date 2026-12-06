---
paths:
  - "src/test/**/*.java"
---
# Test rules

- JUnit 5 + AssertJ (`assertThat`), not Hamcrest or JUnit asserts.
- One behaviour per test; name `methodUnderTest_condition_expectedResult`.
- Use test data builders in `src/test/java/**/fixtures/` instead of large inline setups.
- No `Thread.sleep`; use Awaitility for async behaviour.
- Repository tests use Testcontainers (`@Testcontainers` + the shared `PostgresContainerConfig`), not H2.
