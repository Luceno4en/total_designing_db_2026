create or replace function fongelina_food.rating_change()
returns trigger
language plpgsql
as $$
begin
    if tg_op = 'DELETE' or tg_op = 'UPDATE' then

        if old.entity_type = 'блюдо' then
            update fongelina_food.product
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'блюдо'
                  and entity_id = old.entity_id
            )
            where product_id = old.entity_id;

        elsif old.entity_type = 'ресторан' then
            update fongelina_food.restaurant
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'ресторан'
                  and entity_id = old.entity_id
            )
            where restaurant_id = old.entity_id;
        end if;

    end if;

    if tg_op = 'INSERT' or tg_op = 'UPDATE' then

        if new.entity_type = 'блюдо' then
            update fongelina_food.product
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'блюдо'
                  and entity_id = new.entity_id
            )
            where product_id = new.entity_id;

        elsif new.entity_type = 'ресторан' then
            update fongelina_food.restaurant
            set rating = (
                select avg(rating)
                from fongelina_food.review
                where entity_type = 'ресторан'
                  and entity_id = new.entity_id
            )
            where restaurant_id = new.entity_id;
        end if;

    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$$;


create trigger trg_rating_change
after insert or update or delete
on fongelina_food.review
for each row
execute function fongelina_food.rating_change();

--select trigger_name
--from information_schema.triggers
--where event_object_schema = 'fongelina_food'
--  and event_object_table = 'review';

---какие отзывы уже есть
--select
--    entity_type,
--    count(*) as review_count
--from fongelina_food.review
--group by entity_type;
---просмотр нескольких существующих отзывов
--select
--    review_id,
--    client_id,
--    order_id,
--    entity_id,
--    entity_type,
--    rating
--from fongelina_food.review
--limit 10;
---найдем тестовое блюдо
--select product_id, product_name, rating
--from fongelina_food.product
--where product_name = 'Тестовое блюдо';
---ищем клиента и заказ для тестового блюда
--select client_id, order_id
--from fongelina_food."order"
--limit 1;

--insert into fongelina_food.review (
--    client_id,
--    review_timestamp,
--    order_id,
--    entity_id,
--    entity_type,
--    rating,
--    description
--)
--values (
--    '0d4c5791-c462-45f3-8022-30b2611f6b8d',
--    current_timestamp,
--    '7b1d5dda-7be0-412d-b160-0ef45798d94d',
--    'bddb1c25-6127-4748-8627-b78d7ec4341e',
--    'блюдо',
--    4.50,
--    'Тест проверки рейтинга'
--);
---тригер
--select product_name, rating
--from fongelina_food.product
--where product_id = 'bddb1c25-6127-4748-8627-b78d7ec4341e';
---проверка1
--update fongelina_food.review
--set rating = 5.00
--where description = 'Тест проверки рейтинга';
---проверка2
--select product_name, rating
--from fongelina_food.product
--where product_id = 'bddb1c25-6127-4748-8627-b78d7ec4341e';
---удаляем тестовый отзыв
--delete from fongelina_food.review
--where description = 'Тест проверки рейтинга';
---снова проверяем
--select product_name, rating
--from fongelina_food.product
--where product_id = 'bddb1c25-6127-4748-8627-b78d7ec4341e';