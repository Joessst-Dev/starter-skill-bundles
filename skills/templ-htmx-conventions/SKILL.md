---
name: templ-htmx-conventions
description: 'House conventions for server-rendered Go web apps with templ and htmx on Fiber v3: views layer of templ components, full page or fragment per request, progressive enhancement, 422 re-render, htmx redirects, safe templ output, project defaults, the definition of done and which bundled skill to load. Builds on fiber-conventions. Use when writing, reviewing or testing templ components, hx-* attributes or the Fiber handlers that render them, or starting a new server-rendered Go web app.'
version: 0.2.0
---

# templ and htmx conventions

These rules add to `fiber-conventions` and `go-conventions` for server-rendered pages built with
[templ](https://templ.guide) and [htmx 2](https://htmx.org). Everything there still applies: the handler, service
and repository layers, the middleware order, health endpoints, graceful shutdown, readable names, at most 2 nesting
levels and 80 lines as the refactoring signal. That last rule counts for templ components too. Where they disagree on
an HTML question, this skill wins.

The `htmx` and `templui` skills write their examples for Echo and pass `echo.Context` into components. Translate them
to Fiber, and follow section 1 instead of passing the request context.

## 1. Layering

| Layer | Does | Knows about Fiber |
|-------|------|-------------------|
| handler | parse and validate the request, call the service, build a view model, pick page or fragment, set `HX-*` headers | yes |
| view | templ components: layouts, pages, partials | no: takes view-model structs |
| service, repository | as in `fiber-conventions` | no |

- Views live next to their feature in `internal/<feature>/views`. The shared layout and the error page live in
  `internal/web/layout`. UI components stay where the `templui` CLI put them.
- **Components never take `fiber.Ctx`**, and they never call services or the database. The handler gathers
  everything first, including the CSRF token and the current user, and passes a view model such as `OrderListView`.
  That keeps components testable without a server.
- Render through one helper, so the content type and status are always set:

```go
func render(c fiber.Ctx, status int, component templ.Component) error {
    c.Set(fiber.HeaderContentType, fiber.MIMETextHTMLCharsetUTF8)
    c.Status(status)
    return component.Render(c.Context(), c.Response().BodyWriter())
}
```

## 2. Rendering and htmx rules

- HTML routes are plural nouns at the root (`/orders`, `/orders/:id/edit`). A JSON API, if there is one, stays under
  `/v1` with the rules of `fiber-conventions`.
- **One URL, two shapes.** A normal request, a boosted one (`HX-Boosted`) and a history restore
  (`HX-History-Restore-Request`) get the full page. Any other htmx request (`HX-Request: true`) gets only the fragment.
  Set `c.Append(fiber.HeaderVary, "HX-Request")` so caches keep the two apart. Put the check in one helper
  (`wantsFragment(c)`), not in every handler.
- **Progressive enhancement.** Links have a real `href`, and forms have `action` and `method`, so the page works
  without JavaScript. Add `hx-boost` or `hx-get`/`hx-post` on top.
- **Invalid input re-renders the form** with the submitted values, the field errors and status `422`. Set up htmx 2 in
  the layout to swap it, and to swap error pages too:

```html
<meta name="htmx-config" content='{"responseHandling":[{"code":"204","swap":false},{"code":"[23]..","swap":true},{"code":"422","swap":true},{"code":"[45]..","swap":true,"error":true}]}'>
```

- **Errors go through the one Fiber error handler.** For `/v1` it writes problem details as in `fiber-conventions`.
  For an HTML route it renders the error page, or, for an htmx request, an error message with `HX-Retarget: #flash`
  and `HX-Reswap: innerHTML`, so it lands in the layout's message area and not in the middle of a table. A `500`
  never shows internal details.
- **After a successful POST, PUT or DELETE,** redirect an htmx request with `HX-Location` (or `HX-Redirect` for a
  full reload), and a normal request with `303 See Other`. Return `200` with the changed fragment when the page stays.
- Keep server state on the server. Update other parts of the page with out-of-band swaps (`hx-swap-oob`) or an
  `HX-Trigger` event that those parts listen for, not with client-side state. A short `hx-on:*` is fine. Use Alpine.js
  only when htmx and templUI's `Script()` cannot do the job.
- **Safe output.** templ escapes text and attributes, so don't work around it. No `templ.Raw` and no `templ.SafeURL`
  on anything a user typed. Build JSON attributes with `templ.JSONString`, never with `fmt.Sprintf`:
  `hx-vals={ templ.JSONString(map[string]string{"orderId": view.OrderID}) }`. Pass data to scripts through `data-*`
  attributes or `templ.JSONScript` (see `templui`'s `templ-interpolation.md`).
- **CSRF:** use Fiber's `csrf` middleware for every non-GET route. The handler reads the token with
  `csrf.TokenFromContext(c)` into the view model. The layout sends it on every htmx request with
  `hx-headers={ templ.JSONString(map[string]string{"X-Csrf-Token": view.CSRFToken}) }` on `<body>`, and forms carry
  it in a hidden field. Check the header and field names against the middleware's extractor for the installed Fiber
  version.

## 3. Project defaults

For a new project, or when one of these is missing:

- templ as a Go tool, so its version sits in `go.mod`: `go get -tool github.com/a-h/templ/cmd/templ@latest`, then
  `go tool templ generate`. Add `//go:generate go tool templ generate` to the package with `NewApp`. **Commit the
  generated `*_templ.go` files**, so `go build` and `go install` work without templ.
- htmx 2, the latest release, downloaded once into `web/static/htmx.min.js`, embedded with `embed.FS` and served
  through Fiber's `static` middleware with long cache headers. No CDN, so the app has no runtime third-party
  dependency and the version is visible in the repository. Add extensions the same way, only when needed.
- Live reload in development: `go tool templ generate --watch --proxy="http://localhost:8080" --cmd="go run ./cmd/web"`.
- Components: for a new project, shadcn-templ v2 through the `templui` skill, but only when the app needs ready-made
  widgets (dialogs, dropdowns, tabs). Do not mix it with hand-copied templUI v1 components.
- Styling with Tailwind CSS v4: install `frontend-design-starter` and follow `frontend-design-conventions`. Add
  `@source "../internal"` if the `.templ` files are outside the folders Tailwind scans.
- `Makefile` targets: `generate` (templ, then Tailwind), `dev` (the live-reload command), `check` (section 4).

## 4. Definition of done

Run the checks of `fiber-conventions` section 4. On top of them:

- `go tool templ generate` followed by `git diff --exit-code` passes, so the committed Go code matches the templates.
  `go tool templ fmt -fail .` passes.
- Every HTML handler has tests through `app.Test`: the full page, the fragment for `HX-Request: true`, the `422`
  re-render with its field errors, and the `HX-*` response headers it sets (`HX-Location`, `HX-Trigger`, …).
- Components with logic (conditionals, loops, error states) have tests that render them into a `bytes.Buffer` and
  query the HTML with `github.com/PuerkitoBio/goquery`. Write them with the given/when/then blocks of `go-conventions`.
- Open each new or changed page in a browser once, click through its htmx interactions and check that the browser
  console has no errors. When `frontend-design-starter` is installed, use `webapp-testing` and run its checks too.

Do not skip, delete or weaken a failing test to make the run pass. If something cannot be fixed, say so and say which
check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| `hx-*` attributes, swaps, triggers, out-of-band updates, SSE, WebSockets, extensions | `htmx` |
| templ syntax and interpolation, Go values in attributes and scripts | `htmx` (`templ-integration.md`), `templui` (`templ-interpolation.md`) |
| Ready-made components, `Script()` setup, converting HTML to templ | `templui` |
| Handler/service/repository layering, middleware, JSON API, health, shutdown | `fiber-conventions` |
| Tailwind, design, accessibility, screenshots | `frontend-design-conventions` (bundle `frontend-design-starter`) |
| SQL, pgx, sqlc, migrations, repositories | `go-postgres-conventions` (bundle `go-postgres-starter`) |
| MongoDB documents, queries, indexes, migrations, repositories | `go-mongodb-conventions` (bundle `go-mongodb-starter`) |
| Everything else: naming, errors, tests, linting, security, concurrency | see the routing table of `go-conventions` |
