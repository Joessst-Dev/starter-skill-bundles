---
name: react-conventions
description: 'House conventions for React single-page apps built with Vite: function components, TanStack Query for all server state, TanStack Router file-based routes with loaders, Zustand only for complex shared client state, the React Compiler instead of manual memoization, Nx workspace layering, project defaults, the definition of done and which bundled skill to load. Builds on typescript-conventions. Use when writing, reviewing or testing React components, hooks, routes, queries, stores or tests, or starting a new React app or Nx workspace.'
version: 0.2.0
---

# React conventions

These rules add to `typescript-conventions` for React single-page apps built with Vite. Everything in
`typescript-conventions` still applies: readable names, at most 2 nesting levels, 80 lines as the refactoring signal,
given/when/then tests, no `any` and no non-null assertions, and its definition of done. Where the two disagree on a
React question, this skill wins. It also wins over `react-expert`, `react-state-management`,
`vercel-react-best-practices` and `vercel-composition-patterns` where they leave a choice open or assume another stack
(Next.js, Server Components, Redux, React Router).

JSX counts too: at most 2 levels of nested conditional or mapped JSX (`&&`, `? :`, `.map()`), and a component past
80 lines is split into smaller components. Component tests are `*.spec.tsx`.

## 1. Layering

Function components and hooks only. Every feature splits into the same layers:

| Layer | Does | Knows about |
|-------|------|-------------|
| feature | pages that a route renders: read data through data-access hooks, hold page state, pass props down, handle callbacks | data-access, ui, util |
| ui | presentational components: props in, callbacks out, no queries, stores or router hooks | util |
| data-access | API client, `queryOptions()` factories, query and mutation hooks, Zustand stores | util |
| util | pure functions, types, schemas | nothing |

Components never call `fetch` or the API client; a data-access hook does. Route files stay thin: they declare the
route (`validateSearch`, `loaderDeps`, `loader`, `errorComponent`) and render a feature component. File names are
kebab-case and name what they export (`order-list.tsx` exports `OrderList`, `use-cancel-order.ts` exports
`useCancelOrder`), one exported component per file, named exports only. Route files export `Route`, as the router
plugin expects.

**In an Nx workspace (the recommended setup) the layers are libraries.** `apps/<app>` stays thin: `main.tsx`, the
`QueryClient` and the router, and `src/routes/` with the file-based routes that the router plugin turns into
`routeTree.gen.ts`. Code lives in `libs/<domain>/{feature,ui,data-access,util}-<name>`. Every library carries a
`scope:<domain>` and a `type:<feature|ui|data-access|util>` tag, the app carries `type:app` and may import feature and
data-access libraries (its loaders prefetch queries). `@nx/enforce-module-boundaries` allows only the arrows of the
table, and no imports across scopes except from `scope:shared`. Details: `nx-workspace-patterns`. Without Nx, the same
split lives in folders: `src/<domain>/{feature,ui,data-access,util}/` next to `src/routes/`.

## 2. Rendering and component rules

These rules are not negotiable in new code. Apply them to code you touch in existing code too.

**Server state lives in TanStack Query.** Data from the backend is never kept anywhere else.

- Every request is a `queryOptions()` factory in data-access, grouped per domain (`orderQueries.list(status)`,
  `orderQueries.detail(orderId)`). Query keys come only from these factories, never as inline arrays in a component.
- The `queryFn` validates the response with a schema (Zod, or the project's schema library) before it gets a type.
- Route loaders prefetch with `context.queryClient.ensureQueryData(…)`; the component reads the same options with
  `useSuspenseQuery(…)`. Do not read query data through `useLoaderData`, so the cache stays the one source.
- Changes go through `useMutation` in a data-access hook that invalidates or updates the affected keys. Pending and
  error state come from the mutation (`isPending`, `error`), not from extra `useState`.
- Never copy query data into `useState` or a store.

**Client state stays as close to its use as it can.**

- Local state in `useState`, or `useReducer` when it has several transitions. Derive values during render instead of
  storing them; no state that mirrors props or other state. Reset state on a prop change with `key`.
- URL state (filters, sorting, paging, the selected tab) in search params: `validateSearch` with a schema on the route,
  read with `useSearch()`, change with `navigate({ search })`.
- State a subtree shares: lift it to the closest common parent, or a context with a small, rarely changing value
  (theme, signed-in user).

**Zustand only for complex shared client state.** Add a store only when the application has to manage complex client
state, for example:

- state that several distant components or routes read and change (an editor, a cart, a wizard across routes);
- many interdependent updates that lifted state or a context make hard to follow;
- state that must survive route changes and does not belong in the URL.

Say why when you add it. Stores live in data-access, one small store per concern, with state and actions in separate
types; components read through a selector (`useCartStore((state) => state.items)`), never the whole store. Server data
never goes into a store. Do not introduce Redux, Redux Toolkit, Jotai or MobX in new code; in a project that already
uses one, follow the project.

**`useEffect` only to synchronize with something outside React**: a browser API, a third-party widget, a subscription,
and always with its cleanup. Never to fetch data (TanStack Query), to derive or copy state (compute it during render),
or to react to a user action (do it in the event handler).

**React 19 with the React Compiler.**

| Instead of | Use |
|------------|-----|
| class components, `React.Component` | function components; route errors in `errorComponent`, other boundaries with the router's `CatchBoundary` |
| `forwardRef` | `ref` as a regular prop |
| `React.FC`, `PropsWithChildren` everywhere | a named props type (`OrderRowProps`) with `children: ReactNode` where needed |
| `useMemo`, `useCallback`, `memo()` by hand | nothing: the compiler memoizes. Only after a measurement shows it missed a case, with a comment saying so |
| `useEffect` + `fetch` + `useState` | a `queryOptions()` factory and `useSuspenseQuery` |
| loading flags in `useState` | `pendingComponent` on the route, `isPending` of the mutation |
| `<Context.Provider>` | `<Context value={…}>` |
| array index as `key` in a list that changes | a stable id from the data |
| React Router (`react-router`, `react-router-dom`) | TanStack Router |
| default exports | named exports (route files export `Route`) |

Prefer composition to boolean props: when a component grows a third mode flag, split it into compound components (see
`vercel-composition-patterns`).

All rules in one route, its page and its data access:

```tsx
// apps/shop/src/routes/orders.tsx
export const Route = createFileRoute('/orders')({
  validateSearch: orderSearchSchema,
  loaderDeps: ({ search }) => ({ status: search.status }),
  loader: ({ context, deps }) => context.queryClient.ensureQueryData(orderQueries.list(deps.status)),
  errorComponent: OrdersError,
  component: OrdersPage,
});

// libs/orders/feature-order-list/src/orders-page.tsx
const ordersRoute = getRouteApi('/orders');

export function OrdersPage() {
  const { status } = ordersRoute.useSearch();
  const { data: orders } = useSuspenseQuery(orderQueries.list(status));
  const cancelOrder = useCancelOrder();

  return <OrderList orders={orders} onCancel={(orderId) => cancelOrder.mutate(orderId)} />;
}

// libs/orders/data-access/src/order-queries.ts
export const orderQueries = {
  all: () => ['orders'] as const,
  list: (status: OrderStatus) =>
    queryOptions({
      queryKey: [...orderQueries.all(), 'list', status],
      queryFn: async () => orderListSchema.parse(await apiClient.get(`/orders?status=${status}`)),
    }),
};

export function useCancelOrder() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (orderId: OrderId) => apiClient.post(`/orders/${orderId}/cancel`),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: orderQueries.all() }),
  });
}
```

## 3. Project defaults

For a new project, or when one of these is missing:

- **Nx is the recommended workspace**, also for a single app: it brings generators, task caching, `affected` runs and
  module boundaries. Start from the empty `apps` preset and add the React app with routing turned off, because the
  `react-monorepo` preset always sets up React Router:

```sh
npx create-nx-workspace@latest <workspace> --preset=apps --formatter=prettier \
  --nxCloud=skip --aiAgents=none --no-interactive
cd <workspace>
npx nx add @nx/react
npx nx g @nx/react:app apps/<app> --bundler=vite --routing=false --style=css --linter=eslint \
  --unitTestRunner=vitest --e2eTestRunner=playwright --tags=type:app --no-interactive
```

  `--aiAgents=none` because this bundle already installs the Nx skills and these conventions. Add libraries with
  `nx g @nx/react:library libs/<domain>/<type>-<name> --tags=scope:<domain>,type:<type> --no-interactive`
  (`nx-generate`) and run tasks with `nx run-many` or `nx affected` (`nx-run-tasks`). Put the generator defaults in
  `nx.json`:

```json
{
  "generators": {
    "@nx/react:application": { "bundler": "vite", "routing": false, "style": "css", "linter": "eslint", "unitTestRunner": "vitest", "e2eTestRunner": "playwright" },
    "@nx/react:library": { "bundler": "none", "style": "css", "linter": "eslint", "unitTestRunner": "vitest" },
    "@nx/react:component": { "style": "css" }
  }
}
```

- **Plain Vite** only when the user does not want a monorepo tool, or in an existing Vite project (do not migrate it to
  Nx unasked; `npx nx init` when they ask): `npm create vite@latest <app> -- --template react-ts`.
- Then add the stack, in either setup:

```sh
npm install @tanstack/react-router @tanstack/react-query zod \
  @tanstack/react-router-devtools @tanstack/react-query-devtools
npm install -D @tanstack/router-plugin babel-plugin-react-compiler \
  @testing-library/react @testing-library/user-event msw \
  @tanstack/eslint-plugin-query @tanstack/eslint-plugin-router eslint-plugin-jsx-a11y
```

- `vite.config.ts`: `tanstackRouter({ target: 'react', autoCodeSplitting: true })` before `react()` (`router-plugin`).
  In Nx, give `routesDirectory` and `generatedRouteTree` as absolute paths
  (`fileURLToPath(new URL('./src/routes', import.meta.url))`), so they do not depend on the directory Vite runs in.
  Commit `routeTree.gen.ts`, since `typecheck` needs it before the first build, and exclude it from ESLint and
  Prettier. Turn on the React Compiler (`babel-plugin-react-compiler`) in the Vite React plugin as the plugin's README
  describes for the installed version.
- `main.tsx` creates one `QueryClient` and the router with `context: { queryClient }`
  (`createRootRouteWithContext<{ queryClient: QueryClient }>()`), `defaultPreloadStaleTime: 0` (`router-query`), and
  registers the router type (`declare module '@tanstack/react-router' { interface Register … }`). Values that change,
  like the signed-in user, go through the `context` prop of `RouterProvider`, typed so that no `undefined!` placeholder
  is needed; never recreate the router. Guard the root element instead of `getElementById('root')!`.
- The strict `tsconfig` of `typescript-conventions` with `"jsx": "react-jsx"`.
- ESLint on top of the `typescript-conventions` config, so that section 2 is checked: the `recommended` configs of
  `eslint-plugin-react-hooks` (it includes the React Compiler rules), `@tanstack/eslint-plugin-query`,
  `@tanstack/eslint-plugin-router` and `eslint-plugin-jsx-a11y`, and `no-restricted-imports` for `redux`,
  `@reduxjs/toolkit`, `react-redux`, `jotai`, `mobx`, `react-router` and `react-router-dom`. Extend its test override
  to `**/*.spec.tsx`.
- Tests: Vitest with `jsdom`, React Testing Library and `@testing-library/user-event`. HTTP is mocked with MSW, never
  by mocking the query hooks; every test renders with a fresh `QueryClient` (`retry: false`). End-to-end tests with
  Playwright in `apps/<app>-e2e`.
- Styling with Tailwind CSS v4 through `@tailwindcss/vite`, and the standalone `frontend-design-starter` bundle for the
  design rules.
- Configuration through `import.meta.env.VITE_*`, validated with a schema in one `env.ts` at startup. Everything
  prefixed `VITE_` ends up in the bundle: no secrets in the frontend.

## 4. Definition of done

Run the checks of the workspace and fix everything they report:

```sh
npx nx affected -t lint test build typecheck   # Nx; on a new workspace: npx nx run-many -t …
npx nx format:check
npm run lint && npm test && npm run build      # plain Vite, plus the Prettier and tsc checks of typescript-conventions
```

On top of them:

- No module-boundary violations (`@nx/enforce-module-boundaries` is part of `lint`).
- Component tests render with React Testing Library, find elements by role, label or text (`getByRole`), act through
  `userEvent` and assert what the user sees. No snapshot-only tests, no assertions on state or hook internals, no
  `container.querySelector`. In given/when/then, `// when` holds the user action and its `await`.
- A search over the changed code finds no `fetch(` outside data-access, no `useEffect` that fetches or copies state,
  no inline query key arrays in components, no `extends Component`, `forwardRef`, `React.FC`, unexplained `useMemo`,
  `useCallback` or `memo(`, and no Redux, Jotai, MobX or React Router imports.
- Start the app once (`npx nx serve <app>` or `npm run dev`) and check the browser console for errors and React
  warnings (missing keys, `act` warnings) before you report a screen as finished. With `frontend-design-starter`
  installed, follow its definition of done as well.

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say
which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Components, hooks, React 19 features (`use`, actions, `useOptimistic`), component tests | `react-expert` (`hooks-patterns.md`, `react-19-features.md`, `testing-react.md`); skip its Server Components and Next.js parts |
| Component APIs: compound components, boolean props, context interfaces | `vercel-composition-patterns` |
| Rerenders, request waterfalls, bundle size | `vercel-react-best-practices`; skip its Next.js and server rules |
| Route trees, file naming, search params, loaders, guards, code splitting, not-found and error handling | `router-core` and its sub-skills (`data-loading`, `search-params`, `auth-and-guards`, `not-found-and-errors`, `type-safety`) |
| `RouterProvider`, `Link`, `useNavigate`, route hooks | `react-router` (the React bindings of TanStack Router, not React Router) |
| The Vite plugin, route generation, automatic code splitting | `router-plugin` |
| Loaders with TanStack Query, `queryClient` in the router context | `router-query`; skip its SSR sections |
| A Zustand store, after section 2 says it is needed | `react-state-management` (its Zustand and React Query parts) |
| New apps, libraries and components in Nx | `nx-generate` |
| Building, testing, linting, `affected` runs | `nx-run-tasks` |
| Projects, targets, the project graph, a failing Nx task | `nx-workspace` |
| Adding an `@nx/*` plugin | `nx-plugins` |
| Tags, module boundaries, caching configuration | `nx-workspace-patterns` |
| 3D scenes with React Three Fiber and drei | `react-threejs-conventions` (bundle `react-threejs-starter`) |
| UI design, Tailwind CSS, accessibility, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
| Everything else: TypeScript types, Vitest patterns | see the routing table of `typescript-conventions` |
