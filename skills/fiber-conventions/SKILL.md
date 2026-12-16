---
name: fiber-conventions
description: 'House conventions for Go HTTP APIs with Fiber v3: handler/service/repository layering, RFC 9457 errors through one error handler, validation, OpenAPI, Fiber project defaults, the definition of done and which bundled skill to load. Builds on go-conventions. Use when writing, reviewing or testing Fiber handlers, routes or middleware, or starting a new Go web API.'
version: 0.4.0
---

# Fiber conventions

These rules add to `go-conventions` for HTTP APIs built with [Fiber v3](https://docs.gofiber.io). Everything in
`go-conventions` still applies: readable names, at most 2 nesting levels, 80 lines as the refactoring signal and its
definition of done. Where the two disagree on an HTTP question, this skill wins.

## 1. Layering

Split every feature into three layers, each in its own file or package under `internal/`:

| Layer | Does | Knows about Fiber |
|-------|------|-------------------|
| handler | parse and validate the request, call the service, map the result and errors to HTTP | yes |
| service | business rules, transactions | no: takes `context.Context` and plain types |
| repository | database access (`go-postgres-conventions` from `go-postgres-starter`, `go-mongodb-conventions` from `go-mongodb-starter`) | no |

Handlers hold no business logic, and services never see `fiber.Ctx`. Pass `c.Context()` down as the
`context.Context`. Wire the layers with constructor injection in `cmd/api/main.go` (`golang-dependency-injection`).

**Values from `fiber.Ctx` are only valid inside the handler.** `c.Params`, `c.Query`, `c.Get`, `c.Body` and the
rest point into a buffer that Fiber reuses after the handler returns. Copy a value (`strings.Clone`, `bytes.Clone`)
before you store it, put it in a struct that outlives the request, or hand it to a goroutine. Binding into a struct
with `c.Bind()` is safe.

## 2. HTTP API rules

- Resource paths are plural nouns (`/orders/:id`), never verbs. Version the API in the path (`/v1`) with
  `app.Group("/v1")`.
- Use the status codes the method implies: `201` with a `Location` header for a create, `204` for a delete, `404`
  for a missing resource, `409` for a conflict, `422` or `400` for invalid input.
- **Errors are RFC 9457 problem details, written in one place.** Install Fiber's handler and let handlers return
  errors instead of writing error responses themselves:

```go
app := fiber.New(fiber.Config{
    ErrorHandler:    openapi.ProblemErrorHandler,
    StructValidator: &structValidator{validate: validator.New()},
})
```

- `ProblemErrorHandler` turns a `*fiber.Error` into its status and a validation error into a `400` with the failed
  fields. Any other error becomes a `500` with no message, so internal details never leak. Services return
  sentinel errors, and the handler maps them:

```go
func (h *OrderHandler) Get(c fiber.Ctx) error {
    order, err := h.orders.Find(c.Context(), c.Params("id"))
    if errors.Is(err, orders.ErrNotFound) {
        return fiber.ErrNotFound
    }
    if err != nil {
        return fmt.Errorf("find order: %w", err)
    }
    return c.JSON(toOrderResponse(order))
}
```

- Validate at the edge: bind into a request struct with `validate:"…"` tags (go-playground/validator, plugged in
  through `StructValidator`), with `c.Bind().Body(&request)`. Never pass an unvalidated request into a service.
- Handlers return response structs (`OrderResponse`), never database rows or domain types with internal fields.
- OpenAPI: generate the spec from the routes with Fiber's `middleware/openapi`
  (`app.Use(openapi.New(openapi.Config{ProblemDetails: true}))`, registered after the routes). It is marked beta, so
  check its docs for the installed Fiber version. Do not add swaggo annotations to a project that does not have
  them already.

## 3. Project defaults

For a new project, or when one of these is missing:

- `github.com/gofiber/fiber/v3`, at the latest release (`go list -m -versions github.com/gofiber/fiber/v3`). Do not
  use Fiber v2 for new code. Its middleware and contrib packages (`swaggo/fiber-swagger` and others) do not work
  with v3.
- `cmd/api/main.go` only reads the config, builds the dependencies and starts the server. Put the routes in a
  function such as `internal/api.NewApp(deps) *fiber.App`, so tests build the same app.
- Configuration from environment variables, read once into a config struct at startup. Fail fast when a required
  value is missing.
- Logging with `log/slog` (JSON in production), with the request id on every line. Metrics and traces:
  `golang-observability`.
- Middleware in this order: `recover`, `requestid`, `logger`, then the rest (`cors`, `limiter`, …) only when
  needed.
- Health endpoints for the platform: `app.Get(healthcheck.LivenessEndpoint, healthcheck.New())` and
  `ReadinessEndpoint`, with a readiness probe that checks the database.
- Graceful shutdown on `SIGINT`/`SIGTERM`:

```go
ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
defer stop()
err := app.Listen(config.Address, fiber.ListenConfig{GracefulContext: ctx, ShutdownTimeout: 10 * time.Second})
```

## 4. Definition of done

Run the checks of `go-conventions` section 4. On top of them:

- Every handler has tests that go through the app (`app.Test(httptest.NewRequest(…))`): the happy path, invalid
  input (`400`/`422` with a problem body) and each mapped service error. Use the app from `NewApp` with fake
  services, not a hand-built router.
- Repositories are tested against a real database, not mocks. For PostgreSQL, see `go-postgres-conventions`
  section 4, for MongoDB `go-mongodb-conventions` section 4.
- Start the server once and call the health endpoint before you report a new service as finished.

Do not skip, delete or weaken a failing test to make the run pass. If something cannot be fixed, say so and say which
check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| SQL, pgx, sqlc, migrations, repositories | `go-postgres-conventions` (bundle `go-postgres-starter`) |
| MongoDB documents, queries, indexes, migrations, repositories | `go-mongodb-conventions` (bundle `go-mongodb-starter`) |
| Logging, metrics, tracing, profiling | `golang-observability` |
| Wiring handlers, services and repositories | `golang-dependency-injection` |
| HTML pages with templ and htmx | `templ-htmx-conventions` (bundle `go-htmx-starter`) |
| Everything else: naming, errors, tests, linting, security, concurrency | see the routing table of `go-conventions` |
