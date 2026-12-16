---
name: typescript-conventions
description: 'House conventions for TypeScript code: readable names, at most 2 nesting levels, functions under 80 lines, tests in given/when/then blocks, strict tsconfig and ESLint defaults, the definition of done and which bundled skill to load. Use when writing, reviewing or refactoring TypeScript code or tests, or starting a new TypeScript project.'
version: 0.3.0
---

# TypeScript conventions

These rules apply to every piece of TypeScript code you write or change in this project. They take precedence
over the general advice in the other bundled skills where the two disagree. A framework skill (for example
`angular-conventions` or `react-conventions`) adds to them and wins on questions of its framework.

## 1. Readable names

Name variables, parameters and return values after what they hold. Do not use single letters or cryptic
abbreviations (`a`, `x`, `s`, `tmp`, `res`, `val`, `cb`).

```ts
// bad
const n = us.filter((u) => u.a).length;

// good
const activeUserCount = users.filter((user) => user.active).length;
```

Short names are fine only for these idioms, which every TypeScript reader knows:

| Name | Use |
|------|-----|
| `i`, `j` | integer loop indices |
| `T`, `K`, `V` | generic type parameters of a short, generic helper (`Record<K, V>`); name them (`TItem`) when there are more than two or their role is not obvious |
| `_` | a parameter you must accept but do not use |
| `error` | the value in `catch (error)` |
| `id` | an identifier |

Everything else gets a full, descriptive name, arrow-function parameters included. The wider the scope of a name,
the more descriptive it must be. Types and interfaces are nouns (`OrderSummary`), functions are verbs
(`loadOrders`), booleans read as a question (`isLoading`, `hasErrors`).

## 2. Function shape

**Nesting is at most 2 levels** inside a function body. When a third level would appear, such as a `for` in a
`for` with an `if` inside, move the inner part into a small function with a name that says what it does.

```ts
// bad: three levels
for (const order of orders) {
  for (const item of order.items) {
    if (item.quantity > (stock.get(item.sku) ?? 0)) {
      missing.push(item.sku);
    }
  }
}

// good: two levels, and the inner step has a name
const missing = orders.flatMap((order) => missingItems(order, stock));

function missingItems(order: Order, stock: Map<string, number>): string[] {
  return order.items
    .filter((item) => item.quantity > (stock.get(item.sku) ?? 0))
    .map((item) => item.sku);
}
```

Keep the happy path flat: handle errors and edge cases first with guard clauses (`return`, `continue`, `throw`),
and do not put an `else` after a branch that returns. Prefer `async`/`await` over `.then()` chains.

**80 lines is a refactoring signal.** A function that reaches 80 lines does too much. Split it into smaller
functions, each doing one step. Do not grow an existing function past 80 lines; split it first.

Test structure (`describe`, `it`, `beforeEach`) is not control flow and does not count as nesting. Control flow
inside it follows the same rules.

**Tests have a given, a when and a then block.** Every test body (`it`, `test`, or the function of an `it.each`)
is split into three blocks, in this order, each starting with its comment on its own line and separated by a
blank line:

- `// given`: the setup: inputs, mocks and the object under test.
- `// when`: exactly the one call being tested, its outcome stored in a descriptive name.
- `// then`: the assertions, and nothing else.

```ts
describe('missingItems', () => {
  it('reports the SKUs without enough stock', () => {
    // given
    const order: Order = { items: [{ sku: 'apple', quantity: 3 }] };
    const stock = new Map([['apple', 1]]);

    // when
    const missing = missingItems(order, stock);

    // then
    expect(missing).toEqual(['apple']);
  });
});
```

- Leave out `// given` when there is nothing to set up. Never leave out `// when` or `// then`.
- When the call and the assertion cannot be separated (`expect(() => …).toThrow()`,
  `await expect(promise).rejects…`), write one `// when / then` block.
- Setup in `beforeEach` is the given of each `it`. The `it` body still marks `// when` and `// then`, and
  `// given` for setup of its own.
- In an `it.each` table, the rows are the given; the test function has `// when` and `// then`.

## 3. Project defaults

For a new project, or when one of these is missing:

- The current Node.js LTS, pinned in `.nvmrc` and `engines`. npm with a committed `package-lock.json`, unless the
  project already uses pnpm or yarn. `"type": "module"`, ES modules only.
- TypeScript at the latest release. `tsconfig.json` with at least:

```json
{
  "compilerOptions": {
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noImplicitOverride": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "verbatimModuleSyntax": true
  }
}
```

- No `any`: use `unknown` and narrow it, or write the type. No non-null assertions (`!`) to silence the compiler;
  handle the `undefined`. Validate data at the edge (HTTP responses, `JSON.parse`, environment variables) before
  it gets a type.
- ESLint with a flat config (`eslint.config.js`) on `typescript-eslint`'s `strictTypeChecked` and
  `stylisticTypeChecked`, plus the rules for section 2:

```js
export default tseslint.config(
  // … recommended and typescript-eslint configs
  {
    rules: {
      'max-depth': ['error', 2],
      'max-lines-per-function': ['error', { max: 80, skipBlankLines: true, skipComments: true }],
      complexity: ['error', 15],
    },
  },
  {
    files: ['**/*.spec.ts', '**/*.test.ts'],
    rules: { 'max-lines-per-function': 'off' },
  },
);
```

- Prettier for formatting, with `eslint-config-prettier` so the two do not fight.
- Vitest for tests, next to the code as `*.spec.ts` (or `*.test.ts`, whichever the project uses).
- `package.json` scripts `build`, `test`, `lint`, `format` and `typecheck` that run the commands of section 4.

The linters only approximate the rules in sections 1 and 2. Follow the rules even where no linter complains.

## 4. Definition of done

Before you report a change as finished, run these and fix everything they report:

```sh
npx prettier --check .
npx eslint .
npx tsc --noEmit
npx vitest run
```

A framework with its own CLI runs them through it (Angular, React and Nx: see `angular-conventions` and
`react-conventions`). Do not skip, delete, `.skip` or weaken a failing test, and do not add `eslint-disable` or
`@ts-expect-error` to make the run pass. If something cannot be fixed, say so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Generics, conditional and mapped types, utility types, type guards | `typescript-advanced-types` |
| Unit and integration tests with Vitest or Jest, mocking, fixtures | `javascript-testing-patterns` |
| Angular apps, Nx workspaces, NgRx | `angular-conventions` (bundle `angular-starter`) |
| React apps with Vite, TanStack Router and Query, Zustand, Nx workspaces | `react-conventions` (bundle `react-starter`) |
| 3D scenes with three.js | `threejs-conventions` (bundle `threejs-starter`) |
| UI design, Tailwind CSS, accessibility | `frontend-design-conventions` (bundle `frontend-design-starter`) |
