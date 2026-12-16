---
name: angular-threejs-conventions
description: 'House conventions for 3D in Angular apps with Angular Three (NGT) and soba: a thin NgtCanvas host with the scene projected through canvasContent, scene components in the feature/ui/data-access layering, a selective extend() catalogue, beforeRender mutating viewChild refs instead of writing signals per frame, gltfResource for assets, on-demand rendering with invalidate(), project defaults, the definition of done and which bundled skill to load. Builds on angular-conventions and threejs-conventions. Use when writing, reviewing or testing Angular Three components, ngt-* templates, beforeRender logic, soba helpers, models or 3D scenes in an Angular app, or adding 3D to one.'
version: 0.1.0
---

# Angular Three conventions

These rules add to `angular-conventions` and `threejs-conventions` for Angular apps that render three.js through
[Angular Three](https://angularthree.org/) (NGT, the `angular-three` packages). Everything in both still applies:
signals, OnPush, zoneless change detection, the layering, the scene shape, resource ownership, no allocation per frame,
and both definitions of done. Where they disagree on an NGT question, this skill wins. It also wins over
`angular-three` where it leaves a choice open or shows an older API.

Templates in the scene count too: at most 2 levels of nested `@if`/`@for`, and a scene component past 80 lines of
template or class is split into smaller components. Scene components follow the naming of `angular-conventions`
(`chair-model.ts` with `class ChairModel`).

## 1. Scene shape

The parts of `threejs-conventions` map to the layers of `angular-conventions`:

| Part | Lives in | Does |
|------|----------|------|
| stage | feature | the route component renders `<ngt-canvas>` in a sized container, next to the HTML UI, and projects the scene with `*canvasContent`; it reads services and stores and passes inputs down |
| objects | ui | scene components (`ChairModel`, `Floor`) with `ngt-*` templates: `input()`s in, `output()`s out, `beforeRender` for their own motion; no injected app services |
| systems | ui | scene components without visible output that run per-frame logic (`CameraRig`, `SelectionHighlight`) |
| assets | data-access | functions that wrap `gltfResource`/`textureResource` with the path (`chairModelResource()`) |
| model | data-access, util | a signal service (or SignalStore) for state the scene and the HTML share; pure maths in util |

- The canvas host is thin: `NgtCanvas` with its inputs and one projected scene-graph component. Everything that injects
  the NGT store (`injectStore()`, `beforeRender`) lives below `*canvasContent`.
- The canvas belongs to one lazy-loaded route, so `three` loads only there.
- NGT owns the renderer, the loop and disposal of what templates create. Do not create a renderer or call
  `requestAnimationFrame`; use `beforeRender`. Dispose by hand only what you create in TypeScript, in
  `DestroyRef.onDestroy`.
- HTML stays HTML: buttons, labels and status text are Angular templates next to the canvas, not `NgtsHTML` inside it,
  unless they must follow an object in 3D.

## 2. Reactivity and component rules

These rules are not negotiable in new code. Apply them to code you touch in existing code too.

**Per-frame changes mutate the three.js object, never a signal.** `beforeRender(({ delta }) => …)` in the constructor
writes to the object of a `viewChild.required<ElementRef<Mesh>>('mesh')`. No `signal.set()`, store updates or outputs
inside `beforeRender`, and no signal that changes every frame. Signals are for discrete changes: selection, a loaded
variant, a toggled mode. They bind to `ngt-*` properties in the template as usual.

**Scene state shared with the HTML UI** lives in a data-access service with private signals, as
`angular-conventions` describes; the SignalStore only when that skill says it is needed. Scene components get it
through `input()`s from the feature component. Fast-changing values that a system reads every frame are plain fields
on the service, read inside `beforeRender`, not signals.

**A selective catalogue.** Register only the classes the app uses, once per scene component:
`extend({ Mesh, BoxGeometry, MeshStandardMaterial })`, not `extend(THREE)`, so the bundle stays small. Every component
with `ngt-*` elements sets `schemas: [CUSTOM_ELEMENTS_SCHEMA]` and `ChangeDetectionStrategy.OnPush`.

**Stable objects.** Constructor arguments (`*args`) are constants or come from inputs that rarely change: new `args`
rebuild the three.js object. Vectors and colours for per-frame maths are fields created once and reused, as
`threejs-conventions` requires. Prefer template bindings (`[position]="[0, 1, 0]"`) to imperative setup.

**Loading.** Every model and texture loads through an asset function in data-access built on `gltfResource` or
`textureResource` (`angular-three-soba/loaders`); the `inject*` names are deprecated in NGT v4. The template renders the
model inside `@if (model.value(); as gltf)` with a placeholder, and the HTML shows failure and retry from the resource
state. Loader caches share geometries and materials: clone a model before you change its materials, and mark shared
resources `[dispose]="null"` so NGT does not dispose them with one component.

**Rendering on demand.** Mostly static scenes use `[frameloop]="'demand'"`; code that changes the scene outside
template bindings calls `injectStore().snapshot.invalidate()`. Soba controls invalidate on their own.

**Soba before hand-rolled helpers.** Use `NgtsOrbitControls`, `NgtsEnvironment`, `NgtsCenter`, `NgtsBounds`, the soba
loaders and its performance helpers instead of writing your own (`angular-three` → `references/soba.md`).

**Events.** Use NGT pointer events on `ngt-*` elements (`(click)`, `(pointerover)`, `NgtThreeEvent`) and
`event.stopPropagation()` where meshes overlap. Every action that a 3D click triggers also has an HTML control
(`threejs-accessibility`).

```ts
// libs/showroom/ui/src/turntable.ts
@Component({
  selector: 'app-turntable',
  template: `<ngt-group #turntable><ng-content /></ngt-group>`,
  schemas: [CUSTOM_ELEMENTS_SCHEMA],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Turntable {
  readonly radiansPerSecond = input.required<number>();
  private readonly turntable = viewChild.required<ElementRef<Group>>('turntable');

  constructor() {
    extend({ Group });
    beforeRender(({ delta }) => {
      this.turntable().nativeElement.rotation.y += this.radiansPerSecond() * delta;
    });
  }
}

// libs/showroom/feature-viewer/src/viewer-page.ts
@Component({
  selector: 'app-viewer-page',
  template: `
    <div class="h-[70vh]">
      <ngt-canvas [frameloop]="'demand'" [dpr]="[1, 2]" [camera]="{ position: [3, 2, 4], fov: 45 }">
        <app-showroom-scene *canvasContent [variant]="configurator.selectedVariant()" />
      </ngt-canvas>
      <app-variant-picker />
    </div>
  `,
  imports: [NgtCanvas, ShowroomScene, VariantPicker],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ViewerPage {
  protected readonly configurator = inject(ConfiguratorService);
}
```

## 3. Project defaults

For a new project, or when one of these is missing, on top of the app that `angular-conventions` sets up:

```sh
npm install -D angular-three-plugin
npx nx g angular-three-plugin:init     # plain CLI: npx ng g angular-three-plugin:init
npx nx g angular-three-plugin:aux      # pick soba; postprocessing or rapier only when the feature needs them
```

- The latest `angular-three` (v4 API: `beforeRender`, `injectStore`, `*Resource` loaders) with a matching `three`;
  in an existing project keep the installed majors and check the API against them.
- `WebGLRenderer`. WebGPU through a `[gl]` factory is experimental in NGT; only when the user asks for it
  (`angular-three` → `references/advanced.md`, `threejs-webgpu`).
- `[dpr]="[1, 2]"` on the canvas, `[frameloop]="'demand'"` for viewers, `'always'` for games and continuous motion.
- glTF with meshopt and KTX2 as `threejs-conventions` says; any decoder or transcoder files are served from the app.
- The `html.customData` metadata that `init` adds, so `ngt-*` elements autocomplete.
- Tests: Vitest with `TestBed` for services and maths, scene components with the test utilities of `angular-three`
  where the installed version has them, and the real scene with Playwright screenshots.

## 4. Definition of done

Run the checks of `angular-conventions` and fix everything they report. Then follow the definition of done of
`threejs-conventions` (console, screenshots, stable `renderer.info.memory` after repeated mounts). On top of them:

- A search over the changed code finds no `.set(` or `.update(` of a signal and no `.emit(` inside `beforeRender`, no
  `requestAnimationFrame`, no `new WebGLRenderer`, no `extend(THREE)`, no `injectBeforeRender` or other deprecated
  `inject*` NGT APIs, and every component with `ngt-*` elements has `CUSTOM_ELEMENTS_SCHEMA` and OnPush.
- With `'demand'`, the scene stops rendering when idle and wakes on input, resize and loads.
- Switching models quickly and a failed load both end in a correct, visible state.

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say
which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| `NgtCanvas`, `extend`, `*args`, `beforeRender`, `injectStore`, events, disposal | `angular-three` (`references/getting-started.md`, `references/basics.md`) |
| Soba helpers: controls, environment, loaders, text, performance | `angular-three` (`references/soba.md`, `references/performance.md`) |
| Postprocessing, physics, portals, routed scenes, plugin generators | `angular-three` (`references/postprocessing.md`, `references/physics.md`, `references/advanced.md`, `references/tooling.md`) |
| Materials, lights, shaders, assets, performance and the rest of three.js | see the routing table of `threejs-conventions` |
| Signals, components, NgRx, Nx | see the routing table of `angular-conventions` |
| UI design around the canvas, Tailwind CSS, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
