---
paths:
  - "src/main/java/**/api/**/*.java"
  - "src/main/java/**/controller/**/*.java"
---
# REST controller rules

- Controllers are thin: validate input, call one service method, map the result to a DTO.
- Return `ResponseEntity<T>` only when the status code varies; otherwise return the DTO.
- Use `@Valid` on request bodies and `@Validated` + constraint annotations on path/query params.
- Never expose JPA entities in a response.
- Every new endpoint gets a `@WebMvcTest` covering: happy path, validation error (400), not found (404).
- Document the endpoint with springdoc annotations (`@Operation`, `@ApiResponse`).
