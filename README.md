# sqlc-gen-blood

Write SQL, get typed [Blood](https://github.com/anomalyco/blood) functions. This is a plugin for [sqlc](https://sqlc.dev): sqlc checks your queries against your schema, and the plugin writes the Blood that runs them.

```sql
-- name: SelectAuthor :one
select * from author where id = @id;
```

becomes

```blood
pub fn select_author(id: i64) -> Author needs { sql.Db } fails { sql.Error }
```

A misspelled column, or a value of the wrong type, now fails before the program runs.

> PostgreSQL only so far. Blood is pre-alpha, and its own docs say not to use its PostgreSQL driver in production.

## Use it

Build the plugin with Blood 0.0.19:

```sh
blood build sqlc_gen_blood.main --release -o target/sqlc-gen-blood
```

Point `sqlc.yaml` at it and run `sqlc generate` (tested with sqlc 1.31.1):

```yaml
version: "2"
plugins:
  - name: blood
    process:
      cmd: /path/to/sqlc-gen-blood
sql:
  - engine: postgresql
    schema: schema.sql
    queries: queries
    codegen:
      - plugin: blood
        out: src/queries
        options:
          namespace: shop.queries
          overrides:
            - db_type: uuid
              blood_type: shop.Uuid
```

The generated files need only Blood's `sql` package. Call them wherever a `sql.Db` is provided; inside `sql.InTx` they join the transaction. [`example/`](example) is a complete package, and [its tests](example/library_tests.blood) call every query.

## What you get

| Query | Returns |
|---|---|
| `:one` | the row. `NotFound` when there is none, `Decode` when there are several |
| `:many` | `Vec` of rows |
| `:exec` | nothing |
| `:execrows` | how many rows changed |

- A query that returns a whole table gives that table's struct. Any other gives `<Query>Row`, or the bare value when there is one column.
- One parameter is passed by itself. Several go in a `<Query>Params` struct.
- `sqlc.embed`, `sqlc.narg`, enums and one-dimensional arrays work. Two columns with one name become `id` and `id_2`.

| PostgreSQL | Blood |
|---|---|
| `boolean` | `bool` |
| `smallint`, `integer`, `bigint` | `i16`, `i32`, `i64` |
| `real`, `double precision` | `f32`, `f64` |
| `text`, `varchar`, `char`, `citext` | `str` |
| `bytea` | `Vec<u8>` |
| `uuid`, `json`, `jsonb`, `numeric`, dates, times, `interval`, `inet`, `cidr`, `macaddr` | `str`, as PostgreSQL writes it |
| an enum | a Blood `enum` |
| a nullable column | `Option` of the above |
| an array | `Vec` of the above |

**Overrides** replace the type for every column of a `db_type`, or for one `column` (`table.column`). Your type needs `sql.FromVal`, `sql.ToVal`, `Eq` and `Show`; see [`example/uuid.blood`](example/uuid.blood).

Anything else is refused with the query's name: other commands (`:copyfrom`, `:batch*`, `:execresult`), arrays of arrays, and types not listed here that have no override.

## Good to know

- sqlc sometimes says a column is never null when it can be, as with `max(...)::integer` over no rows. That row fails with `Decode`.
- Unlike sqlc's Go, `:one` refuses several rows instead of taking the first.
- Dates come back in the session's time zone and date style.

## Work on it

```sh
bash scripts/setup.sh                    # installs the pinned Blood and sqlc
bash scripts/build-and-test.sh           # builds, then runs every example query against PostgreSQL
bash scripts/build-and-test.sh mutants   # checks that the tests notice each bug in scripts/mutants.txt
```
