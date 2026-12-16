---
name: go-mongodb-conventions
description: 'House conventions for MongoDB in Go with the official driver v2 and golang-migrate: repository shape, filters, transactions, error mapping, migrations, project defaults, the definition of done and which bundled skill to load. Builds on go-conventions. Use when writing, reviewing or testing MongoDB repositories, queries, aggregations, indexes or migrations in a Go project, or adding MongoDB to a Go service.'
version: 0.1.0
---

# Go + MongoDB conventions

These rules add to `go-conventions` for Go code that uses MongoDB, with the official
[Go driver v2](https://github.com/mongodb/mongo-go-driver) and [golang-migrate](https://github.com/golang-migrate/migrate).
Everything in `go-conventions` still applies, and so does `fiber-conventions` in a web API or `cobra-conventions` in a
CLI. Where the bundled MongoDB skills show other languages or tools, this skill wins.

## 1. Data access shape

| Path | Holds |
|------|-------|
| `internal/db/migrations/*.json` | golang-migrate migrations: indexes, validators and data changes, the single source of the schema |
| `internal/<feature>/repository.go` | the repository: the only code that touches the feature's `*mongo.Collection` |
| `internal/<feature>/document.go` | the BSON document structs (`orderDocument`), unexported, with explicit `bson` tags |

- **A repository per feature** owns its collection and maps document structs to domain types. Documents never
  reach services or handlers, and `bson` tags never appear on domain types.
- **Map driver errors to the feature's sentinel errors** in the repository, so services can tell what went wrong
  without importing the driver:

```go
func (r *OrderRepository) Find(ctx context.Context, id bson.ObjectID) (Order, error) {
    var document orderDocument
    err := r.orders.FindOne(ctx, bson.D{{Key: "_id", Value: id}}).Decode(&document)
    if errors.Is(err, mongo.ErrNoDocuments) {
        return Order{}, ErrNotFound
    }
    if err != nil {
        return Order{}, fmt.Errorf("find order %s: %w", id.Hex(), err)
    }
    return document.toOrder(), nil
}

func (r *OrderRepository) Insert(ctx context.Context, order Order) error {
    _, err := r.orders.InsertOne(ctx, newOrderDocument(order))
    if mongo.IsDuplicateKeyError(err) {
        return ErrConflict
    }
    return err
}
```

- **Build filters, updates and pipelines with `bson.D` from typed values.** Never decode a filter from request JSON
  or put user input in a key: a value like `{"$ne": null}` turns into an operator. Use `bson.D` where order matters
  (sorts, index keys, pipeline stages) and `bson.M` only for unordered lookups.
- **Design for single-document atomicity first.** Keep what changes together in one document and update it with one
  `UpdateOne` and `$set`, `$inc` or `$push`, guarded by a `version` field where writers race. Use a transaction only
  for an invariant across documents. The service decides where it starts: it declares a small interface, for
  example `InTx(ctx context.Context, fn func(ctx context.Context) error) error`, and the db layer implements it with
  `client.StartSession` and `session.WithTransaction`. Keep transactions short: no HTTP calls or other slow work.
- Read only the fields you need (`options.Find().SetProjection`). Lists are paginated with a range on an indexed
  field (`_id` or `createdAt` plus `_id`), never with large `Skip` values, and always have a `Limit`. Bulk writes use
  `InsertMany` or `BulkWrite`. Close every cursor (`defer cursor.Close(ctx)`) or read it with `cursor.All`.

## 2. Schema and migrations

- One migration pair per change, created with `migrate create -ext json -dir internal/db/migrations -seq <name>`.
  Each file is a JSON array of `db.runCommand` documents (`createIndexes`, `dropIndexes`, `collMod`, `create`,
  `update`), all keys in quotes. The `.down.json` file undoes the `.up.json` file.
- **Never edit a migration that has been merged.** Fix it with a new migration. If your unmerged migration's
  number collides with one from main, renumber yours.
- **Every collection gets a `$jsonSchema` validator** (`create` with `validator`, changed later with `collMod`), with
  `validationAction: "error"` once existing documents match it.
- Breaking changes (renaming a field, changing its type or shape, making it required) go through expand/contract:
  read both shapes, write the new one, backfill in a migration or a batch job, switch reads, and drop the old field
  in a later release. A `schemaVersion` field helps when documents of both shapes live side by side.
- Document rules: `camelCase` field names, `_id` as `bson.ObjectID` (UUIDv7 when IDs must come from the client),
  `time.Time` in UTC, `bson.Decimal128` for money, and no unbounded arrays. Index keys follow equality, sort, range.
  The details: `mongodb-schema-design`.
- Indexes and validators live only in migrations, never in code that runs at startup.
- Name each new migration in your report, so that a person reviews it before it runs anywhere shared.

## 3. Project defaults

For a new project, or when one of these is missing:

- `go.mongodb.org/mongo-driver/v2`, `github.com/golang-migrate/migrate/v4` and
  `github.com/testcontainers/testcontainers-go/modules/mongodb`, all at their latest releases.
- golang-migrate still builds on driver v1. Keep that to `cmd/migrate`: open it with
  `migrate.NewWithSourceInstance("iofs", source, mongoURI)` (source from `iofs.New`, driver import
  `_ "github.com/golang-migrate/migrate/v4/database/mongodb"`) and never pass it a client. Application code imports
  only `/v2`.
- The migrations are embedded (`internal/db/migrations/embed.go` with `//go:embed *.json`). The separate
  `cmd/migrate` binary applies them. The service does not migrate on startup.
- `MONGODB_URI` comes from the environment into the config struct and names the database in its path
  (`mongodb://host:27017/shop`). Create one client in `main` with `mongo.Connect(options.Client().ApplyURI(uri))`,
  pass it down, and `Disconnect` it on shutdown. Set pool size and timeouts in the URI or the options
  (`mongodb-connection`).
- The readiness probe calls `client.Ping(ctx, readpref.Primary())` with a short timeout.
- A `compose.yaml` runs the same MongoDB major as production as a single-node replica set, because transactions
  need a replica set.

## 4. Definition of done

Run the checks of `go-conventions` section 4 (and section 4 of `fiber-conventions` in a web API or
`cobra-conventions` in a CLI). On top of them:

- Repository tests run against a real MongoDB from the testcontainers-go `mongodb` module started with
  `mongodb.WithReplicaSet`, never against mocks or an in-memory fake. Start one container per package (`TestMain`
  or a Ginkgo `BeforeSuite`), run the migrations, and drop the data between tests. The container's connection
  string has no database and points at the container's internal address: add the database to the path and
  `directConnection=true` to the query before you connect or migrate.
- A test runs every migration up, all the way down and up again on an empty database.
- Each filter, update and aggregation pipeline has a repository test, and each mapped error (`ErrNotFound`,
  `ErrConflict`, …) has a test as well. A test inserts a document that breaks the validator and expects the error.

Do not skip, delete or weaken a failing test to make the run pass. If something cannot be fixed, say so and say which
check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Document shape: embed or reference, arrays, validation, patterns, schema review | `mongodb-schema-design` |
| Indexes, slow queries, `explain()`, aggregation performance | `mongodb-query-optimizer` |
| Pool size, timeouts, connection errors, client reuse | `mongodb-connection` |
| The HTTP layer on top of the repositories | `fiber-conventions` (bundle `go-webapi-starter`) |
| The commands of a CLI on top of the repositories | `cobra-conventions` (bundle `go-cli-starter`) |
| Server-rendered pages with templ and htmx on top of the repositories | `templ-htmx-conventions` (bundle `go-htmx-starter`) |
| Everything else: naming, errors, tests, linting, concurrency | see the routing table of `go-conventions` |

The bundled MongoDB skills can use the MongoDB MCP server when it is configured. Without it they still work from the
code. Never run a write or an index change on a shared cluster through it without asking.
