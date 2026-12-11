BEGIN;
INSERT INTO orders (user_id, Number_orders, status) VALUES (1, 'ORD-2001', 'Создан');
INSERT INTO order_items (order_id, product_id, quantity)
VALUES ((SELECT id FROM orders WHERE Number_orders = 'ORD-2001'), 1, 2);
COMMIT;
-- Транзакции
-- Оформляется новый заказ для клиента и сразу добавляются 2 кАпучино в состав чека и все эти шаги сделались без ошибок
-- поэтому БД работает успешно они выполнились

SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;
-- Для сорванной транзакции я посчитала количество заказов и позиций естественно до ошибки должно быть 17 и 21

BEGIN;
INSERT INTO orders (user_id, Number_orders, status) VALUES (2, 'ORD-2002', 'Создан');
-- Для 1 задания создаётся шапка заказа ORD-2002

INSERT INTO order_items (order_id, product_id, quantity)
VALUES ((SELECT id FROM orders WHERE Number_orders = 'ORD-2002'), 1, -5);
-- Для второго задания специально ломается нашим ограничением CHECK (quantity > 0), так как количество -5
-- Вывод субдешка выдает ошибку а именно новая строка в отношении "order_items" нарушает ограничение "order_items_quantity_check"

ROLLBACK;
-- Откатываем транзакцию назад первое задание это создание заказа ORD-2002 тоже отменяется, 
-- чтобы в базе не висел пустой чек

SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;
-- Проверяем счётчики ПОСЛЕ отката числа снова 17 и 21, база осталась целой

-- Бесполезный вид(ладно безопасный)
DROP VIEW IF EXISTS v_safe_users;
CREATE VIEW v_safe_users AS
SELECT id, Name
FROM Users;
-- Создаётся безопасный вид для сотрудников здесь видны только имена клиентов, а телефон и почта скрыты
-- потому что это личная информация

DROP ROLE IF EXISTS coffee_guest;
CREATE ROLE coffee_guest WITH LOGIN PASSWORD 'guest_pass';
GRANT SELECT ON v_safe_users, Products, orders TO coffee_guest;
-- Создаётся гостевой аккаунт, которому разрешено только смотреть меню, заказы и безопасный список имён

SET ROLE coffee_guest;
-- SET ROLE - это переключатель текущей роли 
-- Переключаемся в режим гостя для проверки прав.

SELECT * FROM v_safe_users;
-- Чтение безопасного вида проходит успешно через SELECT гость видит только id и имена

SELECT Phone FROM v_safe_users;
-- Попытка вытащить скрытую колонку телефона отбивается
-- Вывод СУБД: ОШИБКА: столбец "phone" не существует

SELECT * FROM Users;
-- Попытка прочитать исходную таблицу клиентов напрямую тоже отбивается тк субедешка выдаст ошибку
-- о том что нет доступа к таблице users

INSERT INTO Products (Name, price) VALUES ('Взлом меню', 1.00);
-- Попытка гостя добавить свой товар или поменять данные блокируется опять же субд выдает 
-- ошибку нет доступа к таблице products

RESET ROLE;
-- Возвращаемся обратно в свой главный аккаунт администратора

REVOKE ALL PRIVILEGES ON v_safe_users, Products, orders FROM coffee_guest;
DROP ROLE coffee_guest;
-- Забираем все выданные права и удаляем временного гостя, чтобы не оставлять лишних учётных записей
