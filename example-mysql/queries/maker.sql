-- name: InsertMaker :execlastid
insert into maker (name, note, founded) values (sqlc.arg(name), sqlc.narg(note), ?);

-- name: InsertMakerIgnore :execlastid
insert ignore into maker (name) values (?);

-- name: InsertMakerWithID :exec
insert into maker (id, name) values (?, ?);

-- name: SelectMaker :one
select * from maker where id = ?;

-- name: SelectNames :many
select name from maker order by name;

-- name: UpdateNote :execrows
update maker set note = sqlc.narg(note) where id = sqlc.arg(id);

-- name: SelectNote :one
select note from maker where id = ?;

-- name: DeleteMakers :exec
delete from maker;

-- name: SelectOnlyMaker :one
select * from maker;
