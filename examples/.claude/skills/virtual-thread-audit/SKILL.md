---
name: virtual-thread-audit
description: Read-only audit of a Spring Boot service before moving from platform threads to Java 21 virtual threads. Finds every place the service manages concurrency, checks pinning risks and library compatibility, and writes specs/NNN-virtual-threads/research.md with file:line evidence. Use when asked to assess, audit or plan a virtual-thread migration.
argument-hint: "[optional: module or path to focus on]"
disable-model-invocation: true
allowed-tools: Read Grep Glob Bash(./mvnw -q dependency:tree *) Bash(./mvnw dependency:tree *) Bash(./gradlew dependencies *) Bash(./gradlew -q dependencies *) Bash(git ls-files *) Bash(java -version)
disallowed-tools: Edit NotebookEdit
hooks:
  PreToolUse:
    - matcher: "Write"
      hooks:
        - type: command
          command: 'jq -r ".tool_input.file_path // empty" | grep -Eq "(^|/)specs/[0-9]{3}-[^/]+/research\.md$" || { echo "virtual-thread-audit is read-only: it may only write specs/NNN-*/research.md. Start a new conversation (/clear) for other work." >&2; exit 2; }'
---

# Virtual-thread readiness audit (read-only)

Focus: $ARGUMENTS

Build files:
!`ls pom.xml build.gradle build.gradle.kts settings.gradle* 2>/dev/null || echo "(no root build file found)"`

Java and Spring Boot versions declared:
!`grep -hE -m6 "<java.version>|<maven.compiler.release>|spring-boot-starter-parent|org.springframework.boot['\"]? version|languageVersion|sourceCompatibility" pom.xml build.gradle* 2>/dev/null || echo "(not found in root build file)"`

Existing specs:
!`ls specs 2>/dev/null || echo "(none yet)"`

## Ground rules
- **Do not change any code, config or build file.** You may write exactly one file:
  `specs/NNN-virtual-threads/research.md`. (A hook enforces this; `Edit` is disabled.)
- Every claim needs evidence as `path:line`. If you could not verify something, say
  "not verified" and why. Never guess a library version: read it from the build file or the
  dependency tree.
- Use the Explore subagent for wide searches so raw grep output stays out of this context.
- Read [checklist.md](checklist.md) before Pass 2. It lists what to look for and why it matters.

## Pass 1: Discovery (open-ended)
Find out how this service manages concurrency, **before** looking at the checklist, so you
catch the things a checklist would miss.
1. Map the modules and entry points: HTTP, messaging listeners, schedulers, batch jobs,
   startup runners, gRPC, WebSocket.
2. Search code, config (`application*.yml|properties`, profiles, `@ConfigurationProperties`),
   and dependencies for anything that creates, pools, limits, blocks or hands off threads:
   executors, pools, locks, `synchronized`, `ThreadLocal`, `wait/notify`, semaphores, rate
   limiters, reactive types, native code.
3. Get the resolved dependency tree (`./mvnw -q dependency:tree` or `./gradlew dependencies`)
   and list every **threading-sensitive library** with its resolved version: web server, JDBC
   driver, connection pool, HTTP clients, Redis/cache clients, messaging, resilience, tracing,
   logging, anything with native code.
4. Keep a **search log**: each pattern or file set you searched, and what it found (including
   "nothing"). Reviewers use it to judge coverage.

## Pass 2: Checklist verification
Go through every item in [checklist.md](checklist.md). For each, record
Found / Not found / N/A / Not verified, with `path:line` evidence. Turn every Found item
that needs action into a finding `VT-NN` with severity:
- **Blocker**: migration would break or deadlock, or pins carriers on a hot path (JDK 21).
- **Must-fix**: works, but a pool or limit makes the migration pointless or unsafe.
- **Should-fix**: degraded behaviour, observability gaps, cleanup.
- **Info**: worth knowing, no action.

## Write the report
- Pick the next free number `NNN` from the specs list above; create
  `specs/NNN-virtual-threads/research.md` from
  [templates/research-template.md](templates/research-template.md). Fill every section.
- Include the **effective concurrency limits** table: after migration, request concurrency is
  capped by the smallest downstream pool (often HikariCP `maximumPoolSize`), not by Tomcat.
- End with "Suggested scope for the spec": what the migration spec should cover, candidate
  requirements, and what to leave out.

## Stop here
After writing the file, **stop**. Do not plan, do not write a spec, do not change code. Reply with:
1. The path, the overall verdict (Ready / Ready with changes / Blocked), and the top 3 findings.
2. The next step, exactly:
   > Review `specs/NNN-virtual-threads/research.md` (fix anything wrong, answer the open
   > questions). Then `/clear` and run:
   > `/spec-feature Migrate to virtual threads. Use specs/NNN-virtual-threads/research.md as input.`
