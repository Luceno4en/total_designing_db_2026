# Протокол проверок FoodExpress

Схема: `fongelina_food`, база `foodexpress` (PostgreSQL, порт 5433). Проверки выполнялись в отдельном соединении под пользователем `inspector` (`select current_user;` вернул `inspector`).

## FOOD-101. Схема

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `select count(*) from information_schema.tables where table_schema = 'fongelina_food';` | 12 таблиц и 1 представление | 13 (12 `BASE TABLE` и 1 `VIEW` — `how_much_money`) |
| enum-типы схемы (`pg_type`, `typtype = 'e'`) | 8 | 8 |
| внешние ключи (`information_schema.table_constraints`, `FOREIGN KEY`) | по схеме | 13 |

## FOOD-102. insert_test_data

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `call fongelina_food.insert_test_data(10);` на пустых таблицах | без ошибок | Выполнено: «тестовые данные успешно добавлены. значение: 10» (при выполнении выходит уведомление PostgreSQL о том, что временной таблицы ещё нет, это штатное сообщение `drop table if exists`) |
| Счётчики по 12 таблицам после одного вызова | address 50, client 10, client_address 40, courier 10, courier_pay 60, order 50, order_structure 50, payment 50, product 50, product_category 10, restaurant 10, review 50 | Совпало полностью |
| Повторный вызов без очистки | без ошибок, данные добавляются | Выполнено без ошибок; счётчики вдвое больше (address 100, client 20, client_address 80, courier 20, courier_pay 120, order 100, order_structure 100, payment 100, product 100, product_category 20, restaurant 20, review 100) |
| Активные курьеры (`status <> 'уволен'`), BR-6.6 | больше 0 | 20 |
| Даты заказов (`min`, `max` по `order_timestamp`) | в пределах 6 месяцев, с начала окна выплат | min 2026-07-05 16:59:01, max — не позже текущего момента |
| Согласованность `courier_pay` с заказами (BR-10.2, BR-10.7) | 0 расхождений | 0 |
| У каждого доставленного заказа есть выплата за его месяц | 0 заказов без выплаты | 0 |

## FOOD-103. erase_test_data

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `call fongelina_food.erase_test_data();` | без ошибок | «Все данные успешно удалены» |
| Счётчики по 12 таблицам | везде 0 | Везде 0 |
| Повторный вызов | не падает | Без ошибок |

## FOOD-104. add_product

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| Добавление «Тестовое блюдо», цена 500.00, существующие ресторан и категория | блюдо добавлено | «Блюдо успешно добавлено»; в `product` одна запись, `rating = NULL` |
| Несуществующий `restaurant_id` | понятная ошибка | `ОШИБКА: Ресторан с таким id не существует` |
| Отрицательная цена (-5.00) | ошибка | `ОШИБКА: Цена блюда не может быть отрицательной` |

## FOOD-105. Триггер rating_change

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| Триггер на `review` | `trg_rating_change` на INSERT, UPDATE, DELETE | 3 строки: INSERT, DELETE, UPDATE |
| Три отзыва на одно блюдо с рейтингами 3, 4, 5 из трёх разных заказов | `product.rating = 4` | 4 |
| Удаление отзыва с рейтингом 3 | 4.5 | 4.5 |
| Изменение рейтинга оставшегося отзыва с 4 на 5 | 5 | 5 |
| Удаление всех тестовых отзывов | `NULL` | `NULL` |
| Отзыв на ресторан с рейтингом 4 | `restaurant.rating = 4` | 4 |
| Удаление этого отзыва | `NULL` | `NULL` |

## FOOD-106. get_statistic

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `select * from fongelina_food.get_statistic();` | по строке на ресторан, колонки restaurant_name, best_product_name, total_amount, avg_amount, best_user | 10 строк, колонки совпадают |
| Строки, где `total_amount < avg_amount` | 0 | 0 |
| Строки, где `best_product_name` или `best_user` NULL | 0 | 0 |

## FOOD-107. courier_salary

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `call fongelina_food.courier_salary();` | без ошибок | Выполнено |
| Записи `courier_pay` за текущий месяц | по одной на курьера | По одной записи на курьера; колонки year, month, courier_id (у всех разный), amount, coefficient_used |
| Повторный вызов и `select count(*), count(distinct courier_id)` за текущий месяц | оба числа равны (дублей нет) | 10 и 10 |
| Двум курьерам коэффициент 0.5, первый уволен; вызов процедуры (BR-10.6) | у уволенного 0.5 остаётся, у работающего 0.1 | Первая строка: уволен, 0.5; вторая: свободен, 0.1 |

## FOOD-108. how_much_money

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `select * from fongelina_food.how_much_money order by year_month;` | колонки year_month, sum_no_commission, sum_with_commission, commission, prev_commission, commission_diff, courier_pay, net_profit | Колонки совпадают |
| Первый месяц | `prev_commission` и `commission_diff` равны NULL | NULL и NULL |
| Строки, где `net_profit <> commission - courier_pay` | 0 | 0 |
| Нет пропущенных месяцев (BR-11.9) | `rows_in_view = expected_rows` | 6 и 6 |

## FOOD-109. Пользователь inspector

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| `select current_user;` | `inspector` | `inspector` |
| Таблицы схемы через `information_schema.tables` | доступны без `permission denied` | 13 (12 таблиц и 1 представление) |
| Таблицы схемы через `pg_catalog.pg_tables` | доступны | 12 (представления в `pg_tables` не входят) |
| Вызовы `insert_test_data`, `erase_test_data`, `add_product`, `get_statistic`, `courier_salary` и `select` из `how_much_money` | выполняются без `permission denied` | Выполняются без ошибок прав (см. тесты выше) |

## FOOD-110. Резервная копия

| Что выполнено | Ожидалось | Получено |
|---|---|---|
| Резервная копия схемы `fongelina_food` (DBeaver, инструмент «Резервная копия», клиент PostgreSQL 18, формат Custom, то есть `pg_dump -Fc`) в файл `foodexpress_fongelina.backup` | файл создан | Задача завершена успешно, выгружены все 12 таблиц схемы, файл `foodexpress_fongelina.backup` создан |
| Восстановление на пустую базу `foodexpress_check` (предварительно созданы схема `exts` и расширение `uuid-ossp`), затем `grants.sql`, затем под `inspector` `call fongelina_food.insert_test_data(10);` и `select * from fongelina_food.get_statistic();` | без ошибок | Восстановление и `grants.sql` выполнены, `insert_test_data(10)` отработала («тестовые данные успешно добавлены. значение: 10»), `get_statistic()` вернула 10 строк с нужными колонками |