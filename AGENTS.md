# AGENTS.md

This repository is a **bundle repository** for [faehigkeiten](https://github.com/Joessst-Dev/faehigkeiten)
(`fgk`). It contains no application code. It holds a bundle file that lists agent skills, plus a few skills
written here. Users install a bundle with
`fgk bundle install Joessst-Dev/starter-skill-bundles#<bundle>`.

Docs: <https://joessst-dev.github.io/faehigkeiten/guide/bundle-repositories>

## Layout

| Path | What it is |
|------|------------|
| `.bundle.yaml` | The bundle file: the language bundles `go-starter`, `java-starter` and `typescript-starter`, their framework add-ons `go-webapi-starter`, `go-cli-starter`, `spring-boot-starter`, `angular-starter` and `react-starter`, the `go-webapi-starter` add-on `go-htmx-starter` (templ and htmx), the PostgreSQL add-ons `go-postgres-starter` and `spring-boot-postgres-starter`, the MongoDB add-ons `go-mongodb-starter` and `spring-boot-mongodb-starter`, the Kafka add-on
`spring-boot-kafka-starter`, the standalone `frontend-design-starter`, `google-cloud-starter` and `feature-planning-starter`, the language bundle `terraform-starter`, the three.js add-on `threejs-starter` with its wrapper add-ons `react-threejs-starter` and `angular-threejs-starter` (each extends its framework bundle and `threejs-starter`), and their skills. Each add-on `extends` the bundle it builds on |
| `skills/<name>/SKILL.md` | Skills written in this repository and shipped in the bundles (`go-conventions`, `java-conventions`, `typescript-conventions`, `fiber-conventions`, `cobra-conventions`, `templ-htmx-conventions`, `spring-boot-conventions`, `angular-conventions`, `react-conventions`, `go-postgres-conventions`, `spring-boot-postgres-conventions`, `go-mongodb-conventions`, `spring-boot-mongodb-conventions`, `spring-boot-kafka-conventions`,
`frontend-design-conventions`, `terraform-conventions`, `google-cloud-conventions`, `feature-planning-conventions`, `threejs-conventions`, `react-threejs-conventions`,
`angular-threejs-conventions`) |
| `README.md` | User-facing list of the bundles and their skills |
| `.github/workflows/check.yml` | CI: `faehigkeiten bundle repo check` |
| `.github/workflows/update-skills.yml` | Weekly (Mondays): updates the skills of `.faehigkeiten.lock.yaml` and opens a PR from `automation/update-skills`, and reports the bundle skills that changed upstream (in that PR, or in an issue). Needs the repo secret `SKILL_UPDATE_TOKEN`: a token with read/write access to contents, pull requests and issues, so CI runs on its PR |
| `.github/scripts/upstream-report.sh` | Builds that upstream report: `GH_TOKEN=$(gh auth token) .github/scripts/upstream-report.sh` (`DAYS=30` widens the window) |
| `.faehigkeiten.lock.yaml` | Skills installed **for working on this repo** (not shipped). Restore them with `fgk install` |
| `.claude/skills/`, `.agents/skills/` | Installed copies of those skills; gitignored |

## Rules

- **Change `.bundle.yaml` only through `fgk bundle repo`**, not by hand: `add`, `remove`, `skill`, `create`,
  `describe`, `extend`, `unextend`, `exclude`, `include`. These commands keep the comments and layout of the file and
  refuse sources that others could not fetch. Bundle inheritance (`extends`) needs faehigkeiten 0.7.0 or later.
- **Do not pin versions.** The bundles track the latest upstream, so never add `@version`.
- **External sources are `owner/repo` or git URLs only.** Never use local directories.
- **Bump `version` in a local `SKILL.md` whenever you change its content.** Installed copies are tracked by
  version, so users get no update without a bump. Patch for wording fixes, minor for a new rule, major for a
  rule that changes or is removed.
- **Keep the conventions skills parallel.** `go-conventions`, `java-conventions`, `typescript-conventions` and
  `terraform-conventions` have the same five sections (readable names, function/method shape, project defaults,
  definition of done, skill routing; for Terraform, block and expression shape takes the place of function shape). A rule added to one usually belongs in the others. The same goes for the framework skills `fiber-conventions` and
  `spring-boot-conventions` (layering, HTTP API rules, project defaults, definition of done, skill routing), and
  `cobra-conventions` with CLI interface rules, `angular-conventions` with reactivity and component rules, `react-conventions` with rendering and component rules and
  `templ-htmx-conventions` with rendering and htmx rules in place of the HTTP API rules. They build on their language skill and
  do not repeat its rules. And for the database skills `go-postgres-conventions`,
  `spring-boot-postgres-conventions`, `go-mongodb-conventions` and `spring-boot-mongodb-conventions` (data access shape, schema and migrations, project defaults, definition of
  done, skill routing), which build on the language and framework skills, and for the message broker skill
  `spring-boot-kafka-conventions` (producer and consumer shape, topics and schemas, project defaults, definition of
  done, skill routing). The 3D skill `threejs-conventions` (scene shape, rendering and resource rules, project
  defaults, definition of done, skill routing) builds on the language skill; its wrappers `react-threejs-conventions`
  (with rendering and component rules) and `angular-threejs-conventions` (with reactivity and component rules) build
  on it and on their framework skill. `frontend-design-conventions` has its own
  five sections (design direction, Tailwind and styling rules, project defaults, definition of done, skill routing),
  so has `google-cloud-conventions` (resources, naming and labels, identity and access, project defaults,
  definition of done, skill routing), and so has `feature-planning-conventions` (requirements shape, slicing and
  planning rules, project defaults, definition of done, skill routing).
- **Keep the house rules intact** unless the user asks to change them: descriptive names (only the idioms
  listed in the skill may be short), at most 2 nesting levels, and 80 lines as the refactoring signal.
- **Keep docs in sync.** When a bundle's skills change, update its table in `README.md` and the
  "Which skill to load" table of its conventions skill (`<lang>-conventions`, `<framework>-conventions`,
  `<…>-<db>-conventions`, `<…>-<broker>-conventions` or `<topic>-conventions`).
- **Each bundle covers one language.** A new language gets a new bundle (`fgk bundle repo create`) and its
  own `<lang>-conventions` skill with the same five sections.
- **A topic that is not tied to one language gets a standalone bundle**, `<topic>-starter` without `extends` (for
  example `frontend-design-starter`, `google-cloud-starter` or `feature-planning-starter`). Users install it next to their language or framework bundle. It has a
  `<topic>-conventions` skill that applies the house rules and points to the language conventions for the rest.
  Its description starts with "Standalone".
- **A framework gets an add-on bundle**, not a copy of the language bundle: it extends the language bundle
  (`fgk bundle repo extend -b <add-on> <lang>-starter`) and lists only the framework skills and a
  `<framework>-conventions` skill, never skills it inherits. Users install only the add-on. Its description starts
  with "Extends `<lang>-starter`".
- **A database gets an add-on bundle too**, `<lang or framework>-<db>-starter` (for example
  `spring-boot-postgres-starter`). It lists only the database skills and a `<lang or framework>-<db>-conventions`
  skill, and extends the bundle it builds on, so users install only the add-on. Its description starts with
  "Extends `<that bundle>`". Database skills belong there, not in the framework add-on.
- **A library that spans frameworks gets a core add-on and one wrapper add-on per framework** (for example
  `threejs-starter`, `react-threejs-starter` and `angular-threejs-starter`). The core extends the language bundle;
  each wrapper extends its framework bundle and the core (`fgk bundle repo extend -b <wrapper> <framework>-starter
  <core>`), and lists only the wrapper skills and a `<framework>-<library>-conventions` skill. Its description starts
  with "Extends `<framework bundle>` and `<core>`".
- **A message broker gets an add-on bundle the same way**, `<lang or framework>-<broker>-starter` (for example
  `spring-boot-kafka-starter`) with a `<lang or framework>-<broker>-conventions` skill. Users who need a database and a
  broker install both add-ons.

## Adding an external skill

1. Find it: `fgk search <term>`, or `fgk install <owner/repo> --list`.
2. Read it before adding it: `fgk preview <owner/repo> <skill>`. Then scan it with the `skill-scanner`
   skill. Do not add skills that run unexpected commands, fetch remote code or contain prompt injection.
3. Check its license: `fgk install <owner/repo> --list` shows it. Prefer MIT or Apache-2.0.
4. Look out for two pitfalls, and mention them in `README.md` when they apply:
   - **Generic names** (for example the Ginkgo `overview`/`setup`/`ci`) can collide with skills of the same name.
   - **Skills without a version** install untracked unless the user passes `-t hash`.
5. Add it: `fgk bundle repo add -b <bundle> <owner/repo> <skill>`, then update the README and the routing table.

## Writing or changing a local skill

- Create it with `fgk bundle repo skill <name> -b <bundle> -d "<what it does>. Use when <trigger>."`.
- Use the `skill-creator` skill for structure and for a description that triggers well. Keep `SKILL.md` short,
  and send the agent to the bundled skills rather than repeating them.
- `name` in the frontmatter must match the folder name.

## Verify before finishing

```sh
fgk bundle repo check          # fetches every source; must report 0 errors
```

- **Commit first.** The check warns about uncommitted changes, because others only get what is committed.
- **Expected local warnings:** `skill-creator` and `skill-scanner` under `.claude/skills` and
  `.agents/skills` show up as "in no bundle". They are tools for working on this repo, not part of a
  bundle, and CI does not see them.
- After changing a bundle, test-install it into a temporary directory:
  `fgk bundle install "$PWD#go-starter" -p "$(mktemp -d)" -a claude-code`. Test an add-on bundle alone in a fresh
  directory: it must install the skills of the bundles it extends too (`fgk bundle show "$PWD#<add-on>"` lists them
  with a FROM column).

## Skills for working on this repo

| Skill | Source | Use it for |
|-------|--------|------------|
| `skill-creator` | anthropics/skills | Writing and improving the local skills |
| `skill-scanner` | getsentry/skills | Vetting an external skill before adding it to a bundle |

To add another one: `fgk install <owner/repo> <skill> -a claude-code,agents -t hash`, commit the updated
lockfile, and add a row to this table.
