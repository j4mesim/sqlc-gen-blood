# sqlc-gen-blood

- `plugin/` turns sqlc's request into a `Plan` (`plan.blood`, every refusal) and the plan into text (`write.blood`, no refusals). What differs between databases hangs off `Engine` (`engine.blood`), with one file of types each (`postgres.blood`, `sqlite.blood`, `mysql.blood`).
- `generated/` in `example/` (PostgreSQL), `example-sqlite/` and `example-mysql/` is output. Change `plugin/`, build, then run `sqlc generate` in each.
- A new feature gets a query in the example of each database it works on, and a test that runs it. Why: text that looks right can still fail to compile, or come back wrong.
- A new check gets a line in `scripts/mutants.txt` that removes it. Why: a check no test notices can be lost silently.
- `plugin/generated/` is `bproto`'s output for `plugin/proto/codegen.proto`, copied from sqlc 1.31.1.
- `example-mysql/` is not in the workspace: its driver, and so its `sql`, come from a fork of Blood 0.0.21. Move it in once Blood releases a MySQL driver.
- Verify with `bash scripts/build-and-test.sh`, and with `mutants` when `plugin/` changed.
- A new limitation goes in the README's `## Limitations`, near the top, as one short bullet. Why: readers decide by it, so it mustn't be buried.
