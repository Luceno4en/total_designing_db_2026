create or replace procedure fongelina_food.add_product(
    p_product_name varchar(100),
    p_product_category_id uuid,
    p_price numeric(8,2),
    p_restaurant_id uuid,
    p_photo_url text,
    p_rating numeric(3,2),
    p_status fongelina_food.product_status,
    p_description text
)
language plpgsql
as $$
begin
    if not exists (
        select 1
        from fongelina_food.restaurant
        where restaurant_id = p_restaurant_id
    ) then
        raise exception 'Ресторан с таким id не существует';
    end if;

    if not exists (
        select 1
        from fongelina_food.product_category
        where product_category_id = p_product_category_id
    ) then
        raise exception 'Категория с таким id не существует';
    end if;

    if p_price < 0 then
        raise exception 'Цена блюда не может быть отрицательной';
    end if;

    if p_rating is not null and (p_rating < 0 or p_rating > 5) then
        raise exception 'Рейтинг должен быть от 0 до 5';
    end if;

    insert into fongelina_food.product (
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
        p_product_name,
        p_product_category_id,
        p_price,
        p_restaurant_id,
        p_photo_url,
        p_rating,
        p_status,
        p_description
    );

    raise notice 'Блюдо успешно добавлено';
end;
$$;

select routine_name
from information_schema.routines
where routine_schema = 'fongelina_food'
  and routine_name = 'add_product';