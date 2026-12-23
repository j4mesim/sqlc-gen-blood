# sqlc-gen-blood

- `plugin/` turns sqlc's request into a `Plan` (`plan.blood`, every refusal) and the plan into text (`write.blood`, no refusals). What differs between databases hangs off `Engine` (`engine.blood`), with one file of types each (`postgres.blood`, `sqlite.blood`).
- `generated/` in `example/` (PostgreSQL) and `example-sqlite/` is output. Change `plugin/`, build, then run `sqlc generate` in both.
- A new feature gets a query in the example of each database it works on, and a test that runs it. Why: text that looks right can still fail to compile, or come back wrong.
- A new check gets a line in `scripts/mutants.txt` that removes it. Why: a check no test notices can be lost silently.
- `plugin/generated/` is `bproto`'s output for `plugin/proto/codegen.proto`, copied from sqlc 1.31.1.
- Verify with `bash scripts/build-and-test.sh`, and with `mutants` when `plugin/` changed.
