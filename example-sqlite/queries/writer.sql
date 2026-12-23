-- name: InsertWriter :one
insert into writer (name, bio) values (@name, @bio) returning *;

-- name: InsertWriterOrIgnore :execrows
insert or ignore into writer (name) values (?);

-- name: ReplaceWriter :one
replace into writer (id, name, bio) values (@id, @name, @bio) returning *;

-- name: SelectWriter :one
select * from writer where id = @id;

-- name: SelectNames :many
select name from writer order by id;

-- name: DeleteWriters :exec
delete from writer;
