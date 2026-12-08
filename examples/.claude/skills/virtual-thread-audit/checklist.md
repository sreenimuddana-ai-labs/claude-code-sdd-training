# Virtual-thread audit checklist

Version facts this checklist relies on:
- **JDK 21**: virtual threads are final (JEP 444). A virtual thread that blocks inside a
  `synchronized` block or method, or inside native code, **pins** its carrier thread.
- **JDK 24**: JEP 491 removes pinning for `synchronized` (and `Object.wait()`). Native/JNI
  frames and blocking in class initializers still pin.
- **Spring Boot 3.2+**: `spring.threads.virtual.enabled=true` switches the auto-configured
  pieces to virtual threads. It does **not** convert executors you declare yourself.
- Detect pinning at runtime with the JFR event `jdk.VirtualThreadPinned` (21+).
  `-Djdk.tracePinnedThreads` exists on 21 but was removed later; prefer JFR.

Record the Java and Spring Boot versions first: the severity of pinning findings depends on
whether the target JDK is 21 or 24+.

## 1. Thread pools and executors
| Check | Search for | Why it matters |
|---|---|---|
| `@Async` and its executor | `@Async`, `@EnableAsync`, `AsyncConfigurer`, `TaskDecorator` | With the property on, Boot's `applicationTaskExecutor` becomes a `SimpleAsyncTaskExecutor` (no pool, no queue). Named custom executors stay platform. `spring.task.execution.pool.*` stops applying; `spring.task.execution.simple.concurrency-limit` caps it instead. |
| `ThreadPoolTaskExecutor` beans | `ThreadPoolTaskExecutor`, `TaskExecutorBuilder`, `ThreadPoolTaskExecutorBuilder` | Not converted. Decide per bean: replace, keep (CPU work), or use as a limiter (better: a semaphore). |
| Raw `ExecutorService` | `Executors.new`, `ThreadPoolExecutor`, `ForkJoinPool`, `new Thread(` | Candidates for `Executors.newVirtualThreadPerTaskExecutor()`. Pool size may be acting as an implicit rate limit; record it. |
| `@Scheduled` | `@Scheduled`, `@EnableScheduling`, `SchedulingConfigurer`, `ThreadPoolTaskScheduler`, `spring.task.scheduling` | Boot 3.2+ uses `SimpleAsyncTaskScheduler` on virtual threads: overlapping runs become possible where a single-thread scheduler used to serialize them. |
| Shutdown / keep-alive | `CommandLineRunner`, apps with no web server | Virtual threads are daemon threads; a non-web app may exit early. Boot has `spring.main.keep-alive=true`. |
| `CompletableFuture` on common pool | `supplyAsync(`, `runAsync(` without an executor arg, `parallelStream()` | Runs on `ForkJoinPool.commonPool()` (platform, sized to CPUs), not on virtual threads. Blocking I/O there stays a bottleneck. |

## 2. Server and messaging concurrency
| Check | Search for | Why it matters |
|---|---|---|
| Tomcat | `server.tomcat.threads.*`, `max-connections`, `accept-count`, `TomcatConnectorCustomizer` | With virtual threads, `threads.max` no longer limits concurrency; `max-connections` and `accept-count` still do. Dashboards on Tomcat thread metrics lose meaning. |
| Jetty / Undertow | `server.jetty.threads.*`, `server.undertow.*` | Boot 3.2 supports virtual threads for Tomcat and Jetty. Verify the server in use. |
| Kafka listeners | `@KafkaListener`, `concurrency`, `ConcurrentKafkaListenerContainerFactory` | Container threads go virtual with the property, but parallelism is still bounded by partitions × `concurrency`. |
| JMS / Rabbit | `@JmsListener`, `DefaultMessageListenerContainer`, `@RabbitListener`, `concurrency`, `prefetch` | Same: listener concurrency settings remain the real limit. |
| Reactive code | `Mono`, `Flux`, `WebClient`, `.block()` | Reactive pipelines don't benefit; `.block()` calls inside reactive code are worth flagging separately. |

## 3. Pinning and thread-affinity risks
| Check | Search for | Why it matters |
|---|---|---|
| `synchronized` around I/O | `synchronized` methods and blocks that call DB, HTTP, file, sleep, or `wait()` | Pins the carrier on JDK 21; with few carriers (CPU count) a few pinned threads stall the app. Fixed by JDK 24, or replace with `ReentrantLock`. |
| Heavy `ThreadLocal` | `ThreadLocal`, `InheritableThreadLocal`, `withInitial(` | One virtual thread per task means a cache in a ThreadLocal is rebuilt every task and multiplied by thread count (memory). Fine for per-request context. |
| Native / JNI | `native ` methods, `System.loadLibrary`, JNA, Panama/FFM | Pins on all JDK versions. |
| Blocking in static init | heavy `static {}` blocks doing I/O | Still pins on JDK 24. |
| Thread identity | `Thread.currentThread().getName()`, `ThreadGroup`, `setPriority`, `setDaemon`, thread-name-based logic | Virtual threads have empty names by default, fixed priority, and are always daemon. |
| Locks and waits | `wait(`, `notify`, `Semaphore`, `CountDownLatch`, `ReentrantLock` | `java.util.concurrent` locks are fine; record them as possible limits. |

## 4. Library compatibility
| Check | Where | Why it matters |
|---|---|---|
| JDBC driver version | dependency tree | Older drivers used `synchronized` around socket I/O, which pins on JDK 21. Check the driver's release notes for its virtual-thread changes. |
| HikariCP | `spring.datasource.hikari.maximum-pool-size`, `connection-timeout` | Becomes **the** concurrency limit for DB work. Thousands of virtual threads wait on it; tune `connection-timeout` and size from the DB's capacity, not from Tomcat threads. |
| Resilience4j | `@Bulkhead`, `ThreadPoolBulkhead`, `resilience4j.bulkhead.*`, `thread-pool-bulkhead` | Thread-pool bulkheads keep running on platform pools; semaphore bulkheads are the natural limiter with virtual threads. |
| Logging MDC | `MDC.put`, `TaskDecorator`, Logback/Log4j2 version | MDC is ThreadLocal-based: it works within a virtual thread but is not copied to new ones. Executors need a `TaskDecorator` or Micrometer context propagation. |
| Tracing | OpenTelemetry agent/SDK, Micrometer Tracing, `ContextSnapshot` | Context is ThreadLocal-based; confirm the agent/SDK version instruments virtual-thread executors and that custom executors propagate context. |
| Redis / cache | Lettuce, Jedis, Redisson pool settings | Lettuce is Netty-based and fine; Jedis pool size becomes a limit. |
| HTTP clients | `RestTemplate`, `RestClient`, Apache HttpClient, OkHttp, JDK `HttpClient`, Feign | Connection pools cap concurrency (Apache HttpClient 5 defaults are small: 5 per route, 25 total). |
| Other `synchronized`-heavy libs | anything in the tree with native code or known lock-heavy I/O | Flag for a pinning test with JFR. |

## 5. Observability and tests
| Check | Search for | Why it matters |
|---|---|---|
| Thread metrics and alerts | Tomcat thread-pool metrics, executor metrics, thread dumps in runbooks | Need replacements (pool wait time, Hikari pending, JFR pinning events). |
| Load / concurrency tests | Gatling, JMeter, k6, `@SpringBootTest` with concurrency | You need a before/after measurement to prove the migration helps. |
