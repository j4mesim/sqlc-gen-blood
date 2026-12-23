-- name: InsertProduct :exec
insert into product (
    sku, maker_id, title, size, second_size, labels, `match`, tiny, tiny_unsigned, small, small_unsigned, medium, stock,
    stock_unsigned, big, big_unsigned, price, rating, weight, photo, digest, made, detail, listed_at, sold_at, opens
) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);

-- name: SelectProduct :one
select * from product where sku = ?;

-- One name and one list used twice, another list, and nameless parameters between them. A ? here is not one.
-- name: SearchProducts :many
select sku from product
where stock >= ? /* nor is this ? */
  and (sku in (sqlc.slice(words)) or title in (sqlc.slice(words)))
  and title <> sqlc.arg(except_title) and concat(title, '?', "it\"s ?") <> sqlc.arg(except_title)
  and size in (sqlc.slice(sizes)) # and this ?
order by sku
limit ? offset ?;

-- name: SelectSkusExcept :many
select sku from product where sku not in (sqlc.slice(skus)) order by sku;

-- name: SelectProductsWithMaker :many
select product.sku, product.title, maker.id, maker.name as maker_name, maker.note
from product left join maker on maker.id = product.maker_id and maker.note is not null
order by product.sku;

-- name: SelectProductsEmbedded :many
select sqlc.embed(product), sqlc.embed(maker) from product join maker on maker.id = product.maker_id order by product.sku;

-- name: SelectTotals :one
select count(*) as products, cast(sum(stock) as signed) as stock, cast(max(title) as char) as last_title,
    exists (select 1 from maker) as any_maker
from product;

-- name: SelectTitlesLike :many
select title from product where title like concat(cast(sqlc.arg(part) as char), '%') order by title;
