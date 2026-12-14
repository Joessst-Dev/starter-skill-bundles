---
name: frontend-design-conventions
description: 'House conventions for frontend design with Tailwind CSS v4: design direction, Tailwind and styling rules, accessibility and responsive defaults, project defaults, the definition of done and which bundled skill to load. Use when designing, building, restyling or reviewing a web UI, page or component, or setting up Tailwind CSS in a project.'
version: 0.1.1
---

# Frontend design conventions

These rules apply to any web UI styled with [Tailwind CSS v4](https://tailwindcss.com/docs), whatever renders the
markup: Angular, React or another JavaScript framework, Go templates, templ, Thymeleaf or plain HTML. The rest of the
code follows its own conventions skill (`go-conventions`, `java-conventions`, `typescript-conventions` and their
framework skills, such as `angular-conventions`). Where the two disagree on
a question of markup, styling or accessibility, this skill wins.

The house rules hold for component and template code too: descriptive names (`OrderSummaryCard`, not `Card2`), at
most 2 levels of nested conditionals or loops in a component, and 80 lines as the signal to split a component.

## 1. Design direction

- **Decide the direction before writing markup.** Name the subject, the audience and the primary job of the screen,
  then pick a palette, type and layout that fit that subject. `frontend-design` explains how. If the brief does not
  say what the product is, propose one and confirm it.
- **The existing design wins.** In a project that already has tokens, components or a style guide, extend them. Do
  not start a second visual system, and do not restyle screens nobody asked about.
- **Take the mechanics from the bundled skills, not their sample values.** `tailwind-design-system` and
  `design-system-patterns` show how to layer tokens; their example palettes are placeholders. Choose the values for
  this subject (`visual-design-foundations` for type scales, color and spacing).
- Use real content while designing. Lorem ipsum hides layout problems with long names, empty lists and translations.
- Motion supports a change of state (opening, saving, an error); it is not decoration. See `interaction-design`.

## 2. Tailwind and styling rules

- **Tokens live in one `@theme` block** in the one CSS entry file (`src/styles/app.css` or
  `web/static/app.css`). Name them by purpose (`--color-surface`, `--color-danger`), not by value (`--color-red-2`).
  Components use the utilities those tokens create (`bg-surface`, `text-danger`), never raw hex or `oklch()` values.
- **No arbitrary values** (`w-[347px]`, `text-[#3a3a3a]`) when a token or a standard utility fits. If one is truly
  needed, add a token instead when it appears twice.
- **A repeated class list becomes a component or template partial**, not an `@apply` class. Use `@apply` only in
  `@layer base` for element defaults and to style markup you do not control (third-party widgets, rendered Markdown).
- Variants of one component (size, intent) go through one variant map (`cva` in a JavaScript project, a small helper
  or partial parameter elsewhere), not through string concatenation spread across call sites.
- **Mobile first.** Unprefixed utilities are the small-screen layout; add `sm:`, `md:`, `lg:` for larger screens.
  Use container queries (`@container`, `@md:`) for components that sit in containers of different widths. See
  `responsive-design`.
- **Dark mode through tokens.** Override the color tokens once for dark mode (`@custom-variant dark` with a class,
  or `prefers-color-scheme`); components then need few or no `dark:` utilities.
- **Accessibility is part of the design, not a later pass** (WCAG 2.2 AA, `accessibility-compliance`):
  - text contrast at least 4.5:1, large text and UI parts at least 3:1, in light and dark mode;
  - every interactive element is reachable and usable with the keyboard and has a visible `focus-visible:` style;
    never remove the outline without a replacement;
  - semantic elements first (`<button>`, `<a href>`, `<nav>`, `<label for>`); ARIA only where HTML has no element;
  - touch targets at least 24×24 px (aim for 44×44 on touch screens);
  - animations run under `motion-safe:` or have a `motion-reduce:` fallback.

## 3. Project defaults

For a new project, or when one of these is missing:

- `tailwindcss` v4 at the latest release. With a JavaScript build, use the `@tailwindcss/vite` plugin; for
  server-rendered templates (Go, Java), use the Tailwind CLI (`@tailwindcss/cli`, or the standalone executable when
  the project has no Node) and put the build command in the `Makefile` or build file. Do not create a v3 `tailwind.config.js`; migrate an existing one when touching the setup.
- The entry file starts with `@import "tailwindcss";`, then `@theme`, then the dark-mode overrides, then
  `@layer base`. If templates live outside the scanned folders, add them with `@source`.
- Class order is sorted by `prettier-plugin-tailwindcss` in a JavaScript project; elsewhere, keep layout → spacing →
  typography → color → state.
- One icon set (for example Lucide or Heroicons) as inline SVG with `aria-hidden="true"`, or a label when the icon
  stands alone.
- Fonts are self-hosted (`@font-face` with `font-display: swap`) or the system stack. No font CDN without a reason.
- Images have `width`, `height` and `alt` (`alt=""` for decorative ones); large images load `loading="lazy"`.

## 4. Definition of done

Run the build and the project's own checks (linting, formatting, tests) from its language conventions. On top of them:

- Every new or changed screen covers its states: loading, empty, error, success, and long or missing content.
- Look at the result, do not only read the code: start the app and take screenshots with `webapp-testing` at 375,
  768 and 1280 px wide, in light and dark mode. Check them before reporting the UI as finished.
- Go through the screen with the keyboard only: tab order follows the visual order, focus is always visible, dialogs
  trap and return focus.
- Run an automated accessibility check (axe through Playwright, see `wcag-audit-patterns`) and fix every violation of
  WCAG 2.2 A and AA it reports.
- No raw color values or new arbitrary values in component code; new tokens are in the `@theme` block.

Do not skip, delete or weaken a failing check to make the run pass. If something cannot be fixed, say so and say which
check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Aesthetic direction, typography and layout choices, avoiding templated looks | `frontend-design` |
| Tailwind v4 setup, `@theme` tokens, component variants, dark mode, v3 migration | `tailwind-design-system` |
| Type scales, color systems, spacing, iconography | `visual-design-foundations` |
| Token layers, theming, component library architecture | `design-system-patterns` |
| Breakpoints, container queries, fluid layouts and type | `responsive-design` |
| WCAG 2.2, ARIA patterns, screen readers, mobile accessibility | `accessibility-compliance` |
| Auditing a site for accessibility and fixing violations | `wcag-audit-patterns` |
| Microinteractions, transitions, loading and feedback states | `interaction-design` |
| Screenshots, console logs and browser checks of the running app | `webapp-testing` |
| Application code of the project | the language or framework conventions skill (`go-conventions`, `java-conventions`, `typescript-conventions`, `angular-conventions`, …) |
