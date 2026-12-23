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

> Works with PostgreSQL and SQLite, and with MySQL as an experiment: Blood has no released MySQL driver yet. Blood is pre-alpha, and its own docs say not to use its database drivers in production.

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
  - engine: postgresql # or sqlite, or mysql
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

The generated files need only Blood's `sql` package. Call them wherever a `sql.Db` is provided; inside `sql.InTx` they join the transaction. [`example/`](example) (PostgreSQL), [`example-sqlite/`](example-sqlite) and [`example-mysql/`](example-mysql) are complete packages, and their tests call every query.

## What you get

| Query | Returns |
|---|---|
| `:one` | the row. `NotFound` when there is none, `Decode` when there are several |
| `:many` | `Vec` of rows |
| `:exec` | nothing |
| `:execrows` | how many rows changed |
| `:execlastid` (MySQL) | the new row's id, or 0 when the database made none |

- A query that returns a whole table gives that table's struct. Any other gives `<Query>Row`, or the bare value when there is one column.
- One parameter is passed by itself. Several go in a `<Query>Params` struct.
- `sqlc.embed` and `sqlc.narg` work, as do enums, PostgreSQL's one-dimensional arrays, and `sqlc.slice` in SQLite and MySQL.
- Two columns with one name become `id` and `id_2`.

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

| SQLite | Blood |
|---|---|
| `integer`, `int`, `bigint` and the like | `i64` |
| `boolean` | `bool` |
| `real`, `double`, `float`, `decimal`, `numeric` | `f64` |
| `text`, `varchar`, `char`, `clob`, `json` | `str` |
| `date`, `datetime`, `time`, `timestamp` | `str`, as it was stored |
| `blob` | `Vec<u8>` |
| a nullable column | `Option` of the above |

| MySQL | Blood |
|---|---|
| `tinyint(1)`, `boolean` | `bool` |
| `tinyint`, `smallint`, `mediumint` and `int`, `bigint` | `i8`, `i16`, `i32`, `i64` |
| the same, `unsigned` | `u8`, `u16`, `u32`, `u64` |
| `float`, `double` | `f32`, `f64` |
| `char`, `varchar`, `text` and its sizes | `str` |
| `decimal`, `json`, `date`, `datetime`, `timestamp`, `time` | `str`, as the driver writes it |
| `year` | `u16` |
| `binary`, `varbinary`, `blob` and its sizes | `Vec<u8>` |
| an `enum` | a Blood `enum` for each column |
| a nullable column | `Option` of the above |

**Overrides** replace the type for every column of a `db_type`, or for one `column` (`table.column`). Your type needs `sql.FromVal`, `sql.ToVal`, `Eq` and `Show`; see [`example/uuid.blood`](example/uuid.blood).

Anything else is refused with the query's name: other commands (`:copyfrom`, `:batch*`, `:execresult`), arrays of arrays, and types not listed here that have no override.

## Good to know

- sqlc sometimes says a column is never null when it can be, as with `max(...)::integer` over no rows. That row fails with `Decode`.
- Unlike sqlc's Go, `:one` refuses several rows instead of taking the first.
- PostgreSQL's dates come back in the session's time zone and date style.
- An empty `sqlc.slice` makes an empty list: `in` finds nothing and `not in` finds everything. sqlc's Go puts `null` there, and then `not in` finds nothing too.
- sqlc can't tell the type of `max(title)` in SQLite and MySQL. Write `cast(max(title) as text)`, or `as char` in MySQL.
- SQLite here is Blood's own, not the C library. It refuses some SQL that sqlc accepts, such as `json_each`, when the query runs. Its [README](https://github.com/anomalyco/blood/blob/v0.0.19/pkg/bsqlite/README.md) lists what it supports.

## MySQL

Blood 0.0.19 has no MySQL driver. Upstream is writing one, in [#884](https://github.com/anomalyco/blood/pull/884), [#1025](https://github.com/anomalyco/blood/pull/1025) and [#1232](https://github.com/anomalyco/blood/pull/1232). Until it is released, [`example-mysql/package.blood`](example-mysql/package.blood) shows how to use those pull requests on top of 0.0.19.

- MySQL's default password check needs TLS 1.3 with this driver. Without TLS, the user needs `mysql_native_password`.
- Set the connection's `collation` to your tables', which is 255 for MySQL 8's default. Otherwise MySQL refuses to compare `cast(? as char)` with a column.
- A `set` column needs an override with `blood_type: str`.
- `bigint unsigned` works up to the largest `i64`. Past that, the call fails.

## Work on it

```sh
bash scripts/setup.sh                    # installs the pinned Blood and sqlc
bash scripts/build-and-test.sh           # builds, then runs every example query, on PostgreSQL, MySQL and SQLite
bash scripts/build-and-test.sh mutants   # checks that the tests notice each bug in scripts/mutants.txt
```

## Licence

[MIT](LICENSE). `plugin/proto/codegen.proto` is copied from sqlc, under [sqlc's MIT licence](plugin/proto/LICENSE).
