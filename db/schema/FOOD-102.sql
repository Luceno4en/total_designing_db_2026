set search_path to fongelina_food, exts;

create or replace procedure fongelina_food.insert_test_data(p_value int)
language plpgsql
set search_path = fongelina_food, exts
as $$
declare
    i int;
    j int;

    v_client_id uuid;
    v_courier_id uuid;
    v_restaurant_id uuid;
    v_category_id uuid;
    v_address_id uuid;
    v_product_id uuid;
    v_order_id uuid;

    v_order_timestamp timestamp;
    v_delivery_timestamp timestamp;

    v_restaurant_status restaurant_status;
    v_product_status product_status;
    v_courier_status courier_status;
    v_order_status order_status;
    v_order_pay_status order_pay_status;
    v_payment_status payment_status;
    v_payment_type payment_type;
    v_review_entity_type review_entity_type;

    v_client_ids uuid[] := array[]::uuid[];
    v_courier_ids uuid[] := array[]::uuid[];
    v_restaurant_ids uuid[] := array[]::uuid[];
    v_category_ids uuid[] := array[]::uuid[];
    v_product_ids uuid[] := array[]::uuid[];
    v_product_restaurant_ids uuid[] := array[]::uuid[];

    v_hire_date date;
    v_dismissal_date date;
    v_work_start time;
    v_work_end time;

begin
    if p_value <= 0 then
        raise exception 'значение должно быть больше нуля';
    end if;

    select e into v_restaurant_status
    from unnest(enum_range(null::restaurant_status)) as x(e)
    where e::text = 'активен';

    select e into v_product_status
    from unnest(enum_range(null::product_status)) as x(e)
    where e::text = 'доступно';

    select e into v_courier_status
    from unnest(enum_range(null::courier_status)) as x(e)
    where e::text = 'свободен';

    select e into v_order_status
    from unnest(enum_range(null::order_status)) as x(e)
    where e::text = 'доставлен';

    select e into v_order_pay_status
    from unnest(enum_range(null::order_pay_status)) as x(e)
    where e::text = 'оплачен';

    select e into v_payment_status
    from unnest(enum_range(null::payment_status)) as x(e)
    where e::text = 'успех';

    select e into v_payment_type
    from unnest(enum_range(null::payment_type)) as x(e)
    where e::text = 'карта';

    select e into v_review_entity_type
    from unnest(enum_range(null::review_entity_type)) as x(e)
    where e::text = 'заказ';

    for i in 1..p_value loop
        insert into client (
            login,
            password,
            phone_number
        )
        values (
            'client_' || exts.uuid_generate_v4()::text,
            md5(random()::text),
            floor(random() * 900000000000 + 100000000000)::bigint::text
        )
        returning client_id into v_client_id;
        v_client_ids := array_append(v_client_ids, v_client_id);
    end loop; 

    for i in 1..p_value loop
        v_courier_status := (enum_range(null::courier_status))[1 + floor(random() * cardinality(enum_range(null::courier_status)))::int];
        if i = 1 and v_courier_status = 'уволен' then
            v_courier_status := 'свободен';
        end if;

        v_hire_date := current_date - (30 + floor(random() * 1000))::int;
        if v_courier_status = 'уволен' then
            v_dismissal_date := v_hire_date + floor(random() * (current_date - v_hire_date + 1))::int;
        else
            v_dismissal_date := null;
        end if;

        insert into courier (
            last_name,
            first_name,
            middle_name,
            phone_number,
            status,
            hire_date,
            dismissal_date,
            coefficient
        )
        values (
            left(repeat(substring('абвгдеёжзийклмнопрстуфхцчшщъыьэюя', 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int),
            left(repeat(substring('абвгдеёжзийклмнопрстуфхцчшщъыьэюя', 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int),
            case when random() < 0.3 then null
                 else left(repeat(substring('абвгдеёжзийклмнопрстуфхцчшщъыьэюя', 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int)
            end,
            '+7' || lpad(floor(random() * 10000000000)::bigint::text, 10, '0'),
            v_courier_status,
            v_hire_date,
            v_dismissal_date,
            round((0.1 + random() * 0.4)::numeric, 1)
        )
        returning courier_id into v_courier_id;
        v_courier_ids := array_append(v_courier_ids, v_courier_id);
    end loop;

    for i in 1..p_value loop
        insert into product_category (
            product_category_name
        )
        values (
            'категория_' || i
        )
        returning product_category_id into v_category_id;
        v_category_ids := array_append(v_category_ids, v_category_id);
    end loop;

    for i in 1..p_value loop
        insert into address (
            street,
            house_number,
            apartment_office
        )
        values (
            left(repeat(substring('абвгдеёжзийклмнопрстуфхцчшщъыьэюя', 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
            left(floor(random() * 10000000000)::bigint::text, 1 + floor(random() * 10)::int),
            case when random() < 0.4 then null else (1 + floor(random() * 500)::int)::text end
        )
        returning address_id into v_address_id;

        v_restaurant_status := (enum_range(null::restaurant_status))[1 + floor(random() * cardinality(enum_range(null::restaurant_status)))::int];
        v_work_start := make_time(6 + floor(random() * 6)::int, (floor(random() * 4) * 15)::int, 0);
        v_work_end := make_time(18 + floor(random() * 6)::int, (floor(random() * 4) * 15)::int, 0);

        insert into restaurant (
            restaurant_name,
            address_id,
            description,
            work_start,
            work_end,
            inn,
            ogrn,
            settlement_account,
            rating,
            status
        )
        values (
            left(repeat(substring('абвгдеёжзийклмнопрстуфхцчшщъыьэюя', 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
            v_address_id,
            repeat(md5(random()::text), 1 + floor(random() * 5)::int),
            v_work_start,
            v_work_end,
            floor(random() * 900000000000 + 100000000000)::bigint::text,
            floor(random() * 9000000000000 + 1000000000000)::bigint::text,
            floor(random() * 9000000000 + 1000000000)::bigint::text || floor(random() * 9000000000 + 1000000000)::bigint::text,
            null,
            v_restaurant_status
        )
        returning restaurant_id into v_restaurant_id;
        v_restaurant_ids := array_append(v_restaurant_ids, v_restaurant_id);
    end loop;

    for i in 1..p_value loop
        v_client_id := v_client_ids[i];
        for j in 1..4 loop
            insert into address (
                street,
                house_number,
                apartment_office
            )
            values (
                'улица клиентов',
                i::text,
                j::text
            )
            returning address_id into v_address_id;

            insert into client_address (
                client_id,
                address_id
            )
            values (
                v_client_id,
                v_address_id
            );
        end loop;
    end loop;

    for i in 1..(p_value * 5) loop
        v_restaurant_id := v_restaurant_ids[((i - 1) % p_value) + 1];
        v_category_id := v_category_ids[((i - 1) % p_value) + 1];
        insert into product (
            product_name,
            product_category_id,
            price,
            restaurant_id,
            photo_url,
            rating,
            status,
            description
        )
        values (
            'блюдо_' || exts.uuid_generate_v4()::text,
            v_category_id,
            700.00,
            v_restaurant_id,
            null,
            null,
            v_product_status,
            'тестовое описание блюда'
        )
        returning product_id into v_product_id;
        v_product_ids := array_append(v_product_ids, v_product_id);
        v_product_restaurant_ids := array_append(v_product_restaurant_ids, v_restaurant_id);
    end loop;

    for i in 1..(p_value * 5) loop
        v_client_id := v_client_ids[((i - 1) % p_value) + 1];
        v_courier_id := v_courier_ids[((i - 1) % p_value) + 1];
        v_restaurant_id := v_restaurant_ids[((i - 1) % p_value) + 1];

        select ca.address_id
        into v_address_id
        from client_address ca
        where ca.client_id = v_client_id
        limit 1;

        v_product_id := null;
        for j in 1..array_length(v_product_ids, 1) loop
            if v_product_restaurant_ids[j] = v_restaurant_id then
                v_product_id := v_product_ids[j];
                exit;
            end if;
        end loop;

        v_order_timestamp :=
    (date_trunc('month', localtimestamp) - interval '5 months')
    + random() * (
        localtimestamp - interval '30 minutes'
        - (date_trunc('month', localtimestamp) - interval '5 months')
    );
        v_delivery_timestamp :=
            v_order_timestamp + interval '15 minutes';

        insert into "order" (
            courier_id,
            client_id,
            address_id,
            restaurant_id,
            order_timestamp,
            delivery_timestamp,
            order_amount,
            commission,
            total_amount,
            status,
            pay_status,
            description
        )
        values (
            v_courier_id,
            v_client_id,
            v_address_id,
            v_restaurant_id,
            v_order_timestamp,
            v_delivery_timestamp,
            1400.00,
            140.00,
            1540.00,
            v_order_status,
            v_order_pay_status,
            'тестовый заказ'
        )
        returning order_id into v_order_id;

        insert into order_structure (
            order_id,
            product_id,
            restaurant_id,
            quantity
        )
        values (
            v_order_id,
            v_product_id,
            v_restaurant_id,
            2
        );

        insert into payment (
            order_id,
            payment_type,
            amount,
            transaction_id,
            transaction_timestamp,
            status
        )
        values (
            v_order_id,
            v_payment_type,
            1540.00,
            exts.uuid_generate_v4()::text,
            v_delivery_timestamp,
            v_payment_status
        );

        insert into review (
            client_id,
            review_timestamp,
            entity_id,
            entity_type,
            order_id,
            description,
            photo_url,
            rating
        )
        values (
            v_client_id,
            v_delivery_timestamp,
            v_order_id,
            v_review_entity_type,
            v_order_id,
            'тестовый отзыв',
            null,
            floor(random() * 5 + 1)
        );
    end loop;

    drop table if exists pg_temp.tmp_courier_months;
    create temp table tmp_courier_months on commit drop as
    with recursive month_data as (
        select
            c.courier_id,
            (date_trunc('month', current_date)::date
                - interval '5 months')::date as month_start,
            1 as month_number,
            0.1::numeric(2,1) as coefficient_used,
            count(o.order_id)::int as delivery_count,
            coalesce(sum(o.commission), 0)::numeric(10,2)
                as commission_sum
        from courier c
        left join "order" o
            on o.courier_id = c.courier_id
            and o.status = v_order_status
            and o.delivery_timestamp >=
                date_trunc('month', current_date) - interval '5 months'
            and o.delivery_timestamp <
                date_trunc('month', current_date) - interval '4 months'
        group by c.courier_id

        union all

        select
            md.courier_id,
            (md.month_start + interval '1 month')::date,
            md.month_number + 1,
            case
                when md.delivery_count <= 150 then 0.1
                when md.delivery_count <= 250 then 0.2
                when md.delivery_count <= 500 then 0.3
                else 0.5
            end::numeric(2,1),
            stats.delivery_count,
            stats.commission_sum
        from month_data md
        cross join lateral (
            select
                count(o.order_id)::int as delivery_count,
                coalesce(sum(o.commission), 0)::numeric(10,2)
                    as commission_sum
            from "order" o
            where o.courier_id = md.courier_id
                and o.status = v_order_status
                and o.delivery_timestamp >=
                    md.month_start + interval '1 month'
                and o.delivery_timestamp <
                    md.month_start + interval '2 months'
        ) stats
        where md.month_number < 6
    )
    select *
    from month_data;

    insert into courier_pay (
        year,
        month,
        courier_id,
        amount,
        coefficient_used
    )
    select
        extract(year from month_start)::int,
        extract(month from month_start)::int,
        courier_id,
        round(coefficient_used * commission_sum, 2),
        coefficient_used
    from tmp_courier_months
    on conflict (year, month, courier_id)
    do update set
        amount = excluded.amount,
        coefficient_used = excluded.coefficient_used;

    update courier c
    set coefficient = case
            when m.delivery_count <= 150 then 0.1
            when m.delivery_count <= 250 then 0.2
            when m.delivery_count <= 500 then 0.3
            else 0.5
        end
    from tmp_courier_months m
    where c.courier_id = m.courier_id
      and m.month_number = 6
      and c.status <> 'уволен';

    raise notice 'тестовые данные успешно добавлены. значение: %', p_value;
end;
$$;

---call fongelina_food.erase_test_data();
---call fongelina_food.insert_test_data(10);
---call fongelina_food.insert_test_data(10);
---select count(*) from fongelina_food."order";
