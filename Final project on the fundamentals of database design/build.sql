DROP VIEW IF EXISTS v_order_receipt_form, v_top_drinks, v_active_orders, v_menu_catalog CASCADE;
DROP TABLE IF EXISTS order_items, orders, drinks_backup, drinks, guests CASCADE;

CREATE TABLE guests (
    guest_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    bonus_points INT NOT NULL DEFAULT 50 CHECK (bonus_points >= 0),
    birth_date DATE
);

CREATE TABLE drinks (
    drink_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(100) NOT NULL UNIQUE,
    category VARCHAR(50) NOT NULL CHECK (category IN ('Кофе', 'Чай', 'Десерт')),
    volume_ml INT CHECK (volume_ml > 0 OR volume_ml IS NULL),
    price NUMERIC(10, 2) NOT NULL CHECK (price > 0)
);

CREATE TABLE orders (
    order_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    guest_id BIGINT REFERENCES guests(guest_id) ON DELETE SET NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL DEFAULT 'Готовится' CHECK (status IN ('Готовится', 'Выдан', 'Отменён')),
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('Карта', 'Наличные', 'СБП'))
);

CREATE TABLE order_items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    drink_id BIGINT NOT NULL REFERENCES drinks(drink_id) ON DELETE RESTRICT,
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    price_at_sale NUMERIC(10, 2) NOT NULL CHECK (price_at_sale > 0)
);

INSERT INTO guests (full_name, phone, bonus_points, birth_date) VALUES
('Алина Соколова', '+79991112233', 150, '1998-05-14'),
('Максим Орлов', '+79992223344', 320, '1995-11-02'),
('Дарья Волкова', '+79993334455', 50, NULL),
('Артём Морозов', '+79994445566', 0, '2001-03-22'),
('Елена Новикова', '+79995556677', 410, '1990-08-19');

INSERT INTO drinks (title, category, volume_ml, price) VALUES
('Капучино', 'Кофе', 300, 240.00),
('Латте карамель', 'Кофе', 400, 310.00),
('Флэт Уайт', 'Кофе', 250, 260.00),
('Американо', 'Кофе', 250, 180.00),
('Матча латте', 'Чай', 300, 290.00),
('Круассан', 'Десерт', NULL, 250.00),
('Чизкейк', 'Десерт', NULL, 340.00);

INSERT INTO orders (guest_id, created_at, status, payment_method) VALUES
(1, '2026-12-01 08:30:00', 'Выдан', 'Карта'),
(2, '2026-12-01 09:15:00', 'Выдан', 'СБП'),
(NULL, '2026-12-01 10:05:00', 'Выдан', 'Наличные'),
(3, '2026-12-01 11:20:00', 'Выдан', 'Карта'),
(4, '2026-12-01 12:45:00', 'Отменён', 'Карта'),
(1, '2026-12-02 08:40:00', 'Выдан', 'СБП'),
(5, '2026-12-02 10:10:00', 'Выдан', 'Карта'),
(2, '2026-12-02 13:00:00', 'Выдан', 'Карта'),
(1, '2026-12-02 15:30:00', 'Выдан', 'Наличные'),
(NULL, '2026-12-03 09:00:00', 'Выдан', 'СБП'),
(1, '2026-12-03 11:15:00', 'Выдан', 'Карта'),
(3, '2026-12-03 14:20:00', 'Выдан', 'СБП'),
(5, '2026-12-04 08:50:00', 'Выдан', 'Карта'),
(2, '2026-12-04 12:10:00', 'Выдан', 'СБП'),
(4, '2026-12-05 10:00:00', 'Готовится', 'Карта');

INSERT INTO order_items (order_id, drink_id, quantity, price_at_sale) VALUES
(1, 1, 1, 240.00), (1, 6, 1, 250.00),
(2, 2, 2, 310.00),
(3, 4, 1, 180.00),
(4, 3, 1, 260.00), (4, 7, 1, 340.00),
(5, 3, 1, 260.00),
(6, 1, 1, 240.00),
(7, 5, 1, 290.00), (7, 6, 2, 250.00),
(8, 3, 2, 260.00),
(9, 1, 1, 240.00),
(10, 1, 1, 240.00),
(11, 2, 1, 310.00),
(12, 5, 1, 290.00),
(13, 1, 2, 240.00),
(14, 7, 1, 340.00),
(15, 3, 1, 260.00);

CREATE TABLE drinks_backup (LIKE drinks INCLUDING ALL);
INSERT INTO drinks_backup SELECT * FROM drinks;

CREATE VIEW v_menu_catalog AS
SELECT drink_id, title, category, COALESCE(volume_ml::TEXT || ' мл', 'шт.') AS portion, price FROM drinks;

CREATE VIEW v_active_orders AS
SELECT o.order_id, TO_CHAR(o.created_at, 'HH24:MI') AS order_time, d.title, oi.quantity
FROM orders o JOIN order_items oi ON o.order_id = oi.order_id JOIN drinks d ON oi.drink_id = d.drink_id
WHERE o.status = 'Готовится';

CREATE VIEW v_top_drinks AS
SELECT d.title, SUM(oi.quantity) AS total_sold
FROM drinks d JOIN order_items oi ON d.drink_id = oi.drink_id
GROUP BY d.title ORDER BY total_sold DESC;

CREATE VIEW v_order_receipt_form AS
SELECT
    o.order_id AS "Номер чека",
    COALESCE(g.full_name, 'Без карты') AS "Клиент",
    TO_CHAR(o.created_at, 'DD.MM.YYYY HH24:MI') AS "Дата",
    ROUND(SUM(oi.quantity * oi.price_at_sale), 2) || ' руб.' AS "Итого"
FROM orders o
LEFT JOIN guests g ON o.guest_id = g.guest_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, g.full_name, o.created_at;

CREATE INDEX idx_orders_status_date ON orders(status, created_at);
