create or replace procedure fongelina_food.erase_test_data()
language plpgsql
as $$
begin
    delete from fongelina_food.review;
    delete from fongelina_food.payment;
    delete from fongelina_food.order_structure;
    delete from fongelina_food.courier_pay;

    delete from fongelina_food."order";

    delete from fongelina_food.product;
    delete from fongelina_food.restaurant;

    delete from fongelina_food.client_address;
    delete from fongelina_food.courier;
    delete from fongelina_food.client;
    delete from fongelina_food.address;

    delete from fongelina_food.product_category;

    raise notice 'Все данные успешно удалены';
end;
$$;