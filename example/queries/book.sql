-- name: InsertBook :exec
insert into book (
    id, author_id, title, genre, second_genre, type, match, pages, shelf, price, rating, weight, cover, tags, scores, metadata, published_at
) values (
    @id, @author_id, @title, @genre, sqlc.narg(second_genre), @type, @match, @pages, sqlc.narg(shelf), @price,
    sqlc.narg(rating), sqlc.narg(weight), sqlc.narg(cover), @tags, sqlc.narg(scores), @metadata, @published_at
);

-- name: SelectBook :one
select * from book where id = @id;

-- name: SelectBooksByGenre :many
select id, title from book where genre = any(@genres::genre[]) order by title;

-- name: SelectBooksWithAuthor :many
select book.id, author.id, title, author.name as author_name, author.bio
from book join author on author.id = book.author_id
order by title;

-- name: SelectBooksEmbedded :many
select sqlc.embed(book), sqlc.embed(author) from book join author on author.id = book.author_id order by title;

-- name: SelectPageTotal :one
select count(*) as books, coalesce(sum(pages), 0)::bigint as pages from book;

-- name: SelectLongestTitle :one
select max(length(title))::integer as longest from book;

-- name: BookExists :one
select exists (select 1 from book where title = @title) as found;

-- name: MoveBooks :many
-- A write inside a CTE.
with moved as (
    update book set author_id = @to_author where author_id = @from_author returning id
)
select id from moved order by id;

-- name: SelectTitlesOnShelves :many
select title from book where shelf = any(@shelves::smallint[]) order by title;

-- name: SelectTitlesLike :many
select title from book where title like @prefix || '%' and '$1 "\' <> title order by title;

-- name: SelectTitleStarts :many
-- `left` takes an integer and nothing wider.
select left(title, @length) as start from book order by title;

-- name: InsertSample :one
insert into archive.sample (sample, flags, numbers, ratios, blobs, genres)
values (@sample, @flags, @numbers, @ratios, @blobs, @genres)
returning *;

-- name: SelectNamesWithNull :one
select array['a', null]::text[] as names;

-- name: SelectMatrix :one
select '{{a,b},{c,d}}'::text[] as matrix;

-- name: EchoSql :one
-- Its parameter is named after a namespace the generated body uses.
select @sql::text as sql;

-- name: EchoDouble :one
select @value::double precision as value;
