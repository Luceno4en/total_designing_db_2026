create or replace procedure fongelina_food.courier_salary()
language plpgsql
as $$
begin
    with stats as (
        select c.courier_id,
               c.status,
               c.coefficient,
               count(o.order_id) as order_count,
               coalesce(sum(o.commission), 0) as commission_sum
        from fongelina_food.courier c
        left join fongelina_food."order" o
            on o.courier_id = c.courier_id
           and o.status = 'доставлен'
           and o.delivery_timestamp >= date_trunc('month', current_date)
           and o.delivery_timestamp < date_trunc('month', current_date) + interval '1 month'
        group by c.courier_id, c.status, c.coefficient
    ),
    paid as (
        insert into fongelina_food.courier_pay
            (year, month, courier_id, amount, coefficient_used)
        select extract(year from current_date)::int,
               extract(month from current_date)::int,
               courier_id,
               round(coefficient * commission_sum, 2),
               coefficient
        from stats
        on conflict (year, month, courier_id)
        do update set amount = excluded.amount,
                      coefficient_used = excluded.coefficient_used
        returning courier_id
    )
    update fongelina_food.courier c
    set coefficient = case
        when s.order_count <= 150 then 0.1
        when s.order_count <= 250 then 0.2
        when s.order_count <= 500 then 0.3
        else 0.5
    end
    from stats s
    where c.courier_id = s.courier_id
      and s.status <> 'уволен';

    raise notice 'Зарплата курьеров рассчитана';
end;
$$;

---call fongelina_food.insert_test_data(10);
---call fongelina_food.courier_salary();
---select * from fongelina_food.courier_pay;