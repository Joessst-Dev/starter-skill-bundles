---
name: spring-boot-conventions
description: 'House conventions for Spring Boot 4 web applications: controller/service/repository layering, RFC 9457 ProblemDetail errors from one advice, validation, configuration, Spring Boot project defaults, the definition of done and which bundled skill to load. Builds on java-conventions. Use when writing, reviewing or testing Spring Boot controllers, services, repositories or configuration, or starting a new Spring Boot application.'
version: 0.4.0
---

# Spring Boot conventions

These rules add to `java-conventions` for web applications built with Spring Boot. Everything in
`java-conventions` still applies: readable names, at most 2 nesting levels, 80 lines as the refactoring signal and its
definition of done. Where the two disagree on a Spring question, this skill wins.

## 1. Layering

Package by feature (`com.example.shop.order`), and split every feature into three layers:

| Layer | Does | Knows about HTTP |
|-------|------|------------------|
| `@RestController` | bind and validate the request, call the service, map the result to a response | yes |
| `@Service` | business rules; owns the `@Transactional` boundary | no |
| repository | database access (Spring Data) | no |

Controllers hold no business logic and never touch a repository directly. Use constructor injection only: one
constructor, `final` fields, no `@Autowired` on fields or setters.

**Entities stay inside the service layer.** Controllers take and return request and response records
(`CreateOrderRequest`, `OrderResponse`), never JPA entities. That way no lazy proxy is serialized and no internal
field leaks into the API.

## 2. HTTP API rules

- Resource paths are plural nouns (`/orders/{id}`), never verbs. Version the API in the path (`/v1`).
- Use the status codes the method implies: `201` with a `Location` header for a create (`ResponseEntity.created`),
  `204` for a delete, `404` for a missing resource, `409` for a conflict, `400` for invalid input.
- **Errors are RFC 9457 problem details, written in one place.** Set `spring.mvc.problemdetails.enabled=true` so
  Spring's own exceptions use it. Map the domain exceptions in one `@RestControllerAdvice`. Controllers never build
  error responses themselves:

```java
@RestControllerAdvice
class ApiExceptionHandler {

    @ExceptionHandler(OrderNotFoundException.class)
    ProblemDetail handleOrderNotFound(OrderNotFoundException e) {
        return ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
    }
}
```

- Any exception without a mapping becomes a `500` with no message, so internal details never leak. Never return a
  stack trace or an exception message from a library.
- Validate at the edge: annotate request records with Bean Validation (`@NotBlank`, `@Positive`, …) and the
  controller parameter with `@Valid`. Never pass an unvalidated request into a service.
- OpenAPI: springdoc-openapi (`springdoc-openapi-starter-webmvc-ui`) generates the spec from the controllers. Use a
  version that supports the installed Boot major.

## 3. Project defaults

For a new project, or when one of these is missing:

- Generated with start.spring.io (`create-spring-boot-java-project`): the latest Spring Boot 4 release on the
  JDK of `java-conventions`, through the Maven or Gradle wrapper. Boot 4 web starter: `spring-boot-starter-webmvc`.
- Typed configuration: `@ConfigurationProperties` records with `@Validated`, never `@Value` spread through the code.
  Secrets come from the environment, never from committed `application*.properties`.
- Persistence with PostgreSQL: install `spring-boot-postgres-starter` and follow `spring-boot-postgres-conventions`.
- Persistence with MongoDB: install `spring-boot-mongodb-starter` and follow `spring-boot-mongodb-conventions`.
- Messaging with Apache Kafka: install `spring-boot-kafka-starter` and follow `spring-boot-kafka-conventions`.
- Logging through SLF4J with structured JSON logs in production (`logging.structured.format.console=ecs`).
- Actuator with an allow-list (`management.endpoints.web.exposure.include=health,info,prometheus`, never `*`) and
  liveness/readiness probes (`management.endpoint.health.probes.enabled=true`).
- Graceful shutdown is on by default in Boot 4. Keep it, and set `spring.lifecycle.timeout-per-shutdown-phase` when
  requests can take longer than 30 seconds.

## 4. Definition of done

Run the build of `java-conventions` section 4. On top of it:

- Every controller has a `@WebMvcTest` with `MockMvcTester` and `@MockitoBean` services: the happy path, invalid
  input (`400` with a problem body) and each mapped exception.
- Repositories and the full application are tested against a real database with Testcontainers and
  `@ServiceConnection`, never H2. For PostgreSQL, see `spring-boot-postgres-conventions` section 4, for MongoDB
  `spring-boot-mongodb-conventions` section 4. Integration tests (`*IT`) run through Failsafe in `./mvnw verify`.
- Start the application once and call `/actuator/health` before you report a new service as finished.

Do not skip, delete, `@Disabled` or weaken a failing test to make the build pass. If something cannot be fixed, say
so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Creating a new Spring Boot project | `create-spring-boot-java-project` |
| Controllers, Spring Data, configuration, messaging, caching | `java-springboot` |
| Kafka producers and listeners, Avro schemas, Schema Registry, Kafka Streams | `spring-boot-kafka-conventions` (bundle `spring-boot-kafka-starter`) |
| Test slices, MockMvcTester, Testcontainers in Spring tests | `spring-boot-testing` |
| Authentication, authorization, CSRF/CORS | `spring-security` |
| Actuator, metrics, tracing, logs | `spring-observability` |
| Entities, repositories, Flyway migrations, PostgreSQL | `spring-boot-postgres-conventions` (bundle `spring-boot-postgres-starter`) |
| Documents, repositories, Liquibase changelogs, MongoDB | `spring-boot-mongodb-conventions` (bundle `spring-boot-mongodb-starter`) |
| Moving from Spring Boot 3 to 4 | `spring-boot-4-migration` |
| Everything else: plain JUnit, Javadoc, debugging, JDK upgrades | see the routing table of `java-conventions` |
