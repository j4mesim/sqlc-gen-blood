-- name: InsertAuthor :one
insert into author (name, bio, born) values (@name, sqlc.narg(bio), sqlc.narg(born)) returning *;

-- name: InsertAuthors :many
insert into author (name) select unnest(@names::text[]) returning id;

-- name: SelectAuthor :one
select * from author where id = @id;

-- name: SelectAuthorBio :one
select bio from author where id = @id;

-- name: SelectAuthorBios :many
select bio from author order by id;

-- name: UpdateAuthorBio :execrows
-- Clears the bio when none is given.
update author set bio = sqlc.narg(bio) where id = @id;

-- name: DeleteAuthors :exec
delete from author;

-- name: SelectOnlyAuthor :one
-- Fails unless there is exactly one.
select * from author;
