---
name: feature-planning-conventions
description: 'House conventions for feature planning and requirements engineering: requirements shape (user stories, EARS, Given/When/Then), slicing and planning rules, where specs, plans, glossary and ADRs live, the definition of done and which bundled skill to load. Use when defining a new feature, gathering or writing requirements, a spec, PRD, user stories or acceptance criteria, planning an implementation, naming domain concepts or recording a design decision.'
version: 0.1.0
---

# Feature planning conventions

These rules apply before code is written: when a feature is defined, its requirements are gathered and written down,
and its implementation is planned. Where they disagree with the bundled skills (`feature-forge`, `prd`,
`spec-miner`, `writing-plans`, `domain-modeling`), these rules win. The code the plan describes follows its own
conventions skill (`go-conventions`, `java-conventions`, `typescript-conventions`, `terraform-conventions` and their
framework skills).

The house rules hold for planned code too, so a plan must not ask for code that breaks them: descriptive names
(`calculateInvoiceTotal`, not `calc`), at most 2 levels of nested conditionals or loops, and 80 lines as the signal to
split a function. Name things in specs and plans the way the code will name them.

## 1. Requirements shape

- **Problem before solution.** Write down who has the problem, what they do today and why it matters now, before any
  screen, endpoint or table. If the request names only a solution, ask what it is for.
- **Look before you ask.** In an existing project, read the code the feature touches first; use `spec-miner` to
  write down what it does today. Never ask what the code or the earlier conversation already answers.
- **Ask, do not invent.** A missing constraint (users, volumes, deadlines, data sensitivity) is an open question,
  not a guess. `feature-forge` has the interview questions; ask a few at a time, with choices where they can be named.
- **User stories with an outcome**: `As a <role>, I want <capability> so that <outcome>`. A story without a
  "so that" is a task, not a story.
- **System behaviour in EARS** (`When <trigger>, the <system> shall <response>.`), one behaviour per requirement,
  with an ID (`FR-1`). See `feature-forge` for the patterns.
- **Acceptance criteria as Given/When/Then**, each with an ID (`AC-1`), each one a test someone could write.
  Cover the error and empty cases, not only the happy path.
- **Non-functional requirements are measurable**: "p95 under 300 ms for 10 000 orders", not "fast"; "only the
  order's owner can read it", not "secure".
- **Every spec lists what is out of scope and what is still open.** An empty list means you checked, not that you
  skipped it.
- **Use the domain's words.** Terms in a spec match `GLOSSARY.md`. A new or changed term is settled with the user and
  written to the glossary first (`domain-modeling`); one concept has one name across spec, plan and code.

## 2. Slicing and planning rules

- **Check the idea before planning a big one.** For a new product or a feature whose demand is unclear, run
  `before-you-build` first and plan the smallest slice that tests the riskiest assumption.
- **A PRD for a product or a multi-team feature** (`prd`); a spec is enough for a feature one team builds.
- **Slice vertically.** Each slice delivers one user-visible behaviour end to end, can ship on its own and has
  its own tests. "Database layer first, API later" is not a slice.
- **Every task names the acceptance criteria it covers** (`covers AC-2, AC-3`), and every criterion is covered by
  at least one task.
- **The plan decides what the implementer cannot**: files, names, signatures and the test that proves each task
  (`writing-plans`). It does not contain the code itself.
- **Tests first.** Each task starts with a failing test for its criterion and ends with the project's checks
  passing.
- **Record a decision when it is hard to reverse, surprising without context and a real trade-off**, as a short
  ADR (`domain-modeling`'s bar and format). Do not write ADRs for the obvious choice.

## 3. Project defaults

For a project that has no locations of its own yet (existing locations win):

| What | Where |
|------|-------|
| Spec of a feature | `docs/specs/<feature>.md` (not `feature-forge`'s `specs/<feature>.spec.md`) |
| What existing code does | `docs/specs/<area>-current.md` (not `spec-miner`'s `specs/<project>_reverse_spec.md`) |
| PRD | `docs/prd/<product-or-feature>.md` |
| Implementation plan | `docs/plans/YYYY-MM-DD-<feature>.md` (not `writing-plans`' `docs/superpowers/plans/`) |
| Domain glossary | `GLOSSARY.md` at the root, or `GLOSSARY-MAP.md` for several contexts (`domain-modeling`) |
| Decision records | `docs/adr/NNNN-<slug>.md` (`domain-modeling`) |

- Use kebab-case file names that say what the feature is (`docs/specs/invoice-export.md`, not `docs/specs/spec1.md`).
- A plan links its spec, and the spec links its ADRs, so one can be read from the other.
- `writing-plans` mentions other `superpowers:` skills (`executing-plans`, `subagent-driven-development`,
  `using-git-worktrees`) that this bundle does not ship. Skip those steps; carry out the plan task by task with the
  language conventions skill.
- `feature-forge` mentions `architecture-designer` and `security-reviewer`, which are not in the bundle either. For
  pre-discovery, explore the code yourself or use an `Explore` subagent.
- When `spec-miner` maps configuration, read `.env.example` and config code, not real `.env` files or secrets. Never
  copy a secret value into a spec.

## 4. Definition of done

A **spec** is done when:

- every functional requirement and acceptance criterion has an ID and is testable;
- non-functional requirements have numbers, and error and empty cases are covered;
- out of scope and open questions are listed, and no open question blocks the first slice;
- its terms match `GLOSSARY.md`;
- the user has read it and agreed. Do not start the plan on a spec nobody approved.

A **plan** is done when:

- every acceptance criterion is covered by a task, and every task names the criteria it covers;
- every task has its failing test first and ends with the check commands from the language conventions (build,
  lint, tests);
- names and signatures are consistent across tasks and follow the house rules;
- the decisions it makes that pass the ADR bar have an ADR;
- the user has read it and agreed before any code is written.

Do not mark an open question as resolved by guessing the answer. If something is still unknown, say so and say what
it blocks.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Requirements interview, user stories, EARS, Given/When/Then, spec template | `feature-forge` |
| PRD for a product or a multi-team feature: problem, KPIs, personas, risks, rollout | `prd` |
| Demand, adoption and risk check before building a new product or a big feature | `before-you-build` |
| Writing down what existing code does before changing it | `spec-miner` |
| Implementation plan with files, signatures and test-first tasks | `writing-plans` |
| Domain terms, `GLOSSARY.md`, stress-testing concepts, ADRs | `domain-modeling` |
| The code the plan describes | the language or framework conventions skill (`go-conventions`, `java-conventions`, `typescript-conventions`, `terraform-conventions`, `spring-boot-conventions`, …) |
