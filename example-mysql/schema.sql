create table maker (
    id bigint unsigned primary key auto_increment,
    name varchar(200) not null unique,
    note text,
    founded date
);

create table product (
    sku char(12) primary key,
    maker_id bigint unsigned not null,
    title varchar(200) not null,
    size enum('small', 'extra-large', 'self') not null,
    second_size enum('small', 'extra-large', 'self'),
    labels set('new', 'sale') not null,
    `match` boolean not null,
    tiny tinyint not null,
    tiny_unsigned tinyint unsigned not null,
    small smallint,
    small_unsigned smallint unsigned,
    medium mediumint not null,
    stock int not null,
    stock_unsigned int unsigned not null,
    big bigint not null,
    big_unsigned bigint unsigned not null,
    price decimal(10, 2) not null,
    rating double,
    weight float,
    photo blob,
    digest binary(4),
    made year,
    detail json not null,
    listed_at datetime(6) not null,
    sold_at timestamp null,
    opens time,
    foreign key (maker_id) references maker (id)
);
