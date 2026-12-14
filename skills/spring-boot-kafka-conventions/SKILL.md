---
name: spring-boot-kafka-conventions
description: 'House conventions for Apache Kafka in Spring Boot 4 with Spring Kafka, Avro and Confluent Schema Registry: publisher and listener shape, keys, error handling and dead-letter topics, idempotent consumers, the transactional outbox, topic naming, Avro schemas and compatibility, project defaults, the definition of done and which bundled skill to load. Builds on spring-boot-conventions. Use when writing, reviewing or testing Kafka producers, consumers, listeners, topics, Avro schemas or Kafka Streams in a Spring Boot application, or adding Kafka to one.'
version: 0.1.0
---

# Spring Boot + Kafka conventions

These rules add to `spring-boot-conventions` for Spring Boot applications that use Apache Kafka through
[Spring Kafka](https://docs.spring.io/spring-kafka/reference/), with Avro values and the Confluent Schema Registry.
Everything in `spring-boot-conventions` and `java-conventions` still applies. Where they disagree on a messaging
question, this skill wins. The bundled skills show other defaults in places, such as JSON serialization in
`314-frameworks-spring-kafka`. The rules here replace them.

## 1. Producer and consumer shape

Publishers and listeners live in the feature package (`com.example.shop.order`), next to the service that uses them.
They are as thin as controllers:

| Type | Does |
|------|------|
| publisher (`OrderEventPublisher`) | wraps `KafkaTemplate<String, OrderPlaced>`, picks the topic and the key |
| `@KafkaListener` class | receives one event type and calls the service. No business logic, no repositories |
| `@Service` | business rules and the transaction, as in `spring-boot-conventions` |

- **The key is the aggregate id** (`orderId`), so all events of one aggregate land on one partition, in order. Never
  send `null` keys for domain events.
- **Never drop the send future.** Either wait for it with a timeout when the next step depends on the broker ack (the
  outbox relay), or attach a failure handler that logs the topic and key and counts the failure.
- **Consumers are idempotent.** Delivery is at-least-once, so the same event can arrive twice after a retry or a
  rebalance. Every event carries an `eventId`. The service records the ids it has processed, in the same transaction
  as the side effect, and skips the ones it has seen.
- **Never swallow exceptions in a listener.** Let them propagate to the one `DefaultErrorHandler` bean, which Boot
  wires into the listener containers. It retries with an `ExponentialBackOff` and then hands the record to a
  `DeadLetterPublishingRecoverer` (`<topic>.DLT`). Register domain exceptions that a retry cannot fix with
  `addNotRetryableExceptions(...)`. Deserialization failures are not retried by default.
- Values are read through `ErrorHandlingDeserializer`, which wraps the Avro deserializer, so a poison message goes to the
  DLT and does not block the partition. The recoverer gets such a record as raw `byte[]`, so give its template a
  `DelegatingByTypeSerializer` (`byte[]` → `ByteArraySerializer`, everything else → `KafkaAvroSerializer`).
- **A database write and a publish are never assumed to be atomic.** Calling `KafkaTemplate` inside `@Transactional`
  can publish an event for a rollback, or lose it on a crash. When a service writes to the database and must publish,
  use a **transactional outbox**: write the event to an outbox table in the same transaction, and let a relay send the
  outbox rows in order and mark each one sent only after the broker acks it.
- Kafka Streams runs inside the application with `@EnableKafkaStreams` and `spring.kafka.streams.*`. Each feature
  builds its topology in one `@Bean` method that takes the `StreamsBuilder`, with `SpecificAvroSerde` for values.

```java
@Component
class OrderEventPublisher {

    private static final Logger log = LoggerFactory.getLogger(OrderEventPublisher.class);

    private final KafkaTemplate<String, OrderPlaced> kafkaTemplate;

    OrderEventPublisher(KafkaTemplate<String, OrderPlaced> kafkaTemplate) {
        this.kafkaTemplate = kafkaTemplate;
    }

    CompletableFuture<SendResult<String, OrderPlaced>> publish(OrderPlaced event) {
        return kafkaTemplate.send(Topics.ORDER_PLACED, event.getOrderId(), event)
                .whenComplete((result, failure) -> {
                    if (failure != null) {
                        log.error("Publishing to {} failed for key {}", Topics.ORDER_PLACED, event.getOrderId(), failure);
                    }
                });
    }
}

@Component
class OrderPlacedListener {

    private final ShippingService shippingService;

    OrderPlacedListener(ShippingService shippingService) {
        this.shippingService = shippingService;
    }

    @KafkaListener(topics = Topics.ORDER_PLACED)
    void onOrderPlaced(OrderPlaced event) {
        shippingService.prepareShipment(event);
    }
}
```

## 2. Topics and schemas

- Topic names are `<domain>.<entity>.<event>.v<n>` (`shop.order.placed.v1`), held as constants in one `Topics` class
  per application. Each topic carries one event type, so the default `TopicNameStrategy` gives one subject per topic
  (`shop.order.placed.v1-value`).
- The platform creates topics in shared environments, with their partitions, replication and retention. `NewTopic`
  beans are only for local runs and tests.
- **Every value is an Avro record.** The `.avsc` files live in `src/main/avro`, and the build generates the
  `SpecificRecord` classes from them. Generated code is not committed. The schema rules are those of
  `developing-kafka-java-client` (`references/schema-generation-rules.md`): a `doc` on the record and on every field,
  camelCase fields, a `namespace` equal to the Java package, defaults on every non-identifier field, `null`-first
  unions for optional fields and enums for fixed value sets. On top of them:
  - Every event has `eventId` (`string` with `logicalType: uuid`) and `occurredAt` (`long` with
    `logicalType: timestamp-millis`, which maps to `Instant`). Money is `bytes` with `logicalType: decimal`, which maps
    to `BigDecimal`.
  - Generate `String`, not `CharSequence` (`<stringType>String</stringType>` in `avro-maven-plugin`).
- **Compatibility is `BACKWARD`** on every subject: add fields only with a default, and remove only fields that
  have one. Deploy consumers before producers. A breaking change gets a new topic (`.v2`), and producers write both
  topics until the last consumer has moved.
- **Applications do not register schemas in shared environments.** Set `auto.register.schemas=false` there, so a
  producer whose schema is not registered fails at its first send. CI registers the schemas before deploying the
  application. Registration is allowed only locally and in tests.
- Name each new or changed schema and topic in your report, so that a person reviews it before it reaches a shared
  registry.

## 3. Project defaults

For a new project, or when one of these is missing:

- `spring-boot-starter-kafka`, `io.confluent:kafka-avro-serializer` (from the Confluent Maven repository
  `https://packages.confluent.io/maven/`), `org.apache.avro:avro` and `avro-maven-plugin` (Gradle:
  `com.github.davidmc24.gradle.plugin.avro`). With Kafka Streams, add `org.apache.kafka:kafka-streams` and
  `io.confluent:kafka-streams-avro-serde`. For tests: `spring-boot-starter-kafka-test`, `spring-boot-testcontainers`,
  `org.testcontainers:testcontainers-kafka` and `org.awaitility:awaitility`. Boot 4 split its starters by module, so
  check the names against the installed Boot version (`spring-boot-4-migration`). Let the Boot BOM manage the Kafka
  and Spring Kafka versions. Pick the Confluent version that matches the Kafka client version Boot manages.
- `application.properties`:

```properties
spring.kafka.bootstrap-servers=${KAFKA_BOOTSTRAP_SERVERS}
spring.kafka.properties.schema.registry.url=${SCHEMA_REGISTRY_URL}
spring.kafka.producer.key-serializer=org.apache.kafka.common.serialization.StringSerializer
spring.kafka.producer.value-serializer=io.confluent.kafka.serializers.KafkaAvroSerializer
spring.kafka.producer.acks=all
spring.kafka.producer.properties.auto.register.schemas=false
spring.kafka.consumer.group-id=${spring.application.name}
spring.kafka.consumer.auto-offset-reset=earliest
spring.kafka.consumer.key-deserializer=org.apache.kafka.common.serialization.StringDeserializer
spring.kafka.consumer.value-deserializer=org.springframework.kafka.support.serializer.ErrorHandlingDeserializer
spring.kafka.consumer.properties.spring.deserializer.value.delegate.class=io.confluent.kafka.serializers.KafkaAvroDeserializer
spring.kafka.consumer.properties.specific.avro.reader=true
spring.kafka.template.observation-enabled=true
spring.kafka.listener.observation-enabled=true
```

- Registry credentials and broker credentials (`spring.kafka.properties.sasl.jaas.config`,
  `basic.auth.user.info`) come from the environment, never from committed files.
- One `@TestConfiguration` (`TestcontainersConfiguration`) declares a `@ServiceConnection` `KafkaContainer`
  (`org.testcontainers.kafka.KafkaContainer`, Testcontainers 2) with the same Kafka major as production. Tests use the
  in-memory registry: `spring.kafka.properties.schema.registry.url=mock://test` and
  `spring.kafka.producer.properties.auto.register.schemas=true` in `src/test/resources`. Never set
  `spring.kafka.bootstrap-servers` there, because it overrides the container. For local runs, a `TestApplication` main
  uses the same configuration, or a Docker Compose file starts Kafka and a real Schema Registry.

## 4. Definition of done

Run the build of `java-conventions` section 4 and the checks of `spring-boot-conventions` section 4. On top of them:

- Each publisher and each listener has an integration test (`*IT`) against the `KafkaContainer`, with the real Avro
  serializers and the `mock://` registry. A test never mocks `KafkaTemplate` to check messaging. Asynchronous results
  are awaited with Awaitility (`await().atMost(...)`), never with `Thread.sleep`.
- Each listener has a test showing that a record that fails to deserialize lands on `<topic>.DLT` and the listener
  keeps consuming, and a test showing that the same event sent twice has one effect.
- Each Kafka Streams topology has a `TopologyTestDriver` test with the `mock://` registry.
- CI checks every changed schema against the target registry before deploying (`kafka-schema-registry-maven-plugin`,
  goal `test-compatibility`), and registers it (goal `register`).

Do not skip, delete, `@Disabled` or weaken a failing test to make the build pass. If something cannot be fixed, say
so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| `KafkaTemplate`, `@KafkaListener`, container factories, `DefaultErrorHandler`, dead-letter topics, `@EmbeddedKafka`, `@ServiceConnection` tests | `314-frameworks-spring-kafka`. Use Avro from section 2 in place of its JSON serialization |
| Avro schema rules, Schema Registry serializers and settings, a Docker Compose with Kafka and Schema Registry, the Share Consumer API | `developing-kafka-java-client`. In a Spring app, use its schema and serializer guidance only, not its plain-client scaffold |
| Kafka Streams: topologies, KTable and GlobalKTable, joins, windows, state stores, rebalancing, lag | `kafka-streams-programming` |
| Testcontainers and test slices in Spring tests | `spring-boot-testing` |
| Tracing across producers and consumers, consumer metrics | `spring-observability` |
| Outbox and processed-event tables, transactions, Flyway migrations | `spring-boot-postgres-conventions` (bundle `spring-boot-postgres-starter`) |
| Everything else: controllers, errors, configuration, security | see the routing table of `spring-boot-conventions` |
