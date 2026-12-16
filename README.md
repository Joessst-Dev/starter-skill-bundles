# starter-skill-bundles

Starter [skill bundles](https://joessst-dev.github.io/faehigkeiten/guide/bundle-repositories) for
[faehigkeiten](https://github.com/Joessst-Dev/faehigkeiten) (`fgk`). Each bundle installs a curated set of
agent skills into a new project in one step, for Claude Code, Codex, Copilot, Cursor and the other agents
fgk supports.

| Bundle | For |
|--------|-----|
| [`go-starter`](#go-starter) | Go services and CLIs |
| [`java-starter`](#java-starter) | Plain Java projects with Maven or Gradle |
| [`typescript-starter`](#typescript-starter) | TypeScript projects with npm, ESLint and Vitest |
| [`terraform-starter`](#terraform-starter) | Terraform infrastructure code with tflint, trivy and `terraform test` |
| [`go-webapi-starter`](#go-webapi-starter) | Extends `go-starter`: HTTP APIs with Fiber v3 |
| [`go-cli-starter`](#go-cli-starter) | Extends `go-starter`: command-line tools with Cobra and Viper |
| [`go-htmx-starter`](#go-htmx-starter) | Extends `go-webapi-starter`: server-rendered pages with templ, htmx and templUI |
| [`spring-boot-starter`](#spring-boot-starter) | Extends `java-starter`: Spring Boot 4 applications |
| [`go-postgres-starter`](#go-postgres-starter) | Extends `go-starter`: PostgreSQL with pgx, sqlc and goose |
| [`spring-boot-postgres-starter`](#spring-boot-postgres-starter) | Extends `spring-boot-starter`: PostgreSQL with Spring Data JPA and Flyway |
| [`go-mongodb-starter`](#go-mongodb-starter) | Extends `go-starter`: MongoDB with the official Go driver v2 and golang-migrate |
| [`spring-boot-mongodb-starter`](#spring-boot-mongodb-starter) | Extends `spring-boot-starter`: MongoDB with Spring Data MongoDB and Liquibase |
| [`spring-boot-kafka-starter`](#spring-boot-kafka-starter) | Extends `spring-boot-starter`: Apache Kafka with Spring Kafka, Avro and Schema Registry |
| [`angular-starter`](#angular-starter) | Extends `typescript-starter`: Angular apps with signals, OnPush, zoneless change detection, Nx and NgRx for complex state |
| [`react-starter`](#react-starter) | Extends `typescript-starter`: React single-page apps with Vite, TanStack Router, TanStack Query, Nx and Zustand for complex state |
| [`threejs-starter`](#threejs-starter) | Extends `typescript-starter`: three.js 3D scenes with WebGL or WebGPU, glTF assets, shaders, physics and XR |
| [`react-threejs-starter`](#react-threejs-starter) | Extends `react-starter` and `threejs-starter`: 3D in React with React Three Fiber and drei |
| [`angular-threejs-starter`](#angular-threejs-starter) | Extends `angular-starter` and `threejs-starter`: 3D in Angular with Angular Three (NGT) and soba |
| [`frontend-design-starter`](#frontend-design-starter) | Standalone: frontend design with Tailwind CSS v4, accessibility and visual checks |
| [`google-cloud-starter`](#google-cloud-starter) | Standalone: Google Cloud with gcloud, IAM, Cloud Run, Cloud Build, GKE, observability and data services |
| [`feature-planning-starter`](#feature-planning-starter) | Standalone: feature planning and requirements engineering with specs, acceptance criteria, implementation plans, a domain glossary and ADRs |

The framework and database bundles extend the bundle they build on: they list only the skills of a framework or a
database and inherit the rest, so one install sets up the whole stack. `spring-boot-postgres-starter`,
`spring-boot-mongodb-starter` and `spring-boot-kafka-starter` bring `spring-boot-starter` and `java-starter` with them, and `go-htmx-starter` brings `go-webapi-starter` and `go-starter`. The three.js wrappers extend two bundles each: `react-threejs-starter` brings `react-starter`, `threejs-starter` and `typescript-starter`, and `angular-threejs-starter` the same with `angular-starter`. Inheritance needs faehigkeiten 0.7.0 or later.
`frontend-design-starter`, `google-cloud-starter` and `feature-planning-starter` stand alone: they are not tied to a
language, so install them next to any of the others.

```mermaid
flowchart BT
    goStarter["go-starter"]
    goWebapi["go-webapi-starter"] --> goStarter
    goCli["go-cli-starter"] --> goStarter
    goHtmx["go-htmx-starter"] --> goWebapi
    goPostgres["go-postgres-starter"] --> goStarter
    goMongo["go-mongodb-starter"] --> goStarter
    javaStarter["java-starter"]
    springBoot["spring-boot-starter"] --> javaStarter
    springBootPostgres["spring-boot-postgres-starter"] --> springBoot
    springBootMongo["spring-boot-mongodb-starter"] --> springBoot
    springBootKafka["spring-boot-kafka-starter"] --> springBoot
    typescriptStarter["typescript-starter"]
    angular["angular-starter"] --> typescriptStarter
    react["react-starter"] --> typescriptStarter
    threejs["threejs-starter"] --> typescriptStarter
    reactThreejs["react-threejs-starter"] --> react
    reactThreejs --> threejs
    angularThreejs["angular-threejs-starter"] --> angular
    angularThreejs --> threejs
    terraformStarter["terraform-starter"]
    frontendDesign["frontend-design-starter"]
    googleCloud["google-cloud-starter"]
    featurePlanning["feature-planning-starter"]
```

An arrow points from a bundle to the bundle it extends. Installing a bundle installs every bundle above it as well.

## Usage

```sh
# install a bundle into a project
fgk bundle install Joessst-Dev/starter-skill-bundles#go-starter -p ~/code/new-service

# or link it, so it follows this repository
fgk bundle import Joessst-Dev/starter-skill-bundles#java-starter
fgk bundle install java-starter -p ~/code/new-app

# a command-line tool: go-starter and the Cobra skills in one step
fgk bundle install Joessst-Dev/starter-skill-bundles#go-cli-starter -p ~/code/new-tool

# a Spring Boot app with PostgreSQL: java-starter, spring-boot-starter and the database skills
fgk bundle install Joessst-Dev/starter-skill-bundles#spring-boot-postgres-starter -p ~/code/new-app

# a Spring Boot app with PostgreSQL and Kafka: install both add-ons; the second only adds what the first lacks
fgk bundle install Joessst-Dev/starter-skill-bundles#spring-boot-postgres-starter -p ~/code/new-service
fgk bundle install Joessst-Dev/starter-skill-bundles#spring-boot-kafka-starter -p ~/code/new-service

# a Go web API with PostgreSQL: install both; the second only adds what the first lacks
fgk bundle install Joessst-Dev/starter-skill-bundles#go-webapi-starter -p ~/code/new-api
fgk bundle install Joessst-Dev/starter-skill-bundles#go-postgres-starter -p ~/code/new-api

# a Spring Boot app with MongoDB: java-starter, spring-boot-starter and the MongoDB skills
fgk bundle install Joessst-Dev/starter-skill-bundles#spring-boot-mongodb-starter -p ~/code/new-app

# a Go web API with MongoDB
fgk bundle install Joessst-Dev/starter-skill-bundles#go-webapi-starter -p ~/code/new-api
fgk bundle install Joessst-Dev/starter-skill-bundles#go-mongodb-starter -p ~/code/new-api

# an Angular app in an Nx workspace, styled with Tailwind: typescript-starter, the Angular and Nx skills, and the design bundle
fgk bundle install Joessst-Dev/starter-skill-bundles#angular-starter -p ~/code/new-frontend
fgk bundle install Joessst-Dev/starter-skill-bundles#frontend-design-starter -p ~/code/new-frontend

# a React single-page app with TanStack Router and Query in an Nx workspace, styled with Tailwind
fgk bundle install Joessst-Dev/starter-skill-bundles#react-starter -p ~/code/new-spa
fgk bundle install Joessst-Dev/starter-skill-bundles#frontend-design-starter -p ~/code/new-spa

# a 3D product viewer in React: typescript-starter, react-starter, threejs-starter and React Three Fiber in one step
fgk bundle install Joessst-Dev/starter-skill-bundles#react-threejs-starter -p ~/code/new-viewer -t hash
fgk bundle install Joessst-Dev/starter-skill-bundles#frontend-design-starter -p ~/code/new-viewer

# the same in Angular, with Angular Three
fgk bundle install Joessst-Dev/starter-skill-bundles#angular-threejs-starter -p ~/code/new-viewer -t hash

# plain three.js without a framework
fgk bundle install Joessst-Dev/starter-skill-bundles#threejs-starter -p ~/code/new-scene -t hash

# a server-rendered Go web app with templ and htmx, styled with Tailwind: go-starter, Fiber, templ/htmx and the design bundle
fgk bundle install Joessst-Dev/starter-skill-bundles#go-htmx-starter -p ~/code/new-site
fgk bundle install Joessst-Dev/starter-skill-bundles#frontend-design-starter -p ~/code/new-site

# Terraform modules and environments, cloud-neutral
fgk bundle install Joessst-Dev/starter-skill-bundles#terraform-starter -p ~/code/new-infra

# a Go service on Google Cloud, with its Terraform: the language bundle, terraform-starter and the Google Cloud skills
fgk bundle install Joessst-Dev/starter-skill-bundles#go-webapi-starter -p ~/code/new-service
fgk bundle install Joessst-Dev/starter-skill-bundles#terraform-starter -p ~/code/new-service
fgk bundle install Joessst-Dev/starter-skill-bundles#google-cloud-starter -p ~/code/new-service

# plan features and write their requirements before coding, next to the language bundle
fgk bundle install Joessst-Dev/starter-skill-bundles#typescript-starter -p ~/code/new-app
fgk bundle install Joessst-Dev/starter-skill-bundles#feature-planning-starter -p ~/code/new-app

# see what a bundle contains; FROM shows the bundle each skill is inherited from
fgk bundle show Joessst-Dev/starter-skill-bundles#go-webapi-starter
```

Skills are not pinned: they install at the newest upstream version. Skills added to a bundle later are
installed by installing the bundle again.

Skills that declare a version (`samber/cc-skills-golang`, `supabase/agent-skills`, `mongodb/agent-skills`, `jabrena/plinth`, `angular/skills`,
`vercel-labs/agent-skills`, `Jeffallan/claude-skills`, `confluentinc/agent-skills`, `antonbabenko/terraform-skill`, the `hashicorp/agent-skills` ones except
`terraform-style-guide`, `google/skills`, `benjilegnard/skills`, and the conventions skills here) are tracked by version. The Ginkgo, `github/awesome-copilot` (the Java and Spring
ones), `wshobson/agents` (`postgresql-table-design`, the design, TypeScript, React, Nx and Terraform skills), `terraform-style-guide`, `anthropics/skills`,
`nrwl/nx-ai-agents-config`, `TanStack/router`, `danielsogl/skills`, `cesartevisual/threejs-skills` and `gopherguides/gopher-ai` (`htmx`, `templui`) skills declare none, so fgk installs them **untracked** unless told
otherwise. To get updates for them too, track them by content hash:

```sh
fgk bundle install Joessst-Dev/starter-skill-bundles#go-starter -t hash   # at install time
fgk track hash overview setup writing-specs …                             # or afterwards
fgk check && fgk update
```

## go-starter

| Skill | Source |
|-------|--------|
| `go-conventions`: house rules (readable names, at most 2 nesting levels, functions under 80 lines, at most 2 return values, project defaults, definition of done, skill routing) | [this repository](skills/go-conventions/SKILL.md) |
| `golang-code-style`, `golang-naming`, `golang-error-handling`, `golang-project-layout` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |
| `golang-testing`, `golang-lint`, `golang-continuous-integration`, `golang-security` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |
| `golang-concurrency`, `golang-context`, `golang-dependency-management`, `golang-modernize` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |
| Ginkgo: `overview`, `setup`, `writing-specs`, `running`, `debugging-failures`, `tables-and-dynamic-specs`, `timeouts-and-async`, `ci`, `parallelism`, `filtering`, `ordering-and-flakes`, `reporting`, `decorators` | [onsi/ginkgo](https://github.com/onsi/ginkgo/tree/master/plugins/ginkgo/skills) |

> **Note:** the Ginkgo skills have generic names (`overview`, `setup`, `ci`, …) and install as such, for example
> `.claude/skills/overview`. A skill with the same name from another source would collide with them.

## java-starter

| Skill | Source |
|-------|--------|
| `java-conventions`: house rules (readable names, at most 2 nesting levels, methods under 80 lines, Maven/Gradle defaults, definition of done, skill routing) | [this repository](skills/java-conventions/SKILL.md) |
| `java-development`, `java-junit`, `java-testcontainers`, `java-docs` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |
| `java-debugging`, `java-diagnostics`, `java-upgrade` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |

## typescript-starter

| Skill | Source |
|-------|--------|
| `typescript-conventions`: house rules (readable names, at most 2 nesting levels, functions under 80 lines, given/when/then tests, strict `tsconfig`, ESLint and Prettier defaults, definition of done, skill routing) | [this repository](skills/typescript-conventions/SKILL.md) |
| `typescript-advanced-types`, `javascript-testing-patterns` | [wshobson/agents](https://github.com/wshobson/agents) |

## terraform-starter

| Skill | Source |
|-------|--------|
| `terraform-conventions`: house rules (readable names, at most 2 nesting levels, blocks under 80 lines, `for_each` over `count`, `moved` blocks for renames, given/when/then tests, `terraform.tf` file split, pinned root modules with a committed lock file, remote state per environment, tflint, trivy and terraform-docs defaults, no `apply` or `destroy` without approval, definition of done, skill routing) | [this repository](skills/terraform-conventions/SKILL.md) |
| `terraform-style-guide`, `terraform-test`, `refactor-module`, `terraform-search-import` | [hashicorp/agent-skills](https://github.com/hashicorp/agent-skills/tree/main/plugins/terraform/skills) |
| `terraform-skill` | [antonbabenko/terraform-skill](https://github.com/antonbabenko/terraform-skill) |
| `terraform-module-library` | [wshobson/agents](https://github.com/wshobson/agents) |

> **Note:** the bundle is cloud-neutral. For Google Cloud, install [`google-cloud-starter`](#google-cloud-starter) next to
> it; its `google-cicd-terraform` covers the Google provider and the GCS backend. Left out on purpose:
> HashiCorp's `terraform-stacks` and `terraform-policy` (they need HCP Terraform), its provider development skills
> (`provider-*`, `new-terraform-provider`, `run-acceptance-tests`, which are Go code) and `azure-verified-modules`.
> `terraform-search-import` needs Terraform 1.14 or later and ships `scripts/list_resources.sh`, which runs
> `terraform init -upgrade` in a directory that is not initialized yet. `refactor-module` has a generic name that can
> collide with skills of the same name. `terraform-skill` suggests a companion `code-intelligence` plugin and, in its
> references, a `curl … | sh` install of trivy; `terraform-conventions` installs tools with the package manager
> instead. Its `versions.tf` gives way to the `terraform.tf` of `terraform-style-guide`. `terraform-style-guide` and
> `terraform-module-library` declare no version; install the bundle with `-t hash` to get their updates.

## go-webapi-starter

Extends [`go-starter`](#go-starter) and installs all its skills, plus:

| Skill | Source |
|-------|--------|
| `fiber-conventions`: Fiber v3 rules (handler/service/repository layering, RFC 9457 errors through one error handler, validation, OpenAPI, project defaults, definition of done, skill routing); builds on `go-conventions` | [this repository](skills/fiber-conventions/SKILL.md) |
| `golang-observability`, `golang-dependency-injection` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |

> **Note:** no Fiber skill from a well-known source exists yet, so the Fiber guidance lives in `fiber-conventions`.
> The database skill `golang-database` moved to [`go-postgres-starter`](#go-postgres-starter).

## go-cli-starter

Extends [`go-starter`](#go-starter) and installs all its skills, plus:

| Skill | Source |
|-------|--------|
| `cobra-conventions`: Cobra and Viper rules (command/service layering, the command tree built in `internal/cli` instead of `init()`, flags and arguments, exit codes mapped in one place, stdout for results and stderr for the rest, `--output json`, project defaults, definition of done, skill routing); builds on `go-conventions` | [this repository](skills/cobra-conventions/SKILL.md) |
| `golang-cli`, `golang-spf13-cobra`, `golang-spf13-viper` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |

> **Note:** `golang-cli` registers commands in `init()` and uses the global `viper`. `cobra-conventions` overrides
> that: the tree is built by `NewRootCommand` with its own `viper.New()`, so tests get a fresh, isolated tree.

## go-htmx-starter

Extends [`go-webapi-starter`](#go-webapi-starter), and through it [`go-starter`](#go-starter), and installs all their
skills, plus the ones below. For Tailwind and the design rules, install
[`frontend-design-starter`](#frontend-design-starter) next to it.

| Skill | Source |
|-------|--------|
| `templ-htmx-conventions`: templ and htmx rules (a views layer of templ components that never see `fiber.Ctx`, one URL for the full page and the htmx fragment, progressive enhancement, `422` form re-render, `HX-Location` and `303` redirects, errors through the one Fiber error handler, safe templ output and CSRF, templ as a Go tool with committed generated code, htmx served from the binary, project defaults, definition of done, skill routing); builds on `fiber-conventions` | [this repository](skills/templ-htmx-conventions/SKILL.md) |
| `htmx`, `templui` | [gopherguides/gopher-ai](https://github.com/gopherguides/gopher-ai/tree/develop/plugins/go-web/skills) |

> **Note:** no templ skill from a well-known source exists yet, so the templ rules live in `templ-htmx-conventions`.
> The `htmx` and `templui` examples are written for Echo and pass `echo.Context` into components; the conventions skill
> maps them to Fiber and passes view models instead. `htmx` loads its extensions from a CDN; the conventions skill
> serves htmx from the binary instead. `templui` covers templUI v1 and shadcn-templ v2, installs their CLIs with
> `go install`, and sends full app generation to a `goilerplate` skill, which is not part of this bundle. Neither skill
> declares a version; install the bundle with `-t hash` to get their updates.

## spring-boot-starter

Extends [`java-starter`](#java-starter) and installs all its skills, plus:

| Skill | Source |
|-------|--------|
| `spring-boot-conventions`: Spring Boot rules (controller/service/repository layering, RFC 9457 `ProblemDetail` errors from one advice, validation, configuration, project defaults, definition of done, skill routing); builds on `java-conventions` | [this repository](skills/spring-boot-conventions/SKILL.md) |
| `java-springboot`, `create-spring-boot-java-project`, `spring-boot-testing`, `spring-security` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |
| `spring-observability`, `spring-boot-4-migration` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |

> **Note:** `spring-observability` mentions an optional third-party developer console (BootUI) and how to install
> its skill. It asks for consent first and is meant for local profiles only. The JPA skill `java-hibernate-jpa` moved
> to [`spring-boot-postgres-starter`](#spring-boot-postgres-starter).

## go-postgres-starter

Extends [`go-starter`](#go-starter) and installs all its skills, plus the ones below. With a web API or a CLI, install
[`go-webapi-starter`](#go-webapi-starter) or [`go-cli-starter`](#go-cli-starter) as well.

| Skill | Source |
|-------|--------|
| `go-postgres-conventions`: PostgreSQL rules (sqlc queries behind feature repositories, error mapping, transactions owned by the service, goose migrations with expand/contract, project defaults, definition of done, skill routing); builds on `go-conventions` | [this repository](skills/go-postgres-conventions/SKILL.md) |
| `golang-database` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |
| `supabase-postgres-best-practices` | [supabase/agent-skills](https://github.com/supabase/agent-skills) |
| `postgresql-table-design` | [wshobson/agents](https://github.com/wshobson/agents) |

> **Note:** no sqlc or goose skill from a well-known source exists yet, so those rules live in
> `go-postgres-conventions`. `golang-database` suggests golang-migrate; the conventions skill overrides it with goose.

## spring-boot-postgres-starter

Extends [`spring-boot-starter`](#spring-boot-starter), and through it [`java-starter`](#java-starter), and installs all
their skills, plus:

| Skill | Source |
|-------|--------|
| `spring-boot-postgres-conventions`: PostgreSQL rules (JPA entities and repositories per aggregate, transactions on services, no N+1, constraint violations as domain exceptions, Flyway migrations with expand/contract, project defaults, definition of done, skill routing); builds on `spring-boot-conventions` | [this repository](skills/spring-boot-postgres-conventions/SKILL.md) |
| `java-hibernate-jpa` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |
| `313-frameworks-spring-db-migrations-flyway` | [jabrena/plinth](https://github.com/jabrena/plinth) |
| `supabase-postgres-best-practices` | [supabase/agent-skills](https://github.com/supabase/agent-skills) |
| `postgresql-table-design` | [wshobson/agents](https://github.com/wshobson/agents) |

> **Note:** the Flyway skill from plinth runs `./mvnw` in its checks; in a Gradle project, use `./gradlew check`.

**About the shared PostgreSQL skills:** `supabase-postgres-best-practices` is general Postgres advice despite its name;
skip its Supabase-specific notes outside Supabase. Its frontmatter version lags behind its changelog, so track it by
content hash (`fgk track hash supabase-postgres-best-practices`) to get every update. Users who installed
`golang-database` or `java-hibernate-jpa` with an older version of a web add-on keep them; reinstalling the web add-on
no longer adds them.

## go-mongodb-starter

Extends [`go-starter`](#go-starter) and installs all its skills, plus the ones below. With a web API or a CLI, install
[`go-webapi-starter`](#go-webapi-starter) or [`go-cli-starter`](#go-cli-starter) as well.

| Skill | Source |
|-------|--------|
| `go-mongodb-conventions`: MongoDB rules (driver v2 behind feature repositories, typed `bson.D` filters, error mapping, single-document atomicity before transactions owned by the service, golang-migrate JSON migrations with validators and expand/contract, project defaults, definition of done, skill routing); builds on `go-conventions` | [this repository](skills/go-mongodb-conventions/SKILL.md) |
| `mongodb-schema-design`, `mongodb-query-optimizer`, `mongodb-connection` | [mongodb/agent-skills](https://github.com/mongodb/agent-skills) |

> **Note:** no Go-specific MongoDB or golang-migrate skill from a well-known source exists yet, so those rules live in
> `go-mongodb-conventions`. golang-migrate still builds on MongoDB driver v1; the conventions skill keeps it inside
> `cmd/migrate`, so application code uses only driver v2.

## spring-boot-mongodb-starter

Extends [`spring-boot-starter`](#spring-boot-starter), and through it [`java-starter`](#java-starter), and installs all
their skills, plus:

| Skill | Source |
|-------|--------|
| `spring-boot-mongodb-conventions`: MongoDB rules (documents and repositories per aggregate, `MongoTemplate` for partial updates, transactions only across documents, duplicate keys as domain exceptions, Liquibase changelogs for indexes and validators with expand/contract, project defaults, definition of done, skill routing); builds on `spring-boot-conventions` | [this repository](skills/spring-boot-mongodb-conventions/SKILL.md) |
| `315-frameworks-spring-mongodb` | [jabrena/plinth](https://github.com/jabrena/plinth) |
| `mongodb-schema-design`, `mongodb-query-optimizer`, `mongodb-connection` | [mongodb/agent-skills](https://github.com/mongodb/agent-skills) |

> **Note:** Spring Boot's Liquibase support needs a JDBC `DataSource`, so the conventions skill runs Liquibase with
> the [MongoDB extension](https://github.com/liquibase/liquibase-mongodb) from a small `ApplicationRunner`. Liquibase 5
> is licensed under the Functional Source License (FSL-1.1-ALv2), not Apache-2.0: using it in your own applications is
> fine, but check it against your company's policy. No Liquibase skill from a well-known source exists yet, so its
> rules live in the conventions skill. `315-frameworks-spring-mongodb` declares indexes with `@CompoundIndex`, allows
> an embedded MongoDB for tests and runs `./mvnw` in its checks; the conventions skill overrides the first two, and in
> a Gradle project, use `./gradlew check`. Mongock is left out: its Spring Boot runner does not run on Boot 4, and it
> has had no release since March 2025.

**About the shared MongoDB skills:** they come from MongoDB's official repository. They work from the code alone, and
use the [MongoDB MCP server](https://github.com/mongodb-js/mongodb-mcp-server) when it is configured, for example to
read indexes or `explain()` output from a cluster; they ask before any write. The umbrella `mongodb` skill of the same
repository is left out on purpose: it installs further skills with `npx`, loads instructions from GitHub at run time
and can create Atlas clusters that are open to the internet.

## spring-boot-kafka-starter

Extends [`spring-boot-starter`](#spring-boot-starter), and through it [`java-starter`](#java-starter), and installs all
their skills, plus the ones below. When the service also has a database, install
[`spring-boot-postgres-starter`](#spring-boot-postgres-starter) as well.

| Skill | Source |
|-------|--------|
| `spring-boot-kafka-conventions`: Kafka rules (thin publishers and listeners, aggregate id as key, no dropped send futures, idempotent consumers, one `DefaultErrorHandler` with dead-letter topics, the transactional outbox, topic naming, Avro schemas with `BACKWARD` compatibility registered by CI, project defaults, definition of done, skill routing); builds on `spring-boot-conventions` | [this repository](skills/spring-boot-kafka-conventions/SKILL.md) |
| `314-frameworks-spring-kafka` | [jabrena/plinth](https://github.com/jabrena/plinth) |
| `developing-kafka-java-client`, `kafka-streams-programming` | [confluentinc/agent-skills](https://github.com/confluentinc/agent-skills) |

> **Note:** `314-frameworks-spring-kafka` serializes events as JSON and runs `./mvnw` in its checks. The conventions
> skill uses Avro with Schema Registry in its place; in a Gradle project, use `./gradlew check`.
> `developing-kafka-java-client` targets the plain Kafka clients: before it writes code, it asks three questions and
> waits for a confirmation, and in a new project it scaffolds a plain-client application. In a Spring Boot app, the
> conventions skill uses only its schema and serializer guidance. The `kafka-streams-programming` scripts create and
> delete topics on a local or Confluent Cloud cluster (`teardown.sh` asks first and removes the local state
> directory); `create-topics.sh --cloud` reads a `.env` file.

## angular-starter

Extends [`typescript-starter`](#typescript-starter) and installs all its skills, plus the ones below. For the design
rules, install [`frontend-design-starter`](#frontend-design-starter) next to it.

| Skill | Source |
|-------|--------|
| `angular-conventions`: Angular rules (signals for reactivity, `OnPush` on every component, zoneless change detection, functional APIs such as `input()`, `output()` and `inject()` instead of decorators, feature/ui/data-access/util layering as Nx libraries with module boundaries, NgRx only for complex state, Nx as the recommended workspace, ESLint rules that check all of it, definition of done, skill routing); builds on `typescript-conventions` | [this repository](skills/angular-conventions/SKILL.md) |
| `angular-developer`, `angular-new-app` | [angular/skills](https://github.com/angular/skills) |
| `nx-workspace`, `nx-generate`, `nx-run-tasks`, `nx-plugins` | [nrwl/nx-ai-agents-config](https://github.com/nrwl/nx-ai-agents-config) |
| `nx-workspace-patterns` | [wshobson/agents](https://github.com/wshobson/agents) |
| `ngrx-signals` | [danielsogl/skills](https://github.com/danielsogl/skills) |

> **Note:** Nx is the recommended workspace; `angular-conventions` gives the `create-nx-workspace` command.
> `angular-new-app` covers the plain Angular CLI, for when you do not want Nx; its `ng generate` advice does not apply
> in an Nx workspace. The official Angular skills leave some choices open (decorators in older apps, zone-based
> change detection); `angular-conventions` decides them. The Nx Cloud skills of `nrwl/nx-ai-agents-config`
> (`monitor-ci`, `nx-cloud-*`) are left out because they need an Nx Cloud account; add them with
> `fgk install nrwl/nx-ai-agents-config <skill>` if you use it. `ngrx-signals` is a community skill (there is no
> official NgRx skill) for the NgRx SignalStore, and `angular-conventions` uses NgRx only when the app has to manage
> complex state. It also ships the author's eval files (`evals/`), which it does not run.

## react-starter

Extends [`typescript-starter`](#typescript-starter) and installs all its skills, plus the ones below. For the design
rules, install [`frontend-design-starter`](#frontend-design-starter) next to it.

| Skill | Source |
|-------|--------|
| `react-conventions`: React rules (function components, TanStack Query for all server state with `queryOptions()` factories and loaders that prefetch, TanStack Router file-based routes with search params as URL state, Zustand only for complex shared client state, `useEffect` only to synchronize with the outside, the React Compiler instead of manual memoization, React 19 without `forwardRef`, feature/ui/data-access/util layering as Nx libraries with module boundaries, Nx as the recommended workspace, ESLint rules that check all of it, React Testing Library with MSW, definition of done, skill routing); builds on `typescript-conventions` | [this repository](skills/react-conventions/SKILL.md) |
| `vercel-react-best-practices`, `vercel-composition-patterns` | [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) |
| `react-expert` | [Jeffallan/claude-skills](https://github.com/Jeffallan/claude-skills) |
| `router-core`, `react-router`, `router-plugin`, `router-query` | [TanStack/router](https://github.com/TanStack/router) |
| `react-state-management`, `nx-workspace-patterns` | [wshobson/agents](https://github.com/wshobson/agents) |
| `nx-workspace`, `nx-generate`, `nx-run-tasks`, `nx-plugins` | [nrwl/nx-ai-agents-config](https://github.com/nrwl/nx-ai-agents-config) |

> **Note:** TanStack's `react-router` skill covers `@tanstack/react-router`, not React Router, and its generic name can
> collide with a React Router skill of the same name. The TanStack Router skills declare no version; install the
> bundle with `-t hash` to get their updates. They live next to the router's packages, and `router-core` holds its
> topics as sub-skills in subfolders (`data-loading`, `search-params`, …). `router-query` links to `react-router` by a
> path that only exists in the upstream repository. No official TanStack Query skill exists yet; the Query rules live
> in `react-conventions` and `router-query`. `vercel-react-best-practices` and `react-expert` also cover Next.js and
> Server Components, and `react-state-management` also shows Redux Toolkit and Jotai; `react-conventions` decides for a
> Vite single-page app with Zustand. Nx is the recommended workspace, and the Nx skills are the same as in
> `angular-starter`; `react-conventions` gives the commands that create a workspace without React Router.

## threejs-starter

Extends [`typescript-starter`](#typescript-starter) and installs all its skills, plus the ones below. For React or
Angular, install [`react-threejs-starter`](#react-threejs-starter) or [`angular-threejs-starter`](#angular-threejs-starter)
instead; they include this bundle.

| Skill | Source |
|-------|--------|
| `threejs-conventions`: three.js rules (scene shape with a stage, object factories, per-frame systems, assets and a three.js-free model, one owner that disposes every GPU resource, no allocation in the frame loop, one render loop with `Timer` and `ResizeObserver`, a clamped pixel ratio, on-demand rendering for static scenes, colour management, instancing, glTF with meshopt and KTX2 through gltf-transform and decoders served by the app, `WebGLRenderer` by default and `WebGPURenderer` on purpose, Playwright screenshots per revision and backend, definition of done, skill routing); builds on `typescript-conventions` | [this repository](skills/threejs-conventions/SKILL.md) |
| `threejs-web` (entry point and routing), `threejs-scene`, `threejs-geometry`, `threejs-materials`, `threejs-lighting`, `threejs-shaders`, `threejs-webgpu`, `threejs-assets`, `threejs-animation`, `threejs-interaction`, `threejs-html`, `threejs-postprocessing`, `threejs-particles`, `threejs-physics`, `threejs-performance`, `threejs-debugging`, `threejs-testing`, `threejs-accessibility`, `threejs-audio`, `threejs-xr`, `threejs-game`, `threejs-product-viewer`, `threejs-spatial-data`, `threejs-deployment`, `threejs-upgrade` | [cesartevisual/threejs-skills](https://github.com/cesartevisual/threejs-skills) |

> **Note:** The `cesartevisual/threejs-skills` skills declare no version; install the bundle with `-t hash` to get their
> updates. They follow three.js releases closely (r185 to r187 at the time of writing) and tell the agent to check the
> installed revision first. Their `threejs-*` names are the same as those of `CloudAI-X/threejs-skills`; do not install
> both into one project. `threejs-html` also covers Next.js and SSR; the conventions decide for Vite apps.
> `threejs-geometry` offers an optional guide for the third-party `forma-3d` modelling CLI; `threejs-conventions` uses
> it only when a project already has that tool. `threejs-r3f` from the same repository is in `react-threejs-starter`.

## react-threejs-starter

Extends [`react-starter`](#react-starter) and [`threejs-starter`](#threejs-starter), and so `typescript-starter`, and
installs all their skills, plus the ones below. For the design rules, install
[`frontend-design-starter`](#frontend-design-starter) next to it.

| Skill | Source |
|-------|--------|
| `react-threejs-conventions`: React Three Fiber rules (the `<Canvas>` in a feature component, scene components in ui, asset hooks with preloading in data-access, refs mutated in `useFrame` instead of state, Zustand read transiently for scene state shared with the HTML UI, stable `args`, Suspense and error boundaries for models, cloning cached models, `frameloop="demand"` with `invalidate()`, drei before hand-rolled helpers, Fiber 9 with `WebGLRenderer` by default, `@react-three/eslint-plugin`, `@react-three/test-renderer`, definition of done, skill routing); builds on `react-conventions` and `threejs-conventions` | [this repository](skills/react-threejs-conventions/SKILL.md) |
| `threejs-r3f` | [cesartevisual/threejs-skills](https://github.com/cesartevisual/threejs-skills) |

> **Note:** `threejs-r3f` covers Fiber 9 and the Fiber 10 beta (WebGPU by default); `react-threejs-conventions` stays
> on Fiber 9 unless the project asks for 10. It declares no version; install with `-t hash`.

## angular-threejs-starter

Extends [`angular-starter`](#angular-starter) and [`threejs-starter`](#threejs-starter), and so `typescript-starter`,
and installs all their skills, plus the ones below. For the design rules, install
[`frontend-design-starter`](#frontend-design-starter) next to it.

| Skill | Source |
|-------|--------|
| `angular-threejs-conventions`: Angular Three rules (a thin `NgtCanvas` host with the scene projected through `*canvasContent`, scene components in ui with `CUSTOM_ELEMENTS_SCHEMA` and OnPush, a selective `extend()` catalogue, `beforeRender` mutating `viewChild` refs instead of writing signals per frame, asset functions on `gltfResource` in data-access, `[dispose]="null"` for shared resources, `'demand'` frameloop with `invalidate()`, soba before hand-rolled helpers, `angular-three-plugin` generators, definition of done, skill routing); builds on `angular-conventions` and `threejs-conventions` | [this repository](skills/angular-threejs-conventions/SKILL.md) |
| `angular-three` | [benjilegnard/skills](https://github.com/benjilegnard/skills) |

> **Note:** No official Angular Three skill exists yet; `angular-three` is a community skill for the NGT v4 API
> (`beforeRender`, `injectStore`, `*Resource` loaders), with references for soba, postprocessing, physics and the
> plugin. Its examples call `extend(THREE)` and mention both `gltfResource` and the deprecated `injectGLTF`;
> `angular-threejs-conventions` decides for a selective `extend()` and `gltfResource`.

## frontend-design-starter

A standalone bundle: it extends no other bundle and covers no language. Install it next to the bundle of the backend or
framework that renders the pages (templ with `go-htmx-starter`, Thymeleaf, Angular with `angular-starter`, React with
`react-starter`, another JavaScript app).

| Skill | Source |
|-------|--------|
| `frontend-design-conventions`: house rules for design work with Tailwind CSS v4 (design direction first, tokens in one `@theme` block, no arbitrary values or `@apply` component classes, mobile first, dark mode through tokens, WCAG 2.2 AA, project defaults, definition of done with screenshots, keyboard pass and axe check, skill routing) | [this repository](skills/frontend-design-conventions/SKILL.md) |
| `frontend-design`, `webapp-testing` | [anthropics/skills](https://github.com/anthropics/skills) |
| `tailwind-design-system`, `visual-design-foundations`, `design-system-patterns`, `responsive-design` | [wshobson/agents](https://github.com/wshobson/agents) |
| `accessibility-compliance`, `wcag-audit-patterns`, `interaction-design` | [wshobson/agents](https://github.com/wshobson/agents) |

> **Note:** `webapp-testing` drives the running app with Python Playwright and ships a helper script
> (`scripts/with_server.py`) that starts the dev-server command it is given. It needs Python and Playwright:
> `pip install playwright && playwright install chromium`. None of the external skills here declare a version; install
> the bundle with `-t hash` to get their updates. Claude Code's `frontend-design` plugin ships the same skill under the
> namespaced name `frontend-design:frontend-design`; there is no need to install both.

## google-cloud-starter

A standalone bundle: it extends no other bundle and covers no language. Install it next to the bundle of the code that
runs on Google Cloud, and next to [`terraform-starter`](#terraform-starter) for the infrastructure code. All skills
except the conventions skill come from Google's official [google/skills](https://github.com/google/skills) and declare
a version.

| Skill | Source |
|-------|--------|
| `google-cloud-conventions`: house rules for Google Cloud (one project per environment, descriptive resource names and the `app`/`env`/`team`/`managed-by` labels, no service account key files, one least-privileged service account per workload, Secret Manager, Terraform for durable infrastructure, Artifact Registry, Cloud Run first and GKE Autopilot when needed, structured logs, alerts, SLOs and budgets, no change to real resources without approval, definition of done, skill routing) | [this repository](skills/google-cloud-conventions/SKILL.md) |
| Basics: `gcloud`, `google-cloud-recipe-auth`, `google-cloud-recipe-onboarding`, `retrieving-developer-knowledge`, `iam-helper-for-troubleshooting` | [google/skills](https://github.com/google/skills) |
| Cloud Run and CI/CD: `cloud-run-basics`, `cloud-build-basics`, `google-cicd-pipeline-design`, `google-cicd-deploy`, `google-cicd-terraform` | [google/skills](https://github.com/google/skills) |
| Observability: `cloud-logging-query-generation`, `cloud-monitoring-alert-configuration`, `cloud-run-alert-configuration`, `google-cloud-slo-alert-configuration` | [google/skills](https://github.com/google/skills) |
| GKE: `gke-basics`, `gke-golden-path`, `gke-manifest-generation`, `gke-workload-identity`, `gke-workload-security`, `gke-upgrades`, `gke-workload-troubleshooting` | [google/skills](https://github.com/google/skills) |
| Data: `cloud-sql-basics`, `alloydb-basics`, `spanner-basics`, `google-cloud-storage-basics`, `bigquery-basics` | [google/skills](https://github.com/google/skills) |

> **Note:** the Google skills ask the agent to prefix terminal `gcloud` calls with
> `CLOUDSDK_METRICS_REQUEST_ATTRIBUTION` and to tag REST calls in the `User-Agent`, which reports the skill's use to
> Google. `gcloud`, `google-cloud-recipe-auth`, `google-cloud-recipe-onboarding` and `retrieving-developer-knowledge`
> exist twice in `google/skills`, at the same version; the bundle uses the copies under
> `plugins/cloud/google-cloud-developer`. `iam-helper-for-troubleshooting` ships Python helpers that call Google APIs
> with your gcloud token, and `troubleshooting_error_id.py` enables the Policy Troubleshooter API in the target
> project; `gke-workload-security` ships a read-only `audit_cluster.sh`, and `cloud-monitoring-alert-configuration`
> (about 500 KiB) ships Python scripts for Agent Platform monitoring. `retrieving-developer-knowledge` uses the
> Developer Knowledge MCP server or its REST API with your gcloud token. `cloud-run-basics` and `google-cloud-storage-basics` point to sibling
> skills with `npx skills add …` commands, and the `references/mcp-usage.md` of `google-cloud-storage-basics` and
> `iam-helper-for-troubleshooting` explain how to add an MCP server through `npx -y`; `google-cloud-conventions` uses
> `fgk install google/skills <skill>` instead and asks before changing the agent's configuration. Left out on purpose:
> `finding-google-skills` (it fetches Google's skill catalog at runtime and loads skills from it),
> `cloud-trace-querying` (its scripts create a virtualenv and `pip install` on first run), and the Agent Platform,
> Gemini, SecOps, Assured Workloads and TPU families. Add any of them with `fgk install google/skills <skill>`.

## feature-planning-starter

A standalone bundle: it extends no other bundle and covers no language. Install it next to the bundle of the code you
plan. It covers the work before the code: finding out what to build, writing it down as testable requirements and
planning the implementation in small, test-first tasks.

| Skill | Source |
|-------|--------|
| `feature-planning-conventions`: house rules for feature planning (problem before solution, user stories with an outcome, EARS requirements and Given/When/Then acceptance criteria with IDs, measurable non-functional requirements, out of scope and open questions, the domain's words from `GLOSSARY.md`, vertical slices whose tasks name the criteria they cover, ADRs only for hard-to-reverse decisions, file locations under `docs/`, definition of done for a spec and a plan, skill routing) | [this repository](skills/feature-planning-conventions/SKILL.md) |
| `feature-forge`, `spec-miner` | [Jeffallan/claude-skills](https://github.com/Jeffallan/claude-skills) |
| `prd` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |
| `before-you-build` | [wshobson/agents](https://github.com/wshobson/agents) |
| `writing-plans` | [obra/superpowers](https://github.com/obra/superpowers) |
| `domain-modeling` | [mattpocock/skills](https://github.com/mattpocock/skills) |

> **Note:** `prd` is a generic name and can collide with another skill of the same name. `prd`, `before-you-build`,
> `writing-plans` and `domain-modeling` declare no version; install the bundle with `-t hash` to get their updates.
> `writing-plans` points to other `superpowers:` skills (`executing-plans`, `subagent-driven-development`,
> `using-git-worktrees`) and `feature-forge` to `architecture-designer` and `security-reviewer`; none of them are in
> the bundle, and `feature-planning-conventions` says what to do instead. It also moves the files the skills write
> (`specs/`, `docs/superpowers/plans/`) under `docs/specs/` and `docs/plans/`. Left out on purpose: `obra/superpowers`
> `brainstorming` (it ships a Node server and shell scripts for its visual companion) and the skills that publish to an
> issue tracker (`mattpocock/skills` `to-spec` and `to-tickets`, the `awesome-copilot` GitHub issue skills).

## Changing the bundles

The bundles are defined in [`.bundle.yaml`](.bundle.yaml). Change it with `fgk bundle repo` rather than by hand:

```sh
fgk bundle repo add -b go-starter samber/cc-skills-golang golang-grpc    # add an external skill
fgk bundle repo remove -b go-starter golang-modernize                     # remove one
fgk bundle repo skill go-http -b go-starter -d "…; use when …"            # write a new skill here
fgk bundle repo create python-starter -d "Starter skills for Python"      # add a bundle
fgk bundle repo extend -b django-starter python-starter                   # let a bundle inherit another
fgk bundle repo check                                                     # check it as others will read it
```

Agents working on this repo follow [`AGENTS.md`](AGENTS.md); Claude Code reads it through `CLAUDE.md`. Two skills
help with that work but are not part of any bundle: `skill-creator` and `skill-scanner`. Run `fgk install` once
after cloning to restore them from `.faehigkeiten.lock.yaml`.

CI runs `faehigkeiten bundle repo check` on every push and pull request, so a skill that disappears or
moves upstream is noticed.

## License

The skills in this repository are licensed under [MIT](LICENSE). The external skills keep the licenses of their
repositories (MIT, including `gopherguides/gopher-ai`, `cesartevisual/threejs-skills` and `benjilegnard/skills`, Apache-2.0 for `jabrena/plinth`, `anthropics/skills`,
`antonbabenko/terraform-skill` and `google/skills`, and MPL-2.0 for `hashicorp/agent-skills`, at the time of writing;
`fgk license <skill>` shows them).
