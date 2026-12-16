---
name: threejs-conventions
description: 'House conventions for three.js 3D scenes in TypeScript: scene shape (setup, object factories, per-frame systems, asset loading), one owner per GPU resource with explicit disposal, no allocation in the frame loop, one render loop with Timer and ResizeObserver, colour management, glTF with meshopt and KTX2, WebGL by default and WebGPU on purpose, project defaults, the definition of done and which bundled skill to load. Builds on typescript-conventions. Use when writing, reviewing or testing three.js code, shaders, loaders or render loops, or starting a 3D scene in a TypeScript project.'
version: 0.1.0
---

# three.js conventions

These rules add to `typescript-conventions` for code that renders with [three.js](https://threejs.org/). Everything in
`typescript-conventions` still applies: readable names, at most 2 nesting levels, 80 lines as the refactoring signal,
given/when/then tests, no `any` and no non-null assertions, and its definition of done. Where the two disagree on a 3D
question, this skill wins. It also wins over the `threejs-*` skills where they leave a choice open. A wrapper skill
(`react-threejs-conventions` or `angular-threejs-conventions`) adds to this one and wins on questions of its framework.

Names follow `typescript-conventions`. On top of its idioms, these are fine because every three.js reader knows them:
`x`, `y`, `z`, `w` as vector components, `uv` for texture coordinates, `delta` for the frame time, and the GLSL and TSL
prefixes `u` for uniforms (`uTime`) and `v` for varyings (`vNormal`). Shaders count as code: the nesting and length
limits apply to GLSL functions too.

## 1. Scene shape

Every 3D feature splits into the same parts. Plain three.js keeps them in modules; a wrapper maps them to components.

| Part | Does | Knows about |
|------|------|-------------|
| stage | creates the renderer, camera and scene, observes the container size, owns the render loop, disposes all of it | systems, objects, assets |
| objects | factory functions that build one thing (`createTerrain(heightMap)`) and return it with its `dispose()` | assets |
| systems | per-frame logic as `update(delta, elapsed)`: animation, controls, physics stepping, picking | objects |
| assets | loaders, caches and the paths of GLB, texture and HDR files | nothing |
| model | plain TypeScript state and rules (game state, selection, configuration), no three.js imports | nothing |

- The stage is the only code that calls `renderer.render()` or `setAnimationLoop()`. One loop per renderer; systems
  register with it and never start their own `requestAnimationFrame`.
- **Whoever creates a resource disposes it.** A factory that builds geometry, materials, textures or render targets
  returns a `dispose()` for them; resources from a shared cache are disposed by the cache after their last user, never
  by an object that only borrowed them.
- The model holds no three.js types, so it is tested without a renderer. Systems read the model and write to objects;
  objects never write back to the model except through a method of it.
- DOM and accessibility live outside the canvas: buttons, labels and status text are HTML next to it
  (`threejs-html`, `threejs-accessibility`).

## 2. Rendering and resource rules

These rules are not negotiable in new code. Apply them to code you touch in existing code too.

**Nothing allocates in the frame loop.** `update()` reuses vectors, quaternions, matrices and colours that the system
creates once (`private readonly scratchDirection = new Vector3()`). No `new`, `clone()`, array literals, closures or
`traverse()` per frame. No material, geometry or shader is created or recompiled per frame; change uniforms and
attributes in place and set `needsUpdate` only when the data changed.

**Every GPU resource has an owner and is disposed.** Geometries, materials, textures, render targets, controls,
mixers, observers and event listeners are released when their owner goes away. Since r186 call `super.dispose()` when
overriding `Object3D.dispose()`, and await the disposal of a `WebGPURenderer`. Test it: mounting and unmounting the
scene ten times leaves `renderer.info.memory` where it was after the first time.

**Time, size and pixels.**

- Delta time from `Timer` (`timer.update()` once per frame, `timer.connect(document)`); `Clock` is deprecated since
  r183. Motion scales with `delta`, never with the frame count.
- The container is observed with `ResizeObserver`, not `window.resize`. Skip zero sizes; update the camera aspect or
  frustum, `updateProjectionMatrix()`, the renderer size and size-dependent render targets together.
- Clamp the pixel ratio: `renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2))`, lower on mobile when the
  performance budget asks for it.
- Static or mostly static scenes render on demand: a `requestRender()` on input, resize and finished loads instead of
  an always-running loop.

**Colour and light are physical.** Keep the renderer defaults (`SRGBColorSpace` output, physically correct lights).
Colour textures (`map`, `emissiveMap`) get `colorSpace = SRGBColorSpace`; data textures (normal, roughness, metalness,
AO) stay linear. Pick one tone mapping (`ACESFilmicToneMapping` or `AgXToneMapping`) for the project and light with an
environment map before adding direct lights.

**Many things, few draw calls.** Repeated geometry and material pairs are an `InstancedMesh`; different geometries
with one material a `BatchedMesh`. Map the picked `instanceId` or `batchId` to a stable application id.

**Shaders.** Prefer a built-in material, then `onBeforeCompile` for small changes to it, then a `ShaderMaterial`
(WebGL) or a TSL node material (WebGPU). Uniforms live in one typed object per material; GLSL lives in `.glsl` files
imported with `?raw`, not in long template strings.

**Assets.** Models are glTF binary (`.glb`) only, compressed with meshopt and textures as KTX2 through gltf-transform
(`threejs-assets`). Decoder files (Draco, Basis, meshopt) are served from the app, never from a CDN at runtime. Every
load has a loading, a failure and a retry state. Geometry that needs solid modelling comes from the project's modelling
pipeline; use the Forma guide of `threejs-geometry` only when the project already has the `forma-3d` CLI.

```ts
// stage/frame-system.ts
export interface FrameSystem {
  update(delta: number, elapsed: number): void;
}

// systems/orbit-spin.ts: a system with scratch objects, no allocation per frame
export function createOrbitSpin(target: Object3D, radiansPerSecond: number): FrameSystem {
  const spinAxis = new Vector3(0, 1, 0);
  const spinStep = new Quaternion();

  return {
    update(delta) {
      spinStep.setFromAxisAngle(spinAxis, radiansPerSecond * delta);
      target.quaternion.premultiply(spinStep);
    },
  };
}
```

## 3. Project defaults

For a new project, or when one of these is missing:

- Vite with the TypeScript template (`npm create vite@latest <app> -- --template vanilla-ts`), or the app of the
  framework bundle (`react-starter`, `angular-starter`) with a wrapper add-on.
- The latest `three` and the matching `@types/three`; import add-ons from `three/addons/…`. Keep the installed
  revision in an existing project and check version-sensitive APIs in `node_modules/three` first (`threejs-upgrade`
  for bumps).
- `WebGLRenderer` by default. `WebGPURenderer` from `three/webgpu` only when the feature needs it (compute, TSL node
  materials, `ClusteredLighting`) and the target browsers have it; then `await renderer.init()` before the first
  render and keep the WebGL2 fallback working (`threejs-webgpu`).
- `@gltf-transform/cli` as a dev dependency with an `npm run assets` script that turns `assets-src/` into compressed
  files in `public/models/`; the source files are not shipped.
- Debug tools (`lil-gui`, `stats-gl`, the WebGPU `Inspector`) only in development builds, behind `import.meta.env.DEV`.
- The ESLint config of `typescript-conventions`, plus `no-restricted-globals` for `requestAnimationFrame` (turned off
  for the stage file) and `no-restricted-imports` for `three/examples/jsm/*` (use `three/addons/*`).
- Tests: Vitest for the model, factories and system maths in Node; Playwright with GPU flags for screenshots of the
  real scene, with a fixed camera, viewport, pixel ratio, seed and paused animation (`threejs-testing`).

## 4. Definition of done

Run the checks of `typescript-conventions`, or of the framework skill, and fix everything they report. On top of them:

- The scene renders in a browser with no errors or three.js and WebGL warnings in the console, after a resize, a
  hidden-to-visible switch and at a pixel ratio above 1.
- Changed visuals have a Playwright screenshot with a tolerance, taken after assets are ready and a frame is rendered,
  with the backend (WebGL or WebGPU) named in the test. Baselines are kept per three.js revision.
- Repeated mounts or asset swaps leave `renderer.info.memory` stable (section 2).
- A search over the changed code finds no `new Vector3`, `new Quaternion`, `new Matrix4`, `.clone()` or `traverse(`
  inside an `update`, no `requestAnimationFrame` outside the stage, no `Clock`, no `window.addEventListener('resize'`
  and no CDN URLs for decoders.
- For performance work, report device, backend, pixel ratio and frame time before and after (`threejs-performance`).

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say
which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| A whole 3D experience, or not sure which skill owns a task | `threejs-web` (its routing table) |
| Cameras, framing, transforms, resize, the render loop | `threejs-scene` |
| Primitives, `BufferGeometry`, instancing, `BatchedMesh` | `threejs-geometry` |
| PBR materials, glass, texture colour | `threejs-materials` |
| Environment maps, lights, shadows | `threejs-lighting` |
| GLSL, custom shader effects | `threejs-shaders` |
| WebGPU, TSL, compute, porting GLSL to TSL | `threejs-webgpu` |
| glTF loading, compression, gltf-transform, decoders | `threejs-assets` |
| Animation clips, skeletons, crossfades, scroll motion | `threejs-animation` |
| Picking, dragging, camera controls, pointer lock, gamepad | `threejs-interaction` |
| HTML overlays, scroll sections, several views, SSR boundaries | `threejs-html` |
| Bloom, ambient occlusion, antialiasing | `threejs-postprocessing` |
| Particles, point clouds, Gaussian splats | `threejs-particles` |
| Rigid bodies and collisions with Rapier | `threejs-physics` |
| Slow frames, compile stalls, memory growth | `threejs-performance` |
| Black canvas, missing meshes, wrong colours, flicker | `threejs-debugging` |
| Visual tests, fixtures, lifecycle tests | `threejs-testing` |
| Keyboard, screen readers, reduced motion | `threejs-accessibility` |
| Positional sound | `threejs-audio` |
| VR and AR sessions, controllers | `threejs-xr` |
| A playable game: loop, input, character controller | `threejs-game` |
| Product viewers and configurators | `threejs-product-viewer` |
| BIM/IFC, GIS, 3D Tiles, measurement, clipping | `threejs-spatial-data` |
| Build paths, hosting, decoder delivery | `threejs-deployment` |
| Version bumps, deprecations, renamed APIs | `threejs-upgrade` |
| 3D in React with React Three Fiber | `react-threejs-conventions` (bundle `react-threejs-starter`) |
| 3D in Angular with Angular Three | `angular-threejs-conventions` (bundle `angular-threejs-starter`) |
| UI design around the canvas, Tailwind CSS, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
| Everything else: TypeScript types, Vitest patterns | see the routing table of `typescript-conventions` |
