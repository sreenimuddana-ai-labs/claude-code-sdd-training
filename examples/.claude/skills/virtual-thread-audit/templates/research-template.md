# Research: Virtual-thread readiness for <service>

- **Spec folder:** specs/NNN-virtual-threads/
- **Audited:** <date>, commit `<sha>` · **Focus:** <whole repo | module>
- **Runtime:** Java <declared> (target <21 | 24+>) · Spring Boot <version> · Build: Maven (<single | multi-module>)
- **Web server:** <Tomcat | Jetty | Undertow | none> · **Verdict:** Ready | Ready with changes | Blocked

## Summary
<3–5 sentences: how this service uses threads today, whether the migration is worthwhile
(is it I/O-bound?), and the top 3 risks.>

## Pass 1: Discovery
### How the service manages concurrency
<Short narrative: entry points, where work is handed off, what limits concurrency today.>

### Concurrency inventory
| Mechanism | Where (`path:line`) | Size / limit | Converted by `spring.threads.virtual.enabled`? | Notes |
|---|---|---|---|---|

### Threading-sensitive libraries
| Library | Resolved version | Why it matters | Virtual-thread notes |
|---|---|---|---|

### Search log
| Searched for | Scope | Result |
|---|---|---|

## Pass 2: Checklist verification
| # | Check | Status (Found / Not found / N/A / Not verified) | Evidence (`path:line`) | Finding |
|---|---|---|---|---|

## Findings
### VT-01 <title>
- **Severity:** Blocker | Must-fix | Should-fix | Info · **Category:** Pool sizing | Pinning | Library | Context propagation | Config | Observability
- **Evidence:** `path:line`
- **Why it matters with virtual threads:** <…>
- **Recommendation:** <…, with alternatives if there's a real choice>

## Effective concurrency limits after migration
| Resource | Setting (`path:line`) | Current value | What it caps |
|---|---|---|---|

## Open questions
- <for the team: load profile, DB capacity, target JDK, rollout constraints>

## Suggested scope for the spec
- **In scope:** <…>
- **Out of scope:** <…>
- **Candidate requirements:** <e.g. "FR: request handling MUST run on virtual threads behind a
  flag", "NFR: p99 latency MUST NOT regress under the existing load test">
- **Verification ideas:** JFR `jdk.VirtualThreadPinned`, load test before/after, Hikari pending-threads metric.
