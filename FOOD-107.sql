create or replace procedure fongelina_food.courier_salary()
language plpgsql
as $$
declare
    v_year integer := extract(year from current_date);
    v_month integer := extract(month from current_date);
begin

    insert into fongelina_food.courier_pay (
        year,
        month,
        courier_id,
        amount,
        coefficient_used
    )
    select
        v_year,
        v_month,
        c.courier_id,
        c.coefficient * coalesce(sum(o.commission), 0),
        c.coefficient
    from fongelina_food.courier c
    left join fongelina_food."order" o
        on o.courier_id = c.courier_id
       and o.status = 'доставлен'
       and extract(year from o.delivery_timestamp) = v_year
       and extract(month from o.delivery_timestamp) = v_month
    group by c.courier_id, c.coefficient

    on conflict (year, month, courier_id)
    do update set
        amount = excluded.amount,
        coefficient_used = excluded.coefficient_used;

    update fongelina_food.courier c
    set coefficient = case
        when stats.order_count <= 150 then 0.1
        when stats.order_count <= 250 then 0.2
        when stats.order_count <= 500 then 0.3
        else 0.5
    end
    from (
        select
            c2.courier_id,
            count(o.order_id) as order_count
        from fongelina_food.courier c2
        left join fongelina_food."order" o
            on o.courier_id = c2.courier_id
           and o.status = 'доставлен'
           and extract(year from o.delivery_timestamp) = v_year
           and extract(month from o.delivery_timestamp) = v_month
        group by c2.courier_id
    ) stats
    where c.courier_id = stats.courier_id
      and c.status != 'уволен';

    raise notice 'Зарплата курьеров рассчитана за %-%', v_year, v_month;

end;
$$;

