---
name: spring-boot-postgres-conventions
description: 'House conventions for PostgreSQL in Spring Boot 4 with Spring Data JPA and Flyway: repository and entity shape, transactions, error mapping, migrations, project defaults, the definition of done and which bundled skill to load. Builds on spring-boot-conventions. Use when writing, reviewing or testing entities, repositories, queries or Flyway migrations, or adding a database to a Spring Boot application.'
version: 0.2.0
---

# Spring Boot + PostgreSQL conventions

These rules add to `spring-boot-conventions` for Spring Boot applications that use PostgreSQL, with Spring Data JPA
(Hibernate) and [Flyway](https://documentation.red-gate.com/flyway). Everything in `spring-boot-conventions` and
`java-conventions` still applies. Where they disagree on a persistence question, this skill wins.

## 1. Data access shape

Entities and repositories live in the feature package (`com.example.shop.order`), next to the service that uses
them, and are package-private where possible:

| Type | Holds |
|------|-------|
| `@Entity` class | the mapped table: id, columns, relations, `@Version`. No business services or HTTP types |
| repository | one `JpaRepository` per aggregate root, not one per table |
| `@Service` | the transaction boundary, and the only caller of the repositories |

- **Transactions sit on the service.** Put `@Transactional` on the public service methods that write, and
  `@Transactional(readOnly = true)` on the ones that only read. Never on controllers or repositories. Keep
  transactions short: no HTTP calls or other slow work inside them.
- **Load what you need in one query.** Every `@ManyToOne` and `@OneToOne` is `fetch = FetchType.LAZY`. Load
  relations with a `JOIN FETCH` query or an `@EntityGraph`, never by touching a lazy field in a loop (N+1). Read
  models that need only a few columns use an interface or record projection instead of the entity.
- Lists are paged (`Pageable`, `Slice`, or keyset pagination for large tables), never an unbounded `findAll()`.
- Entities that are updated concurrently have a `@Version` column. Turn `OptimisticLockingFailureException` into a
  domain exception that the advice of `spring-boot-conventions` maps to `409`.
- **Map constraint violations to domain exceptions in the service.** They surface at flush time. Where a violation is
  an expected outcome (a duplicate email), flush inside the `try`:

```java
@Transactional
public Customer register(RegisterCustomer command) {
    try {
        return customers.saveAndFlush(Customer.from(command));
    } catch (DataIntegrityViolationException e) {
        throw new CustomerAlreadyExistsException(command.email(), e);
    }
}
```

- Derived query methods are fine for one or two conditions. Anything longer gets a `@Query` with named parameters.
  Never build JPQL or SQL by string concatenation.

## 2. Schema and migrations

- Flyway owns the schema and Hibernate only checks it (`spring.jpa.hibernate.ddl-auto=validate`). One migration per
  change in `src/main/resources/db/migration`, named `V<n>__<what>.sql` with sequential numbers.
- **Never edit a migration that has been merged.** Fix it with a new migration. Flyway runs forward only. If your
  unmerged migration's number collides with one from main, renumber yours. Never enable `flyway.clean` outside tests.
- Breaking changes (rename, drop, type change, `NOT NULL` on a filled table) go through expand/contract: add the
  new column or table, write both, backfill, switch reads, and drop the old one in a later release. The details:
  `313-frameworks-spring-db-migrations-flyway`.
- Postgres rules: `snake_case` names, `bigint generated always as identity` primary keys (UUIDv7 when IDs must be
  opaque or made by the client), `timestamptz`, `text`, `numeric` for money, `NOT NULL` wherever it holds, and an index
  on every foreign key. The details: `postgresql-table-design`. Map identity columns with
  `@GeneratedValue(strategy = GenerationType.IDENTITY)`, `timestamptz` with `Instant` or `OffsetDateTime`, and money
  with `BigDecimal`.
- Name each new migration in your report, so that a person reviews it before it runs anywhere shared.

## 3. Project defaults

For a new project, or when one of these is missing:

- `spring-boot-starter-data-jpa`, `spring-boot-starter-flyway`, `org.flywaydb:flyway-database-postgresql` and
  `org.postgresql:postgresql` (runtime). For tests: `spring-boot-starter-data-jpa-test`, `spring-boot-testcontainers`
  and `org.testcontainers:testcontainers-postgresql`. Boot 4 split its starters by module, so check the names
  against the installed Boot version (`spring-boot-4-migration`).
- `application.properties`:

```properties
spring.datasource.url=${DATABASE_URL}
spring.datasource.username=${DATABASE_USERNAME}
spring.datasource.password=${DATABASE_PASSWORD}
spring.jpa.hibernate.ddl-auto=validate
spring.jpa.open-in-view=false
```

- One `@TestConfiguration` (`TestcontainersConfiguration`) declares a `@ServiceConnection` `PostgreSQLContainer` bean
  with the same Postgres major as production. Import `org.testcontainers.postgresql.PostgreSQLContainer` (Testcontainers
  2), not the old `org.testcontainers.containers.PostgreSQLContainer`. Tests import the configuration, and a
  `TestApplication` main (`SpringApplication.from(Application::main).with(TestcontainersConfiguration.class)`) uses
  it for local runs.
- The Actuator readiness probe includes the database (`management.endpoint.health.group.readiness.include=readinessState,db`).

## 4. Definition of done

Run the build of `java-conventions` section 4 and the checks of `spring-boot-conventions` section 4. On top of them:

- Repository tests are `@DataJpaTest` with `@AutoConfigureTestDatabase(replace = Replace.NONE)` and
  `@Import(TestcontainersConfiguration.class)`, never H2. Flyway runs the real migrations and `ddl-auto=validate`
  stays on, so a test fails when an entity and the migrations disagree.
- Each `@Query` and each derived query with more than one condition has a test, and each mapped exception (duplicate,
  optimistic lock) has a test as well.
- The application starts against an empty database (`./mvnw spring-boot:test-run` or `./gradlew bootTestRun`) and
  reaches `UP` on `/actuator/health/readiness`.

Do not skip, delete, `@Disabled` or weaken a failing test to make the build pass. If something cannot be fixed, say
so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Entity mapping, N+1 queries, lazy loading, ids, equals/hashCode, locking, batching | `java-hibernate-jpa` |
| Flyway setup, `spring.flyway.*`, migration ordering, expand/contract | `313-frameworks-spring-db-migrations-flyway` |
| Table design: types, keys, constraints, indexes, partitioning | `postgresql-table-design` |
| Slow queries, `EXPLAIN`, missing indexes, locking, connection limits, row-level security | `supabase-postgres-best-practices` |
| Repositories, `@Query`, projections and transactions in Spring | `java-springboot` |
| Test slices and Testcontainers in Spring tests | `spring-boot-testing` |
| Publishing events after a write: the transactional outbox, idempotent consumers | `spring-boot-kafka-conventions` (bundle `spring-boot-kafka-starter`) |
| Everything else: controllers, errors, security, observability | see the routing table of `spring-boot-conventions` |
