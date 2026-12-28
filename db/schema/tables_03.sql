set search_path to fongelina_food, exts;

create table address (
    address_id uuid primary key default exts.uuid_generate_v4(), --PK
    street varchar(100) not null,
    house_number varchar(10) not null,
    apartment_office varchar(10)
);

create table client (
    client_id uuid primary key default exts.uuid_generate_v4(), --PK
    login varchar(100) not null unique,
    password varchar(32) not null,
    check (password ~ '^[0-9a-fA-F]{32}$'),
    phone_number varchar(12) not null unique
);

create table courier (
    courier_id uuid primary key default exts.uuid_generate_v4(), --PK
    last_name varchar(50) not null,
    first_name varchar(50) not null,
    middle_name varchar(50), --не у всех есть отчество
    phone_number varchar(12) not null,
    status courier_status not null,
    hire_date date not null,
    dismissal_date date check ((status = 'уволен' and dismissal_date is not null) or (status <> 'уволен' and dismissal_date is null)),
    check (dismissal_date is null or dismissal_date >= hire_date),
    coefficient numeric(2,1) not null default 0.1 check (coefficient between 0.1 and 0.5)
);

create table product_category (
    product_category_id uuid primary key default exts.uuid_generate_v4(), --PK
    product_category_name varchar(100) not null
);

create table client_address (
    client_id uuid not null references client(client_id), --PK,FK
    address_id uuid not null references address(address_id), --PK,FK
    primary key (client_id, address_id)
);

create table restaurant (
    restaurant_id uuid primary key default exts.uuid_generate_v4(), --PK
    restaurant_name varchar(100) not null,
    address_id uuid not null unique references address(address_id), --FK
    description text not null,
    work_start time not null,
    work_end time not null,
    inn varchar(12) not null,
    ogrn varchar(15) not null,
    settlement_account varchar(20) not null,
    rating numeric(3,2) check (rating between 0 and 5),
    status restaurant_status not null,
    check (work_end > work_start)
);

create table product (
    product_id uuid primary key default exts.uuid_generate_v4(), --PK
    product_name varchar(100) not null,
    product_category_id uuid not null references product_category(product_category_id), --FK
    price numeric(8,2) not null check (price >= 0),
    restaurant_id uuid not null references restaurant(restaurant_id), --FK
    photo_url text,
    rating numeric(3,2) check (rating between 0 and 5),
    status product_status not null,
    description text not null,
    unique (product_id, restaurant_id)
);

create table "order" (
    order_id uuid primary key default exts.uuid_generate_v4(), --PK
    courier_id uuid not null references courier(courier_id), --FK
    client_id uuid not null, --FK
    address_id uuid not null, --FK
    restaurant_id uuid not null references restaurant(restaurant_id), --FK
    order_timestamp timestamp not null default current_timestamp,
    delivery_timestamp timestamp,
    order_amount numeric(10,2) not null check (order_amount > 0),
    commission numeric(10,2) not null,
    total_amount numeric(10,2) not null check (total_amount >= 1000),
    status order_status not null,
    pay_status order_pay_status not null,
    description text,
    unique (order_id, client_id),
    unique (order_id, restaurant_id),
    foreign key (client_id, address_id) references client_address(client_id, address_id), --чтобы Клиент1 не мог оформить заказ на адрес Клиента2
    check (commission = round(order_amount * 0.10, 2)),
    check (total_amount = order_amount + commission),
    check (delivery_timestamp >= order_timestamp),
    check ((status = 'доставлен' and delivery_timestamp is not null) or (status <> 'доставлен' and delivery_timestamp is null))
);

create table order_structure (
    order_id uuid not null,
    product_id uuid not null ,
    restaurant_id uuid not null,
    quantity numeric(8,2) not null check (quantity > 0),
    primary key (order_id, product_id),
    foreign key (order_id, restaurant_id) references "order"(order_id, restaurant_id),
    foreign key (product_id, restaurant_id) references product(product_id, restaurant_id)
);

create table courier_pay (
    year int not null, --PK
    month int not null check (month between 1 and 12), --PK
    courier_id uuid not null references courier(courier_id), --PK,FK
    amount numeric(10,2) not null check (amount >= 0),
    coefficient_used numeric(2,1) not null check (coefficient_used between 0.1 and 0.5),
    primary key (year, month, courier_id)
);

create table payment (
    payment_id uuid primary key default exts.uuid_generate_v4(),
    order_id uuid not null references "order"(order_id),
    payment_type payment_type not null,
    amount numeric(10,2) not null check (amount > 0),
    transaction_id varchar(64) not null unique,
    transaction_timestamp timestamp not null,
    status payment_status not null
);

create unique index payment_one_success_idx on payment (order_id) where status = 'успех';

create table review (
    review_id uuid primary key default exts.uuid_generate_v4(), --PK
    client_id uuid not null, --FK
    review_timestamp timestamp not null,
    entity_id uuid not null,
    entity_type review_entity_type not null,
    order_id uuid not null,
    description text not null,
    photo_url text,
    rating numeric(3,2) not null check (rating between 1 and 5),
    unique (order_id, entity_type, entity_id),
    foreign key (order_id, client_id) references "order"(order_id, client_id)
);
