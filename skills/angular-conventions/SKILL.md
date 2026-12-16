---
name: angular-conventions
description: 'House conventions for Angular apps: signals for reactivity, OnPush on every component, zoneless change detection, functional APIs instead of decorators, Nx workspace layering, NgRx only for complex state, project defaults, the definition of done and which bundled skill to load. Builds on typescript-conventions. Use when writing, reviewing or testing Angular components, services, stores, routes or tests, or starting a new Angular app or Nx workspace.'
version: 0.2.0
---

# Angular conventions

These rules add to `typescript-conventions` for Angular applications. Everything in `typescript-conventions` still
applies: readable names, at most 2 nesting levels, 80 lines as the refactoring signal, given/when/then tests and its
definition of done. Where the two disagree on an Angular question, this skill wins. It also wins over
`angular-developer` and `angular-new-app` where they leave a choice open (for example decorators in older apps).

Templates count too: at most 2 levels of nested `@if`/`@for`, and a component past 80 lines of template or class
is split into smaller components.

## 1. Layering

Standalone components only; no `NgModule`. Every feature splits into the same layers:

| Layer | Does | Knows about |
|-------|------|-------------|
| feature | route components: read state from a service or store, pass it down, react to outputs | data-access, ui, util |
| ui | presentational components: only `input()`s in, `output()`s out, no injected services | util |
| data-access | services and stores: state, HTTP, persistence | util |
| util | pure functions, types, pipes | nothing |

Components never inject `HttpClient`; a data-access service does. File and class names follow the v20+ style guide
(`order-list.ts` with `class OrderList`, no `.component` suffix) unless the project already uses suffixes; see
`angular-developer` → `references/naming-conventions.md`.

**In an Nx workspace (the recommended setup) the layers are libraries.** `apps/<app>` stays thin: bootstrap,
`app.config.ts` and the top-level routes that lazy-load features. Code lives in
`libs/<domain>/{feature,ui,data-access,util}-<name>`. Every project carries a `scope:<domain>` and a
`type:<feature|ui|data-access|util>` tag, and `@nx/enforce-module-boundaries` allows only the arrows of the table,
and no imports across scopes except from `scope:shared`. Details: `nx-workspace-patterns`. Without Nx, the same
split lives in folders: `src/app/<domain>/{feature,ui,data-access,util}/`.

## 2. Reactivity and component rules

These four rules are not negotiable in new code. Apply them to code you touch in existing code too.

**Signals for reactivity.** State lives in signals, and the template reads signals.

- Local and service state in `signal()`, derived values in `computed()`, writable state that resets when a source
  changes in `linkedSignal()`, async data in `resource()` or `httpResource()`.
- Services keep their signals private and expose them read-only (`asReadonly()`, `computed()`) plus methods that
  change them.
- RxJS only for real streams (websockets, debounced input, polling, router events); convert at the edge with
  `toSignal()` and `toObservable()`. No `BehaviorSubject` as state, no `async` pipe, no `subscribe()` in components.
  When a subscription is unavoidable, end it with `takeUntilDestroyed()`.
- `effect()` only for side effects outside Angular (logging, `localStorage`, a third-party widget). Never use it to
  copy one signal into another; that is `computed()` or `linkedSignal()`.

**NgRx only for complex state.** The default is a `providedIn: 'root'` (or route-provided) service with private
signals, `computed()`s and methods; it needs no library. Add NgRx, as the SignalStore (`@ngrx/signals`, see
`ngrx-signals`), only when the application has to manage complex state, for example:

- state that several features or routes read and change;
- entity collections with CRUD, optimistic updates, or a request status per entity;
- many interdependent updates that a plain service makes hard to follow.

Say why when you add it, and use it only for the features that need it; the stores live in data-access. Do not
introduce classic `@ngrx/store` (actions, reducers, effects) in new code. In a project that already uses it, follow
the project.

**OnPush on every component.** Set `changeDetection: ChangeDetectionStrategy.OnPush` explicitly, also where it is
the default, never `Default` or `Eager`. Do not work around it with `ChangeDetectorRef.markForCheck()` or
`detectChanges()`: make the value a signal instead.

**Zoneless.** The app runs without `zone.js`: `provideZonelessChangeDetection()` in `app.config.ts` (the default for
new apps since Angular 21), no `zone.js` in `package.json` or the `polyfills`, no `NgZone` (`run`,
`runOutsideAngular`, `onStable`). DOM work after rendering goes into `afterNextRender()` or `afterRenderEffect()`.
Tests run zoneless as well.

**Functional APIs, not decorators.** Wherever Angular has a function, use it:

| Instead of | Use |
|------------|-----|
| `@Input()` | `input()`, `input.required()` |
| `@Output()` with `EventEmitter` | `output()`, `outputFromObservable()` |
| `@Input()` + `@Output() xChange` | `model()` |
| `@ViewChild`, `@ViewChildren`, `@ContentChild`, `@ContentChildren` | `viewChild()`, `viewChildren()`, `contentChild()`, `contentChildren()` |
| constructor injection, `@Inject()`, `@Optional()` | `inject()`, `inject(Token, { optional: true })` |
| `@HostBinding`, `@HostListener` | the `host: {}` metadata of the component or directive |
| class guards and resolvers (`CanActivate`, `Resolve`) | `CanActivateFn`, `CanMatchFn`, `ResolveFn` |
| class interceptors, `HTTP_INTERCEPTORS` | `HttpInterceptorFn` with `provideHttpClient(withInterceptors([…]))` |
| `NgModule`, `forRoot()`, `bootstrapModule` | `bootstrapApplication` with `provideRouter()`, `provideHttpClient()` |
| cleanup in `ngOnDestroy` | `inject(DestroyRef).onDestroy()`, `takeUntilDestroyed()` |
| DOM work in `ngAfterViewInit` | `afterNextRender()` |
| reactive or template-driven forms in a new form | Signal Forms (Angular 22 and later) |

Only `@Component`, `@Directive`, `@Pipe` and `@Injectable` stay: Angular has no functional form for them.

**Templates** use the built-in control flow (`@if`, `@for` with `track`, `@switch`, `@defer`), never `*ngIf`,
`*ngFor` or `ngSwitch`. No expensive work in templates (filtering, sorting, building arrays): use `computed()`.
`[class.x]` and `[style.x]` instead of `ngClass` and `ngStyle`.

All rules in one component:

```ts
@Component({
  selector: 'app-order-list',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '[class.is-empty]': 'visibleOrders().length === 0' },
  template: `
    @for (order of visibleOrders(); track order.id) {
      <app-order-row [order]="order" (cancel)="cancelled.emit(order.id)" />
    } @empty {
      <p>No orders yet.</p>
    }
  `,
  imports: [OrderRow],
})
export class OrderList {
  private readonly orderData = inject(OrderData);

  readonly status = input.required<OrderStatus>();
  readonly cancelled = output<OrderId>();

  protected readonly visibleOrders = computed(() =>
    this.orderData.orders().filter((order) => order.status === this.status()),
  );
}
```

## 3. Project defaults

For a new project, or when one of these is missing:

- **Nx is the recommended workspace**, also for a single app: it brings generators, task caching, `affected` runs
  and module boundaries. Create it with the latest Nx and Angular:

```sh
npx create-nx-workspace@latest <workspace> --preset=angular-monorepo --appName=<app> \
  --style=css --bundler=esbuild --ssr=false --e2eTestRunner=playwright \
  --zoneless --nxCloud=skip --aiAgents=none --no-interactive
```

  With esbuild it picks Vitest through Angular's test builder (`vitest-angular`) for unit tests. Pass `--ssr=false`
  explicitly (without it, a non-interactive run turns SSR on), or `--ssr` when the app needs server rendering.
  `--aiAgents=none` because this bundle already installs the Nx skills and these conventions. Add projects with
  `nx g @nx/angular:<generator> … --no-interactive` (`nx-generate`) and run tasks with `nx run-many` or
  `nx affected` (`nx-run-tasks`). Put the generator defaults in `nx.json`:

```json
{
  "generators": {
    "@nx/angular:component": { "changeDetection": "OnPush", "style": "css" },
    "@nx/angular:library": { "changeDetection": "OnPush", "unitTestRunner": "vitest-angular" }
  }
}
```

- **Plain Angular CLI** only when the user does not want a monorepo tool, or in an existing CLI project (do not
  migrate it to Nx unasked; `npx nx init` when they ask). Create it with `angular-new-app` and set
  `"@schematics/angular:component": { "changeDetection": "OnPush" }` in the `schematics` of `angular.json`. The
  `ng generate` advice of `angular-new-app` applies only here; in Nx, use `nx g @nx/angular:…`.
- `strictTemplates` and the strict `tsconfig` of `typescript-conventions`.
- ESLint through `@nx/eslint` (Nx) or `ng add angular-eslint` (CLI), with these rules as errors on top of the
  recommended sets, so that section 2 is checked:
  - `@angular-eslint/`: `prefer-on-push-component-change-detection`, `prefer-signals`, `prefer-signal-model`,
    `prefer-inject`, `prefer-output-emitter-ref`, `prefer-host-metadata-property`, `prefer-standalone`,
    `no-uncalled-signals`, `no-implicit-take-until-destroyed`;
  - `@angular-eslint/template/`: `prefer-control-flow`, `prefer-class-binding`, `prefer-style-binding`.
- Styling with Tailwind CSS: `ng add tailwindcss` (CLI) or the Tailwind setup of the Nx Angular app, and the
  standalone `frontend-design-starter` bundle for the design rules.
- Configuration per environment through `environment.ts` files; see `angular-developer` →
  `references/environment-configuration.md`. No secrets in the frontend.

## 4. Definition of done

Run the checks of the workspace and fix everything they report:

```sh
npx nx affected -t lint test build typecheck   # Nx; on a new workspace: npx nx run-many -t …
npx nx format:check
ng lint && ng test --watch=false && ng build   # plain CLI, plus the Prettier and tsc checks of typescript-conventions
```

On top of them:

- No module-boundary violations (`@nx/enforce-module-boundaries` is part of `lint`).
- Component and service specs use `TestBed`, harnesses where the component has one, and given/when/then. In a
  component spec, `// when` holds the action and `await fixture.whenStable()`; never `fixture.detectChanges()`.
  See `angular-developer` → `references/testing-fundamentals.md`.
- A search over the changed code finds no `zone.js`, `NgZone`, `@Input(`, `@Output(`, `@ViewChild(`,
  `@ContentChild(`, `@HostBinding(`, `@HostListener(`, constructor parameter injection, `*ngIf` or `*ngFor`, and
  every `@Component` sets `ChangeDetectionStrategy.OnPush`.
- Start the app once (`npx nx serve <app>` or `ng serve`) and check the browser console for errors before you
  report a screen as finished. With `frontend-design-starter` installed, follow its definition of done as well.

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say
which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Components, inputs, outputs, queries, templates, `@defer` | `angular-developer` (`components.md`, `inputs.md`, `outputs.md`, `queries-and-projection.md`) |
| Signals, `linkedSignal`, `resource`, `effect` | `angular-developer` (`signals-overview.md`, `linked-signal.md`, `resource.md`, `effects.md`) |
| HTTP, `httpResource`, interceptors | `angular-developer` (`http-client.md`) |
| Forms | `angular-developer` (`signal-forms.md`) |
| Dependency injection, providers | `angular-developer` (`di-fundamentals.md`, `defining-providers.md`) |
| Routing, guards, resolvers, SSR | `angular-developer` (`define-routes.md`, `route-guards.md`, `data-resolvers.md`, `server-side-rendering.md`) |
| Component, harness and router tests | `angular-developer` (`testing-fundamentals.md`, `component-harnesses.md`, `router-testing.md`) |
| Complex shared state with the NgRx SignalStore (after section 2 says it is needed) | `ngrx-signals` |
| A new app with the plain Angular CLI | `angular-new-app` |
| New apps, libraries and components in Nx | `nx-generate` |
| Building, testing, linting, `affected` runs | `nx-run-tasks` |
| Projects, targets, the project graph, a failing Nx task | `nx-workspace` |
| Adding an `@nx/*` plugin | `nx-plugins` |
| Tags, module boundaries, caching configuration | `nx-workspace-patterns` |
| 3D scenes with Angular Three (NGT) and soba | `angular-threejs-conventions` (bundle `angular-threejs-starter`) |
| UI design, Tailwind CSS, accessibility, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
| Everything else: TypeScript types, Vitest patterns | see the routing table of `typescript-conventions` |
