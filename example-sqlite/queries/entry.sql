-- name: InsertEntry :one
insert into entry (id, writer_id, title, mood, pinned, price, rating, photo, tags, written_at, edited_at)
values (@id, @writer_id, @title, @mood, @pinned, @price, @rating, @photo, @tags, @written_at, @edited_at)
returning *;

-- name: SelectEntry :one
select * from entry where id = @id;

-- name: SelectTitlesByIds :many
select title from entry where id in (sqlc.slice('ids')) order by id;

-- name: SelectTitlesExcept :many
select title from entry where id not in (sqlc.slice('ids')) order by id;

-- name: SelectTitlesRated :many
select title from entry where rating in (sqlc.slice('ratings')) order by id;

-- One list used twice, another list, and plain parameters before, between and after them.
-- name: SearchEntries :many
select id from entry
where price >= @min_price
  and (id in (sqlc.slice('entry-ids')) or writer_id in (sqlc.slice('entry-ids')))
  and title <> @except_title
  and mood in (sqlc.slice(moods))
order by id
limit @max_rows;

-- name: PinEntries :execrows
update entry set pinned = @pinned where id in (sqlc.slice('ids'));

-- name: SelectTitlesLike :many
select title from entry where title like @part || '%' or title like '%' || @part order by id;

-- name: SelectTitlesFirstTagged :many
select title from entry where json_extract(tags, '$[0]') = cast(@tag as text) order by id;

-- name: SelectEntriesEmbedded :many
select sqlc.embed(entry), sqlc.embed(writer) from entry join writer on writer.id = entry.writer_id order by entry.id;

-- name: SelectEntriesWithWriter :many
select entry.id, writer.id, writer.name as writer_name, writer.bio
from entry left join writer on writer.id = entry.writer_id
order by entry.id;

-- name: SelectTotals :one
select count(*) as entries, sum(price) as total, avg(price) as mean, cast(max(title) as text) as last_title from entry;

-- name: SelectLastTitle :one
select cast(max(title) as text) as title from entry;

-- name: SelectOnlyEntry :one
select title from entry;

-- name: EchoDouble :one
select cast(@value as real) as value;
