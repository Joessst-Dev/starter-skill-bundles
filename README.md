# starter-skill-bundles

Starter [skill bundles](https://joessst-dev.github.io/faehigkeiten/guide/bundle-repositories) for
[faehigkeiten](https://github.com/Joessst-Dev/faehigkeiten) (`fgk`). Each bundle installs a curated set of
agent skills into a new project in one step, for Claude Code, Codex, Copilot, Cursor and the other agents
fgk supports.

| Bundle | For |
|--------|-----|
| [`go-starter`](#go-starter) | Go services and CLIs |
| [`java-starter`](#java-starter) | Plain Java projects with Maven or Gradle |
| [`go-webapi-starter`](#go-webapi-starter) | Add-on to `go-starter`: HTTP APIs with Fiber v3 |
| [`spring-boot-starter`](#spring-boot-starter) | Add-on to `java-starter`: Spring Boot 4 applications |

The add-on bundles hold only the framework skills. Install the language bundle first, then the add-on.

## Usage

```sh
# install a bundle into a project
fgk bundle install Joessst-Dev/starter-skill-bundles#go-starter -p ~/code/new-service

# or link it, so it follows this repository
fgk bundle import Joessst-Dev/starter-skill-bundles#java-starter
fgk bundle install java-starter -p ~/code/new-app

# a web API: the language bundle, then its add-on
fgk bundle install Joessst-Dev/starter-skill-bundles#go-starter -p ~/code/new-api
fgk bundle install Joessst-Dev/starter-skill-bundles#go-webapi-starter -p ~/code/new-api

# see what a bundle contains
fgk bundle show Joessst-Dev/starter-skill-bundles#go-starter
```

Skills are not pinned: they install at the newest upstream version. Skills added to a bundle later are
installed by installing the bundle again.

Skills that declare a version (`samber/cc-skills-golang` and the conventions skills here) are tracked by
version. The Ginkgo and `github/awesome-copilot` skills (the Java and Spring ones) declare none, so fgk installs them **untracked**
unless told otherwise. To get updates for them too, track them by content hash:

```sh
fgk bundle install Joessst-Dev/starter-skill-bundles#go-starter -t hash   # at install time
fgk track hash overview setup writing-specs …                             # or afterwards
fgk check && fgk update
```

## go-starter

| Skill | Source |
|-------|--------|
| `go-conventions`: house rules (readable names, at most 2 nesting levels, functions under 80 lines, project defaults, definition of done, skill routing) | [this repository](skills/go-conventions/SKILL.md) |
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

## go-webapi-starter

Install it on top of [`go-starter`](#go-starter).

| Skill | Source |
|-------|--------|
| `fiber-conventions`: Fiber v3 rules (handler/service/repository layering, RFC 9457 errors through one error handler, validation, OpenAPI, project defaults, definition of done, skill routing); builds on `go-conventions` | [this repository](skills/fiber-conventions/SKILL.md) |
| `golang-database`, `golang-observability`, `golang-dependency-injection` | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) |

> **Note:** no Fiber skill from a well-known source exists yet, so the Fiber guidance lives in `fiber-conventions`.

## spring-boot-starter

Install it on top of [`java-starter`](#java-starter).

| Skill | Source |
|-------|--------|
| `spring-boot-conventions`: Spring Boot rules (controller/service/repository layering, RFC 9457 `ProblemDetail` errors from one advice, validation, configuration, project defaults, definition of done, skill routing); builds on `java-conventions` | [this repository](skills/spring-boot-conventions/SKILL.md) |
| `java-springboot`, `create-spring-boot-java-project`, `spring-boot-testing`, `spring-security` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |
| `spring-observability`, `java-hibernate-jpa`, `spring-boot-4-migration` | [github/awesome-copilot](https://github.com/github/awesome-copilot) |

> **Note:** `spring-observability` mentions an optional third-party developer console (BootUI) and how to install
> its skill. It asks for consent first and is meant for local profiles only.

## Changing the bundles

The bundles are defined in [`.bundle.yaml`](.bundle.yaml). Change it with `fgk bundle repo` rather than by hand:

```sh
fgk bundle repo add -b go-starter samber/cc-skills-golang golang-grpc    # add an external skill
fgk bundle repo remove -b go-starter golang-modernize                     # remove one
fgk bundle repo skill go-http -b go-starter -d "…; use when …"            # write a new skill here
fgk bundle repo create python-starter -d "Starter skills for Python"      # add a bundle
fgk bundle repo check                                                     # check it as others will read it
```

Agents working on this repo follow [`AGENTS.md`](AGENTS.md); Claude Code reads it through `CLAUDE.md`. Two skills
help with that work but are not part of any bundle: `skill-creator` and `skill-scanner`. Run `fgk install` once
after cloning to restore them from `.faehigkeiten.lock.yaml`.

CI runs `faehigkeiten bundle repo check` on every push and pull request, so a skill that disappears or
moves upstream is noticed.

## License

The skills in this repository are licensed under [MIT](LICENSE). The external skills keep the licenses of their
repositories (all MIT at the time of writing; `fgk license <skill>` shows them).
