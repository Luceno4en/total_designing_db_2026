create or replace view fongelina_food.how_much_money as
with recursive months as (
    select
        date_trunc('month', min(delivery_timestamp))::date as month_date
    from fongelina_food."order"
    where status = 'доставлен'

    union all

    select (month_date + interval '1 month')::date
    from months
    where month_date < (
        select date_trunc('month', max(delivery_timestamp))::date
        from fongelina_food."order"
        where status = 'доставлен'
    )
),
monthly_orders as (
    select
        date_trunc('month', delivery_timestamp)::date as month_date,
        sum(order_amount) as sum_no_commission,
        sum(total_amount) as sum_with_commission,
        sum(commission) as commission
    from fongelina_food."order"
    where status = 'доставлен'
    group by date_trunc('month', delivery_timestamp)::date
),
monthly_pay as (
    select
        make_date(year, month, 1) as month_date,
        sum(amount) as courier_pay
    from fongelina_food.courier_pay
    group by year, month
),
result as (
    select
        m.month_date,
        coalesce(o.sum_no_commission, 0) as sum_no_commission,
        coalesce(o.sum_with_commission, 0) as sum_with_commission,
        coalesce(o.commission, 0) as commission,
        coalesce(p.courier_pay, 0) as courier_pay
    from months m
    left join monthly_orders o on o.month_date = m.month_date
    left join monthly_pay p on p.month_date = m.month_date
)
select
    to_char(month_date, 'YYYY-MM') as year_month,
    sum_no_commission,
    sum_with_commission,
    commission,
    lag(commission, 1, 0) over (order by month_date) as prev_commission,
    commission - lag(commission, 1, 0) over (order by month_date) as commission_diff,
    courier_pay,
    commission - courier_pay as net_profit
from result;

---проверка
--select *
--from fongelina_food.how_much_money
--order by year_month;