create type genre as enum ('fiction', 'non-fiction', 'self');

create table author (
    id bigint generated always as identity primary key,
    name text not null unique,
    bio text,
    born date
);

-- Every column type the generator maps, and two columns named after Blood keywords.
create table book (
    id uuid primary key,
    author_id bigint not null references author(id),
    title varchar(200) not null,
    genre genre not null,
    second_genre genre,
    type text not null default 'paperback',
    match boolean not null default false,
    pages integer not null,
    shelf smallint,
    price numeric(10, 2) not null,
    rating double precision,
    weight real,
    cover bytea,
    tags text[] not null default '{}',
    scores integer[],
    metadata jsonb not null default '{}',
    published_at timestamptz not null
);

-- One array of every element type, and a table outside the default schema.
create schema archive;

create table archive.sample (
    sample integer primary key,
    flags boolean[] not null,
    numbers bigint[] not null,
    ratios double precision[] not null,
    blobs bytea[] not null,
    genres genre[] not null
);
