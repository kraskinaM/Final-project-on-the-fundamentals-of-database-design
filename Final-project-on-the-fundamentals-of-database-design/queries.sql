SELECT o.Number_orders, o.order_date, u.Name AS client_name, o.status
FROM orders o
LEFT JOIN Users u ON o.user_id = u.id;
-- Показываются все заказы а именно номер, время, имя клиента и статус выдан, готовится или создан

SELECT o.Number_orders, u.Name AS client_name, p.Name AS product_name, oi.quantity, (p.price * oi.quantity) AS line_total
FROM orders o
LEFT JOIN Users u ON o.user_id = u.id
JOIN order_items oi ON o.id = oi.order_id
JOIN Products p ON oi.product_id = p.id;
-- Выводится таблица кто из клиентов, что именно купил, в каком количестве и на какую сумму

SELECT p.Name, SUM(oi.quantity) AS total_sold
FROM order_items oi
JOIN Products p ON oi.product_id = p.id
GROUP BY p.Name;
-- Считается, сколько всего штук каждого напитка и десерта купили за всё время

SELECT u.Name, COUNT(o.id) AS orders_count
FROM Users u
JOIN orders o ON u.id = o.user_id
GROUP BY u.Name
HAVING COUNT(o.id) >= 2;
-- Показываются постоянные клиенты, которые сделали 2 и более заказов

SELECT Name, price
FROM Products
WHERE Name LIKE '%пирог%' OR Name LIKE '%десерт%' OR Name LIKE '%брауни%'
ORDER BY price DESC, Name ASC;
-- Ищутся только десерты и выпечка по слову в названии и сортируются от самых дорогих к дешёвым.

WITH OrderSums AS (
    SELECT oi.order_id, SUM(p.price * oi.quantity) AS total_sum
    FROM order_items oi
    JOIN Products p ON oi.product_id = p.id
    GROUP BY oi.order_id
)
SELECT o.Number_orders, os.total_sum
FROM orders o
JOIN OrderSums os ON o.id = os.order_id
WHERE os.total_sum > (SELECT AVG(total_sum) FROM OrderSums);
-- Сначала считается сумма каждого заказа, а потом выводятся те чеки, которые вышли дороже среднего по кофейне

SELECT Number_orders, status, order_date
FROM orders
WHERE user_id IS NULL;
-- Выводятся заказы, которые оформили обычные прохожие без регистрации где вместо клиента стоит NULL

SELECT status, COUNT(*) AS count_by_status
FROM orders
GROUP BY status;
-- Показывается сводка сколько сейчас заказов в каждом статусе сколько выдано, сколько готовится

DROP VIEW IF EXISTS v_active_orders;
CREATE VIEW v_active_orders AS
SELECT Number_orders, status, order_date
FROM orders
WHERE status IN ('Создан', 'Готовится');
-- Создаётся удобная вкладка для бариста здесь видны только те заказы, которые прямо сейчас нужно сделать

DROP VIEW IF EXISTS v_menu_catalog;
CREATE VIEW v_menu_catalog AS
SELECT Name, price
FROM Products
WHERE price <= 350.00;
-- Создаётся вкладка с недорогим меню показываются все позиции дешевле 350 рублей

DROP VIEW IF EXISTS v_client_contacts;
CREATE VIEW v_client_contacts AS
SELECT Name, Phone
FROM Users
WHERE email IS NOT NULL;
-- Создаётся вкладка со списком клиентов, которые оставили свою электронную почту

DROP VIEW IF EXISTS v_pretty_receipts;
CREATE VIEW v_pretty_receipts AS
SELECT
    o.Number_orders AS "Номер заказа",
    COALESCE(u.Name, 'Гость без карты') AS "Клиент",
    TO_CHAR(o.order_date, 'DD.MM.YYYY HH24:MI') AS "Дата и время",
    ROUND(SUM(p.price * oi.quantity), 0) || ' руб.' AS "Итого"
FROM orders o
LEFT JOIN Users u ON o.user_id = u.id
JOIN order_items oi ON o.id = oi.order_id
JOIN Products p ON oi.product_id = p.id
GROUP BY o.Number_orders, u.Name, o.order_date;
-- Создаётся красивый чек для печати дата переведена в привычный формат, 
-- сумма округлена, а вместо пустого клиента написано Гость без карты

EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'Создан';
-- Смотрим, как база ищет заказы со статусом Создан до создания индекса а именно проверяет всю таблицу подряд

DROP INDEX IF EXISTS idx_orders_status;
CREATE INDEX idx_orders_status ON orders(status);
-- Добавляем индекс на колонку со статусом, чтобы база быстрее находила нужные заказы

EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'Создан';
-- Проверяем поиск после создания индекса

SELECT * FROM orders WHERE status = 'Создан';
-- Перед изменением проверяем через SELECT, какие именно заказы сейчас висят в статусе Создан

UPDATE orders
SET status = 'Отменен'
WHERE status = 'Создан';
-- Переводим эти найденные заказы в статус Отменен

SELECT * FROM orders WHERE status = 'Отменен';
-- Перед удалением проверяем через SELECT все отменённые заказы, чтобы случайно не удалить лишнее

DELETE FROM orders
WHERE status = 'Отменен';
-- Далее удаляем все отменённые заказы из базы их состав из order_items удалится сам

