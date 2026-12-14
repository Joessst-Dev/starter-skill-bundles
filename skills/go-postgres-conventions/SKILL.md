---
name: go-postgres-conventions
description: 'House conventions for PostgreSQL in Go with pgx, sqlc and goose: repository shape, transactions, error mapping, migrations, project defaults, the definition of done and which bundled skill to load. Builds on go-conventions. Use when writing, reviewing or testing SQL, sqlc queries, goose migrations or repositories in a Go project, or adding a database to a Go service.'
version: 0.2.0
---

# Go + PostgreSQL conventions

These rules add to `go-conventions` for Go code that uses PostgreSQL, with [pgx](https://github.com/jackc/pgx),
[sqlc](https://sqlc.dev) and [goose](https://github.com/pressly/goose). Everything in `go-conventions` still applies,
and so does `fiber-conventions` in a web API or `cobra-conventions` in a CLI. Where `golang-database` names other tools
(sqlx, golang-migrate), this skill wins: the project uses sqlc and goose.

## 1. Data access shape

SQL lives in `.sql` files, never in Go strings. sqlc turns it into type-safe Go code:

| Path | Holds |
|------|-------|
| `internal/db/migrations/*.sql` | goose migrations, the single source of the schema |
| `internal/db/queries/*.sql` | the queries, one file per table or feature, each with a `-- name: GetOrder :one` header |
| `internal/db/` | sqlc's generated code (package `db`). Never edit it by hand |

- **A repository per feature** (`internal/orders/repository.go`) wraps `*db.Queries` and is the only code that
  uses it. It maps generated rows to domain types. Generated types never reach services or handlers.
- **Map database errors to the feature's sentinel errors** in the repository, so services can tell what went wrong
  without importing pgx:

```go
func (r *OrderRepository) Find(ctx context.Context, id int64) (Order, error) {
    row, err := r.queries.GetOrder(ctx, id)
    if errors.Is(err, pgx.ErrNoRows) {
        return Order{}, ErrNotFound
    }
    if err != nil {
        return Order{}, fmt.Errorf("get order %d: %w", id, err)
    }
    return toOrder(row), nil
}

func isUniqueViolation(err error) bool {
    var pgErr *pgconn.PgError
    return errors.As(err, &pgErr) && pgErr.Code == pgerrcode.UniqueViolation
}
```

- **The service decides where a transaction starts. pgx stays out of it.** The service package declares the
  small interface it needs, for example `InTx(ctx context.Context, fn func(Repositories) error) error`. The db
  layer implements it with `pgx.BeginFunc` and builds the repositories on `queries.WithTx(tx)`. Keep transactions
  short: no HTTP calls or other slow work inside them.
- Optional filters use `sqlc.narg`, lists use `= ANY(@ids::bigint[])`, and very different shapes get their own
  named query. Never build SQL by string concatenation.
  Lists are paginated (keyset pagination on an indexed column for large tables). Bulk inserts use `:copyfrom`.

## 2. Schema and migrations

- One goose migration per change, created with `goose -dir internal/db/migrations create <name> sql -s`
  (sequential numbers). Every file has a `-- +goose Up` and a working `-- +goose Down` section.
- **Never edit a migration that has been merged.** Fix it with a new migration. If your unmerged migration's
  number collides with one from main, renumber yours.
- Breaking changes (rename, drop, type change, `NOT NULL` on a filled table) go through expand/contract: add the
  new column or table, write both, backfill, switch reads, and drop the old one in a later release. Create indexes on
  large tables with `CREATE INDEX CONCURRENTLY` in a migration marked `-- +goose NO TRANSACTION`.
- Postgres rules: `snake_case` names, `bigint generated always as identity` primary keys (UUIDv7 when IDs must be
  opaque or made by the client), `timestamptz`, `text`, `numeric` for money, `NOT NULL` wherever it holds, and an index
  on every foreign key. The details: `postgresql-table-design`.
- `golang-database` asks for human review of migration SQL. Write the migration, then name it in your report so that
  a person reviews it before it runs anywhere shared.

## 3. Project defaults

For a new project, or when one of these is missing:

- `github.com/jackc/pgx/v5` with `pgxpool`, `github.com/jackc/pgerrcode`, `github.com/pressly/goose/v3`, and sqlc
  as a tool dependency (`go get -tool github.com/sqlc-dev/sqlc/cmd/sqlc`). All at their latest releases.
- `sqlc.yaml` in the repository root:

```yaml
version: "2"
sql:
  - engine: postgresql
    schema: internal/db/migrations
    queries: internal/db/queries
    gen:
      go:
        package: db
        out: internal/db
        sql_package: pgx/v5
        emit_pointers_for_null_types: true
```

- The migrations are embedded (`internal/db/migrations/embed.go` with `//go:embed *.sql`). A separate
  `cmd/migrate` binary applies them with `goose.NewProvider(goose.DialectPostgres, …)`. The service does not migrate
  on startup.
- `DATABASE_URL` comes from the environment into the config struct. Create one pool in `main` with
  `pgxpool.New`, pass it down, and close it on shutdown. Set the pool size with `pool_max_conns` in the URL or with
  `pgxpool.ParseConfig`.
- The readiness probe calls `pool.Ping(ctx)` with a short timeout.
- `make generate` runs `go tool sqlc generate`. A `compose.yaml` with the same Postgres major as production serves
  local runs.

## 4. Definition of done

Run the checks of `go-conventions` section 4 (and section 4 of `fiber-conventions` in a web API or `cobra-conventions` in
a CLI). On top of them:

```sh
go tool sqlc diff        # no output means the generated code matches the queries
go tool sqlc vet
```

- Repository tests run against a real Postgres from the testcontainers-go `postgres` module, never against mocks
  or SQLite. Start one container per package (`TestMain` or a Ginkgo `BeforeSuite`), migrate it with goose, and
  clean up the data between tests.
- A test runs every migration up, all the way down and up again on an empty database.
- Each query that has a `WHERE`, a join or a custom mapping has a repository test, and each mapped error
  (`ErrNotFound`, `ErrConflict`, …) has a test as well.

Do not skip, delete or weaken a failing test to make the run pass. If something cannot be fixed, say so and say which
check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| pgx, `database/sql`, scanning, NULLs, transactions, isolation, pool tuning, batching | `golang-database` |
| Table design: types, keys, constraints, indexes, partitioning | `postgresql-table-design` |
| Slow queries, `EXPLAIN`, missing indexes, locking, connection limits, row-level security | `supabase-postgres-best-practices` |
| The HTTP layer on top of the repositories | `fiber-conventions` (bundle `go-webapi-starter`) |
| The commands of a CLI on top of the repositories | `cobra-conventions` (bundle `go-cli-starter`) |
| Server-rendered pages with templ and htmx on top of the repositories | `templ-htmx-conventions` (bundle `go-htmx-starter`) |
| Everything else: naming, errors, tests, linting, concurrency | see the routing table of `go-conventions` |
