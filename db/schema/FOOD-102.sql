set search_path to fongelina_food, exts;

create or replace procedure fongelina_food.insert_test_data(p_value int)
language plpgsql
set search_path = fongelina_food, exts
as $$
declare
    c_alpha constant text := 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';

    i int;
    j int;
    t int;
    k int;
    s int;
    r int;
    idx int;
    v_attempts int;

    v_client_id uuid;
    v_courier_id uuid;
    v_restaurant_id uuid;
    v_category_id uuid;
    v_address_id uuid;
    v_product_id uuid;
    v_order_id uuid;

    v_hire_date date;
    v_dismissal_date date;
    v_work_start time;
    v_work_end time;
    v_order_timestamp timestamp;
    v_delivery_timestamp timestamp;

    v_restaurant_status restaurant_status;
    v_product_status product_status;
    v_courier_status courier_status;
    v_order_status order_status;
    v_cur_status order_status;
    v_pay_status order_pay_status;
    v_payment_type payment_type;
    v_payment_status payment_status;
    v_review_type review_entity_type;

    v_amount numeric;
    v_commission numeric;
    v_total numeric;
    v_qty numeric;
    v_price numeric;

    v_client_ids uuid[] := array[]::uuid[];
    v_courier_ids uuid[] := array[]::uuid[];
    v_category_ids uuid[] := array[]::uuid[];
    v_restaurant_ids uuid[] := array[]::uuid[];
    v_client_address_ids uuid[] := array[]::uuid[];
    v_product_ids uuid[] := array[]::uuid[];
    v_product_prices numeric[] := array[]::numeric[];

    v_item_products uuid[];
    v_item_qty numeric[];

    v_order_ids uuid[] := array[]::uuid[];
    v_order_client_ids uuid[] := array[]::uuid[];
    v_order_restaurant_ids uuid[] := array[]::uuid[];
    v_order_product_ids uuid[] := array[]::uuid[];
    v_order_timestamps timestamp[] := array[]::timestamp[];

begin
    if p_value <= 0 then
        raise exception 'значение должно быть больше нуля';
    end if;

    -- статус «доставлен» нужен для расчёта выплат курьерам (BR-10.5)
    v_order_status := 'доставлен';

    -- клиенты
    for i in 1..p_value loop
        insert into client (login, password, phone_number)
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int)
                || '_' || exts.uuid_generate_v4()::text,
            md5(random()::text),
            '+7' || lpad(floor(random() * 10000000000)::bigint::text, 10, '0')
        )
        returning client_id into v_client_id;
        v_client_ids := array_append(v_client_ids, v_client_id);
    end loop;

    -- курьеры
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
            last_name, first_name, middle_name, phone_number,
            status, hire_date, dismissal_date, coefficient
        )
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int),
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int),
            case when random() < 0.3 then null
                 else left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 50)::int)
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

    -- категории блюд
    for i in 1..p_value loop
        insert into product_category (product_category_name)
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int)
        )
        returning product_category_id into v_category_id;
        v_category_ids := array_append(v_category_ids, v_category_id);
    end loop;

    -- рестораны (у каждого свой адрес, BR-3.3)
    for i in 1..p_value loop
        insert into address (street, house_number, apartment_office)
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
            left(floor(random() * 10000000000)::bigint::text, 1 + floor(random() * 10)::int),
            case when random() < 0.4 then null else (1 + floor(random() * 500)::int)::text end
        )
        returning address_id into v_address_id;

        v_restaurant_status := (enum_range(null::restaurant_status))[1 + floor(random() * cardinality(enum_range(null::restaurant_status)))::int];
        v_work_start := make_time(6 + floor(random() * 6)::int, (floor(random() * 4) * 15)::int, 0);
        v_work_end := make_time(18 + floor(random() * 6)::int, (floor(random() * 4) * 15)::int, 0);

        insert into restaurant (
            restaurant_name, address_id, description, work_start, work_end,
            inn, ogrn, settlement_account, rating, status
        )
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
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

    -- адреса клиентов: value * 4 штук (BR-11.7)
    for i in 1..(p_value * 4) loop
        insert into address (street, house_number, apartment_office)
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
            left(floor(random() * 10000000000)::bigint::text, 1 + floor(random() * 10)::int),
            case when random() < 0.4 then null else (1 + floor(random() * 500)::int)::text end
        )
        returning address_id into v_address_id;
        v_client_address_ids := array_append(v_client_address_ids, v_address_id);
    end loop;

    -- каждому клиенту от 1 до 3 адресов; повтор пары (клиент, адрес) пропускается (BR-2.5)
    for i in 1..p_value loop
        for j in 1..(1 + floor(random() * 3)::int) loop
            insert into client_address (client_id, address_id)
            values (
                v_client_ids[i],
                v_client_address_ids[1 + floor(random() * array_length(v_client_address_ids, 1))::int]
            )
            on conflict do nothing;
        end loop;
    end loop;

    -- блюда: value * 5; у ресторана r блюда лежат на позициях r, r + value, r + 2 * value ...
    for i in 1..(p_value * 5) loop
        v_restaurant_id := v_restaurant_ids[((i - 1) % p_value) + 1];
        v_category_id := v_category_ids[1 + floor(random() * p_value)::int];
        v_product_status := (enum_range(null::product_status))[1 + floor(random() * cardinality(enum_range(null::product_status)))::int];
        v_price := round((100 + random() * 2900)::numeric, 2);

        insert into product (
            product_name, product_category_id, price, restaurant_id,
            photo_url, rating, status, description
        )
        values (
            left(repeat(substring(c_alpha, 1, 1 + floor(random() * 33)::int), 1 + floor(random() * 5)::int), 1 + floor(random() * 100)::int),
            v_category_id,
            v_price,
            v_restaurant_id,
            case when random() < 0.5 then null
                 else 'https://cdn.foodexpress.ru/img/' || md5(random()::text) || '.jpg' end,
            null,
            v_product_status,
            repeat(md5(random()::text), 1 + floor(random() * 5)::int)
        )
        returning product_id into v_product_id;
        v_product_ids := array_append(v_product_ids, v_product_id);
        v_product_prices := array_append(v_product_prices, v_price);
    end loop;

    -- заказы: value * 5
    for i in 1..(p_value * 5) loop
        v_client_id := v_client_ids[1 + floor(random() * p_value)::int];
        v_courier_id := v_courier_ids[1 + floor(random() * p_value)::int];
        -- первые value заказов по одному на каждый ресторан и доставленные,
        -- чтобы у каждого ресторана была статистика
        if i <= p_value then
            r := i;
        else
            r := 1 + floor(random() * p_value)::int;
        end if;
        v_restaurant_id := v_restaurant_ids[r];

        -- адрес доставки только из адресов этого клиента (BR-7.4)
        select ca.address_id
        into v_address_id
        from client_address ca
        where ca.client_id = v_client_id
        order by random()
        limit 1;

        -- от 1 до 5 разных блюд этого ресторана (BR-7.3, BR-7.16)
        k := 1 + floor(random() * 5)::int;
        s := floor(random() * 5)::int;
        v_amount := 0;
        v_item_products := array[]::uuid[];
        v_item_qty := array[]::numeric[];
        for t in 0..(k - 1) loop
            idx := r + ((s + t) % 5) * p_value;
            v_qty := (1 + floor(random() * 4)::int)::numeric * case when random() < 0.2 then 0.5 else 1 end;
            v_item_products := array_append(v_item_products, v_product_ids[idx]);
            v_item_qty := array_append(v_item_qty, v_qty);
            v_amount := v_amount + v_product_prices[idx] * v_qty;
        end loop;

        -- минимальная сумма заказа (BR-1.8, BR-7.11)
        if v_amount < 910 then
            v_price := v_product_prices[r + (s % 5) * p_value];
            v_qty := ceil((910 - v_amount) / v_price);
            v_item_qty[1] := v_item_qty[1] + v_qty;
            v_amount := v_amount + v_qty * v_price;
        end if;

        v_amount := round(v_amount, 2);
        v_commission := round(v_amount * 0.10, 2);
        v_total := v_amount + v_commission;

        v_order_timestamp :=
            (date_trunc('month', localtimestamp) - interval '5 months')
            + random() * (
                localtimestamp - interval '2 hours'
                - (date_trunc('month', localtimestamp) - interval '5 months')
            );

        if i <= p_value or random() < 0.6 then
            v_cur_status := 'доставлен';
        else
            v_cur_status := (enum_range(null::order_status))[1 + floor(random() * cardinality(enum_range(null::order_status)))::int];
        end if;

        if v_cur_status = 'доставлен' then
            v_delivery_timestamp := v_order_timestamp + (10 + floor(random() * 80)::int) * interval '1 minute';
        else
            v_delivery_timestamp := null;
        end if;

        -- статус оплаты согласован со статусом заказа и попытками оплаты (BR-8.7)
        if v_cur_status = 'доставлен' then
            v_pay_status := 'оплачен';
        elsif v_cur_status = 'отменён' then
            if random() < 0.5 then
                v_pay_status := 'ошибка';
            else
                v_pay_status := 'ожидает';
            end if;
        else
            v_pay_status := (enum_range(null::order_pay_status))[1 + floor(random() * cardinality(enum_range(null::order_pay_status)))::int];
        end if;

        insert into "order" (
            courier_id, client_id, address_id, restaurant_id,
            order_timestamp, delivery_timestamp,
            order_amount, commission, total_amount,
            status, pay_status, description
        )
        values (
            v_courier_id, v_client_id, v_address_id, v_restaurant_id,
            v_order_timestamp, v_delivery_timestamp,
            v_amount, v_commission, v_total,
            v_cur_status, v_pay_status,
            case when random() < 0.5 then null
                 else repeat(md5(random()::text), 1 + floor(random() * 3)::int) end
        )
        returning order_id into v_order_id;

        for t in 1..k loop
            insert into order_structure (order_id, product_id, restaurant_id, quantity)
            values (v_order_id, v_item_products[t], v_restaurant_id, v_item_qty[t]);
        end loop;

        -- от 1 до 3 попыток оплаты, успешная не больше одной (BR-8.1)
        v_attempts := 1 + floor(random() * 3)::int;
        for t in 1..v_attempts loop
            v_payment_type := (enum_range(null::payment_type))[1 + floor(random() * cardinality(enum_range(null::payment_type)))::int];
            if t < v_attempts then
                v_payment_status := 'ошибка';
            elsif v_pay_status = 'оплачен' then
                v_payment_status := 'успех';
            elsif v_pay_status = 'ошибка' then
                v_payment_status := 'ошибка';
            else
                v_payment_status := 'в_обработке';
            end if;

            insert into payment (
                order_id, payment_type, amount,
                transaction_id, transaction_timestamp, status
            )
            values (
                v_order_id, v_payment_type, v_total,
                exts.uuid_generate_v4()::text,
                v_order_timestamp + t * interval '1 minute',
                v_payment_status
            );
        end loop;

        v_order_ids := array_append(v_order_ids, v_order_id);
        v_order_client_ids := array_append(v_order_client_ids, v_client_id);
        v_order_restaurant_ids := array_append(v_order_restaurant_ids, v_restaurant_id);
        v_order_product_ids := array_append(v_order_product_ids, v_item_products[1 + floor(random() * k)::int]);
        v_order_timestamps := array_append(v_order_timestamps, v_order_timestamp);
    end loop;

    -- отзывы: value * 5, по одному на заказ, на блюдо из заказа, ресторан заказа или сам заказ (BR-9.2, BR-9.5)
    for i in 1..(p_value * 5) loop
        v_review_type := (enum_range(null::review_entity_type))[1 + floor(random() * cardinality(enum_range(null::review_entity_type)))::int];

        insert into review (
            client_id, review_timestamp, entity_id, entity_type,
            order_id, description, photo_url, rating
        )
        values (
            v_order_client_ids[i],
            v_order_timestamps[i] + (10 + floor(random() * 60)::int) * interval '1 minute',
            case v_review_type
                when 'блюдо' then v_order_product_ids[i]
                when 'ресторан' then v_order_restaurant_ids[i]
                else v_order_ids[i]
            end,
            v_review_type,
            v_order_ids[i],
            repeat(md5(random()::text), 1 + floor(random() * 5)::int),
            case when random() < 0.7 then null
                 else 'https://cdn.foodexpress.ru/img/' || md5(random()::text) || '.jpg' end,
            round((1 + random() * 4)::numeric, 1)
        );
    end loop;

    -- выплаты курьерам за 6 месяцев по доставленным заказам (BR-10.2, BR-10.7)
    drop table if exists tmp_courier_months;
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
        year, month, courier_id, amount, coefficient_used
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
