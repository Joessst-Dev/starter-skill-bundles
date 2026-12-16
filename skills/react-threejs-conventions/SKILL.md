---
name: react-threejs-conventions
description: 'House conventions for 3D in React apps with React Three Fiber and drei: where the Canvas, scene components and asset hooks live in the feature/ui/data-access layering, refs mutated in useFrame instead of state, Zustand read transiently for scene state shared with the HTML UI, Suspense and preloading for models, on-demand rendering, project defaults, the definition of done and which bundled skill to load. Builds on react-conventions and threejs-conventions. Use when writing, reviewing or testing React Three Fiber components, useFrame logic, drei helpers, models or 3D scenes in a React app, or adding 3D to one.'
version: 0.1.0
---

# React Three Fiber conventions

These rules add to `react-conventions` and `threejs-conventions` for React apps that render three.js through
[React Three Fiber](https://r3f.docs.pmnd.rs/) (R3F) and drei. Everything in both still applies: the layering, TanStack
Query and Router, the React Compiler, the scene shape, resource ownership, no allocation per frame, and both
definitions of done. Where they disagree on an R3F question, this skill wins. It also wins over `threejs-r3f` where it
leaves a choice open.

JSX in the scene counts too: at most 2 levels of nested conditional or mapped JSX, and a scene component past 80 lines
is split into smaller components. Scene components follow the naming of `react-conventions` (`chair-model.tsx`
exports `ChairModel`).

## 1. Scene shape

The parts of `threejs-conventions` map to the layers of `react-conventions`:

| Part | Lives in | Does |
|------|----------|------|
| stage | feature | the page component renders `<Canvas>` in a sized container, next to the HTML UI; it reads data and stores and passes props down |
| objects | ui | scene components (`<ChairModel>`, `<Floor>`): props in, callbacks out, `useFrame` for their own motion; no queries, stores or router hooks |
| systems | ui | components without visible output that run per-frame logic (`<CameraRig>`, `<SelectionHighlight>`) |
| assets | data-access | hooks that wrap `useGLTF`/`useTexture` with the path and preload it (`useChairModel()`, `preloadChairModel()`) |
| model | data-access, util | Zustand store or query data for state the scene and the HTML share; pure maths in util |

- The canvas belongs to one route. Its route is code-split (`autoCodeSplitting`), so `three` loads only there.
- R3F owns the renderer, the loop and disposal of what JSX creates. Do not create a renderer or call
  `requestAnimationFrame`; use `useFrame`. Dispose by hand only what you create imperatively (`useMemo`,
  `<primitive object>`), in an effect cleanup.
- HTML stays HTML: buttons, labels and status text are React DOM next to the canvas, not drei `<Html>` inside it,
  unless they must follow an object in 3D.

## 2. Rendering and component rules

These rules are not negotiable in new code. Apply them to code you touch in existing code too.

**Per-frame changes mutate refs, never state.** `useFrame((state, delta) => …)` writes to `ref.current` (position,
rotation, uniforms). No `setState`, store setters or query updates inside `useFrame`, and no React state that changes
every frame. State is for discrete changes: selection, a loaded variant, a toggled mode.

**Scene state shared with the HTML UI is a Zustand store** when the HTML and several scene components read and change
it (a configurator, an editor, a game); that counts as complex shared client state in `react-conventions`. Otherwise
pass props. Scene components subscribe with a selector for discrete values and read fast-changing values transiently
inside `useFrame` with `useSceneStore.getState()`, so the frame loop does not rerender React.

**Stable objects.** Constructor arguments (`args`) are constants or come from props that rarely change: a new `args`
array rebuilds the three.js object. Vectors and colours for per-frame maths are created once and reused, as
`threejs-conventions` requires: at module scope, or in `useMemo` when they belong to one instance. Such a `useMemo`
keeps a three.js object alive for correctness, not speed, so the React Compiler rule of `react-conventions` does not
forbid it; say so in a comment. Prefer JSX props (`position={[0, 1, 0]}`) to
imperative setup in effects.

**Loading.** Every model and texture loads through an asset hook in data-access and is preloaded at module scope
(`useGLTF.preload(chairModelUrl)`). Async scene parts sit in `<Suspense>` inside the canvas with a fallback, and an
error boundary shows a failure and a retry in the HTML. Loader caches share geometries and materials: clone a model
before you change its materials (`useMemo(() => scene.clone(), [scene])`, `SkeletonUtils.clone` for skinned meshes) and
never dispose cached resources from a component.

**Rendering on demand.** Mostly static scenes use `<Canvas frameloop="demand">`; code that changes the scene outside
React state calls `invalidate()`. Controls from drei invalidate on their own.

**drei before hand-rolled helpers.** Use `OrbitControls`, `Environment`, `Bounds`, `Center`, `Instances`, `useGLTF`,
`useTexture`, `PerformanceMonitor` and `AdaptiveDpr` instead of writing your own. Check what a helper runs per frame
before adding a second loop for the same thing.

**Events.** Use R3F pointer events on meshes (`onClick`, `onPointerOver`) and `event.stopPropagation()` where meshes
overlap. Every action that a 3D click triggers also has an HTML control (`threejs-accessibility`).

```tsx
// libs/showroom/ui/src/turntable.tsx
type TurntableProps = { radiansPerSecond: number; children: ReactNode };

export function Turntable({ radiansPerSecond, children }: TurntableProps) {
  const groupRef = useRef<Group>(null);

  useFrame((_, delta) => {
    if (!groupRef.current) return;
    groupRef.current.rotation.y += radiansPerSecond * delta;
  });

  return <group ref={groupRef}>{children}</group>;
}

// libs/showroom/feature-viewer/src/viewer-page.tsx
export function ViewerPage() {
  const selectedVariant = useConfiguratorStore((state) => state.selectedVariant);

  return (
    <div className="h-[70vh]">
      <Canvas frameloop="demand" dpr={[1, 2]} camera={{ position: [3, 2, 4], fov: 45 }}>
        <Environment preset="studio" />
        <Suspense fallback={null}>
          <Turntable radiansPerSecond={0.3}>
            <ChairModel variant={selectedVariant} />
          </Turntable>
        </Suspense>
        <OrbitControls makeDefault />
      </Canvas>
      <VariantPicker />
    </div>
  );
}
```

## 3. Project defaults

For a new project, or when one of these is missing, on top of the app that `react-conventions` sets up:

```sh
npm install three @react-three/fiber @react-three/drei
npm install -D @types/three @react-three/eslint-plugin @react-three/test-renderer
```

- `@react-three/fiber` 9, the stable line for React 19, with `WebGLRenderer`. Fiber 10 (WebGPU by default) only when
  the user asks for it; then follow `threejs-r3f` → `references/renderers.md`. In an existing project keep the
  installed majors.
- `@react-three/postprocessing` for effects and `@react-three/rapier` for physics, only when the feature needs them.
- `<Canvas>` with `dpr={[1, 2]}` and `frameloop="demand"` for viewers, `"always"` for games and continuous motion.
- `useGLTF` without the Draco CDN: compress with meshopt (`threejs-conventions`), and serve any decoder or KTX2
  transcoder files from the app through `useGLTF`'s `extendLoader`.
- ESLint: add the `recommended` config of `@react-three/eslint-plugin` (no `new` or `clone()` in `useFrame`).
- Keep `<StrictMode>`; scene components must survive a double mount.
- Tests: scene components with `@react-three/test-renderer` in Vitest (`advanceFrames` for `useFrame` logic), the page
  with React Testing Library around a mocked canvas, and the real scene with Playwright screenshots.

## 4. Definition of done

Run the checks of `react-conventions` and fix everything they report. Then follow the definition of done of
`threejs-conventions` (console, screenshots, stable `renderer.info.memory` after repeated mounts). On top of them:

- A search over the changed code finds no `useState` setter, store setter or `setQueryData` inside `useFrame`, no
  `requestAnimationFrame`, no `new WebGLRenderer`, no inline `args={[…]}` built from values that change every render,
  and no `dispose()` of resources from `useGLTF` or `useTexture`.
- With `frameloop="demand"`, the scene stops rendering when idle and wakes on input, resize and loads.
- Switching models quickly and a failed load both end in a correct, visible state.

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say
which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| `<Canvas>`, `useFrame`, drei helpers, Suspense, events, Fiber 9 and 10 renderer setup | `threejs-r3f` (and `references/renderers.md`) |
| Materials, lights, shaders, assets, performance and the rest of three.js | see the routing table of `threejs-conventions` |
| Components, hooks, Zustand, TanStack Router and Query, Nx | see the routing table of `react-conventions` |
| UI design around the canvas, Tailwind CSS, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
