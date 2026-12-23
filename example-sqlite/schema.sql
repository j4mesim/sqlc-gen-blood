create table writer (
    id integer primary key autoincrement,
    name text not null unique,
    bio text
);

create table entry (
    id integer primary key,
    writer_id integer not null references writer (id),
    title varchar(200) not null,
    mood text not null,
    pinned boolean not null default false,
    -- Whole numbers come back from SQLite as integers here.
    price decimal(10, 2) not null,
    rating real,
    photo blob,
    tags text not null default '[]',
    written_at datetime not null,
    edited_at datetime
);
