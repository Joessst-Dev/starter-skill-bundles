---
name: java-conventions
description: 'House conventions for plain Java code: readable names, at most 2 nesting levels, methods under 80 lines, tests in given/when/then blocks, Maven/Gradle project defaults, the definition of done and which bundled skill to load for which topic. Use when writing, reviewing or refactoring Java code or tests, or starting a new Java project.'
version: 0.2.0
---

# Java conventions

These rules apply to every piece of Java code you write or change in this project. They take precedence
over the general advice in the other bundled skills where the two disagree.

## 1. Readable names

Name variables, parameters and fields after what they hold. Do not use single letters or cryptic
abbreviations (`a`, `b`, `x`, `s`, `tmp`, `res`, `obj`).

```java
// bad
for (User u : us) {
    if (u.isA()) n++;
}

// good
for (User user : users) {
    if (user.isActive()) activeCount++;
}
```

Short names are fine only for these idioms:

| Name | Use |
|------|-----|
| `i`, `j` | integer loop indices |
| `e` | the exception in a `catch` block |
| `id` | an identifier |

Lambda parameters get a real name too (`users.stream().filter(user -> user.isActive())`), unless a
method reference reads better (`filter(User::isActive)`).

## 2. Method shape

**Nesting is at most 2 levels** inside a method body. When a third level would appear, such as a `for`
in a `for` with an `if` inside, move the inner part into a small private method with a name that says
what it does.

```java
// bad: three levels
for (Order order : orders) {
    for (Item item : order.items()) {
        if (item.quantity() > stock.getOrDefault(item.sku(), 0)) {
            missing.add(item.sku());
        }
    }
}

// good: two levels, and the inner step has a name
for (Order order : orders) {
    missing.addAll(missingItems(order, stock));
}

private static List<String> missingItems(Order order, Map<String, Integer> stock) {
    List<String> missing = new ArrayList<>();
    for (Item item : order.items()) {
        if (item.quantity() > stock.getOrDefault(item.sku(), 0)) {
            missing.add(item.sku());
        }
    }
    return missing;
}
```

Keep the happy path flat: handle errors and edge cases first with guard clauses (`return`, `continue`,
`throw`), and do not put an `else` after a branch that returns. A stream pipeline is often clearer than
nested loops; use it when it is.

**80 lines is a refactoring signal.** A method that reaches 80 lines does too much. Split it into
smaller methods, each doing one step. Do not grow an existing method past 80 lines; split it first.

**Tests have a given, a when and a then block.** Every `@Test` and `@ParameterizedTest` method is split
into three blocks, in this order, each starting with its comment on its own line and separated by a
blank line:

- `// given`: the setup: inputs, mocks and the object under test.
- `// when`: exactly the one call being tested, its outcome stored in a descriptive name.
- `// then`: the assertions and Mockito `verify(…)` calls, and nothing else.

```java
@Test
void reportsSkusWithoutStock() {
    // given
    Order order = new Order(List.of(new Item("apple", 3)));
    Map<String, Integer> stock = Map.of("apple", 1);

    // when
    List<String> missing = missingItems(order, stock);

    // then
    assertThat(missing).containsExactly("apple");
}
```

- Leave out `// given` when there is nothing to set up. Never leave out `// when` or `// then`.
- When the call and the assertion cannot be separated (`assertThatThrownBy(() -> …)`, `assertThrows`),
  write one `// when / then` block.

## 3. Project defaults

For a new project, or when one of these is missing:

- Maven or Gradle, always through the committed wrapper (`./mvnw`, `./gradlew`), never a globally
  installed build tool.
- The current LTS JDK (25 at the time of writing) set as `release` (`maven.compiler.release` or the
  Gradle toolchain).
- Standard layout: `src/main/java`, `src/test/java`, packages named after the reversed domain.
- Logging through SLF4J; no `System.out` in application code.
- Spotless for formatting, Error Prone for bug patterns, and Checkstyle for section 2:

```xml
<module name="Checker">
  <module name="TreeWalker">
    <module name="MethodLength">
      <property name="max" value="80"/>
      <property name="countEmpty" value="false"/>
    </module>
    <module name="NestedForDepth">
      <property name="max" value="1"/>
    </module>
    <module name="NestedIfDepth">
      <property name="max" value="1"/>
    </module>
    <module name="NestedTryDepth">
      <property name="max" value="1"/>
    </module>
  </module>
</module>
```

Checkstyle counts `for` and `if` nesting separately, so it does not catch an `if` inside a `for` inside
a `for`. The linters only approximate the rules in sections 1 and 2. Follow the rules even where no
linter complains.

## 4. Definition of done

Before you report a change as finished, run the full build and fix everything it reports:

```sh
./mvnw verify        # Maven: compile, tests, integration tests, Spotless, Checkstyle
./gradlew check      # Gradle: the same
```

Do not skip, delete, `@Disabled` or weaken a failing test to make the build pass. If something cannot
be fixed, say so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Build setup, modern Java idioms, logging, static analysis, CI | `java-development` |
| Unit tests with JUnit, AssertJ, Mockito | `java-junit` |
| Integration tests against real services | `java-testcontainers` |
| Javadoc | `java-docs` |
| Finding the cause of a bug, exception or failing test | `java-debugging` |
| High CPU, memory leaks, GC pauses, deadlocks | `java-diagnostics` |
| Moving to a newer JDK and its features | `java-upgrade` |
