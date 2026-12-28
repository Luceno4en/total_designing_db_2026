create or replace function fongelina_food.rating_change()
returns trigger
language plpgsql
as $$
declare
    v_old_type fongelina_food.review_entity_type;
    v_old_id uuid;
    v_new_type fongelina_food.review_entity_type;
    v_new_id uuid;
    r record;
begin
    if tg_op in ('UPDATE', 'DELETE') then
        v_old_type := old.entity_type;
        v_old_id := old.entity_id;
    end if;
    if tg_op in ('INSERT', 'UPDATE') then
        v_new_type := new.entity_type;
        v_new_id := new.entity_id;
    end if;

    for r in
        select distinct t, i
        from (values (v_old_type, v_old_id), (v_new_type, v_new_id)) as x(t, i)
        where t is not null
    loop
        if r.t = 'блюдо' then
            update fongelina_food.product
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'блюдо'
                  and entity_id = r.i
            )
            where product_id = r.i;
        elsif r.t = 'ресторан' then
            update fongelina_food.restaurant
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'ресторан'
                  and entity_id = r.i
            )
            where restaurant_id = r.i;
        end if;
    end loop;

    return null;
end;
$$;

drop trigger if exists trg_rating_change on fongelina_food.review;

create trigger trg_rating_change
after insert or update or delete
on fongelina_food.review
for each row
execute function fongelina_food.rating_change();
