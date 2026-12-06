create or replace function fongelina_food.get_statistic()
returns table (
    restaurant_name varchar,
    best_product_name varchar,
    total_amount numeric,
    avg_amount numeric,
    best_user varchar
)
language sql
as $$
    select
        r.restaurant_name,

        (
            select p.product_name
            from fongelina_food."order" o
            join fongelina_food.order_structure os
                on os.order_id = o.order_id
            join fongelina_food.product p
                on p.product_id = os.product_id
            where o.restaurant_id = r.restaurant_id
              and o.status = 'доставлен'
            group by p.product_id, p.product_name
            order by sum(os.quantity) desc
            limit 1
        ) as best_product_name,

        coalesce(sum(o.total_amount), 0) as total_amount,

        avg(o.total_amount) as avg_amount,

        (
            select c.login
            from fongelina_food."order" o2
            join fongelina_food.client c
                on c.client_id = o2.client_id
            where o2.restaurant_id = r.restaurant_id
              and o2.status = 'доставлен'
            group by c.client_id, c.login
            order by count(*) desc
            limit 1
        ) as best_user

    from fongelina_food.restaurant r
    left join fongelina_food."order" o
        on o.restaurant_id = r.restaurant_id
       and o.status = 'доставлен'

    group by r.restaurant_id, r.restaurant_name;
$$;

select *
from fongelina_food.get_statistic();