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
    with delivered as (
        select order_id, restaurant_id, client_id, total_amount
        from fongelina_food."order"
        where status = 'доставлен'
    ),
    totals as (
        select restaurant_id,
               sum(total_amount) as total_amount,
               avg(total_amount) as avg_amount
        from delivered
        group by restaurant_id
    ),
    best_product as (
        select restaurant_id, product_name
        from (
            select d.restaurant_id, p.product_name,
                   row_number() over (
                       partition by d.restaurant_id
                       order by sum(os.quantity) desc, random()) as rn
            from delivered d
            join fongelina_food.order_structure os on os.order_id = d.order_id
            join fongelina_food.product p on p.product_id = os.product_id
            group by d.restaurant_id, p.product_id, p.product_name
        ) x
        where rn = 1
    ),
    best_client as (
        select restaurant_id, login
        from (
            select d.restaurant_id, c.login,
                   row_number() over (
                       partition by d.restaurant_id
                       order by count(*) desc, random()) as rn
            from delivered d
            join fongelina_food.client c on c.client_id = d.client_id
            group by d.restaurant_id, c.client_id, c.login
        ) x
        where rn = 1
    )
    select r.restaurant_name,
           bp.product_name,
           coalesce(t.total_amount, 0),
           t.avg_amount,
           bc.login
    from fongelina_food.restaurant r
    left join totals t on t.restaurant_id = r.restaurant_id
    left join best_product bp on bp.restaurant_id = r.restaurant_id
    left join best_client bc on bc.restaurant_id = r.restaurant_id;
$$;
