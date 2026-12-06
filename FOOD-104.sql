create or replace procedure add_product(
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
---проверяем существование ресторана
    if not exists (
        select 1
        from fongelina_food.restaurant
        where restaurant_id = p_restaurant_id
    ) then
        raise exception 'Ресторан с таким id не существует';
    end if;
---проверяем существование категории
    if not exists (
        select 1
        from fongelina_food.product_category
        where product_category_id = p_product_category_id
    ) then
        raise exception 'Категория с таким id не существует';
    end if;
---проверяем цену
    if p_price < 0 then
        raise exception 'Цена блюда не может быть отрицательной';
    end if;
---проверяем рейтинг
    if p_rating is not null and (p_rating < 0 or p_rating > 5) then
        raise exception 'Рейтинг должен быть от 0 до 5';
    end if;
---добавляем блюдо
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

---проверка
select restaurant_id
from fongelina_food.restaurant
limit 1;

select product_category_id
from fongelina_food.product_category
limit 1;

call fongelina_food.add_product(
    'Тестовое блюдо'::varchar,
    'd059bcd3-0852-435f-9920-5fd3709d6b61'::uuid,
    500.00::numeric,
    '5ac79feb-3ca1-438c-bf6b-ed8561109504'::uuid,
    null::text,
    null::numeric,
    'доступно'::fongelina_food.product_status,
    'Описание тестового блюда'::text
);

select *
from fongelina_food.product
where product_name = 'Тестовое блюдо';