DROP VIEW IF EXISTS v_daily_revenue;
DROP VIEW IF EXISTS v_open_orders;
DROP VIEW IF EXISTS v_menu;
DROP VIEW IF EXISTS v_public_clients;

DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS drinks CASCADE;
DROP TABLE IF EXISTS clients CASCADE;

CREATE TABLE clients (
    client_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   TEXT    NOT NULL,
    phone       TEXT    NOT NULL UNIQUE,
    bonus_card  TEXT    UNIQUE,
    created_at  DATE    NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT chk_phone_len CHECK (length(phone) >= 10)
);

CREATE TABLE drinks (
    drink_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       TEXT    NOT NULL UNIQUE,
    price      NUMERIC(10,2) NOT NULL CHECK (price > 0),
    volume_ml  INTEGER NOT NULL CHECK (volume_ml BETWEEN 100 AND 1000)
);

CREATE TABLE orders (
    order_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id   BIGINT,
    drink_id    BIGINT NOT NULL,
    qty         INTEGER NOT NULL CHECK (qty > 0),
    amount      NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
    method      TEXT    NOT NULL CHECK (method IN ('cash','card','bonus')),
    order_date  DATE    NOT NULL DEFAULT CURRENT_DATE,
    status      TEXT    NOT NULL DEFAULT 'open'
                CHECK (status IN ('open','paid','cancelled')),
    paid_at     DATE,
    CONSTRAINT fk_orders_client FOREIGN KEY (client_id)
        REFERENCES clients(client_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_orders_drink FOREIGN KEY (drink_id)
        REFERENCES drinks(drink_id) ON DELETE RESTRICT
);

INSERT INTO clients (full_name, phone, bonus_card) VALUES
('Анна Смирнова',     '79001112233', 'BC-0001'),
('Игорь Петров',      '79002223344', 'BC-0002'),
('Мария Кузнецова',   '79003334455', NULL),
('Дмитрий Волков',    '79004445566', 'BC-0004'),
('Ольга Соколова',    '79005556677', NULL),
('Сергей Морозов',    '79006667788', 'BC-0006'),
('Екатерина Лебедева','79007778899', NULL),
('Павел Новиков',     '79008889900', 'BC-0008');

INSERT INTO drinks (name, price, volume_ml) VALUES
('Эспрессо',       150.00,  40),
('Американо',      180.00, 200),
('Капучино',       250.00, 300),
('Латте',          270.00, 350),
('Флэт уайт',      260.00, 250),
('Раф ванильный',  290.00, 300),
('Какао',          220.00, 300),
('Чай чёрный',     120.00, 400);

INSERT INTO orders (client_id, drink_id, qty, amount, method, order_date, status, paid_at) VALUES
(1,1,2,300.00,'card', '2026-11-01','paid','2026-11-01'),
(2,4,1,270.00,'cash', '2026-11-01','paid','2026-11-01'),
(3,5,1,260.00,'card', '2026-11-02','paid','2026-11-02'),
(1,3,2,500.00,'bonus','2026-11-03','paid','2026-11-03'),
(4,1,1,150.00,'cash', '2026-11-03','paid','2026-11-03'),
(5,7,1,220.00,'cash', '2026-11-05','cancelled',NULL),
(6,2,1,180.00,'card', '2026-11-06','paid','2026-11-06'),
(2,3,1,250.00,'cash', '2026-11-07','paid','2026-11-07'),
(7,5,2,520.00,'card', '2026-11-08','paid','2026-11-08'),
(8,1,3,450.00,'card', '2026-11-10','paid','2026-11-10'),
(3,6,1,290.00,'bonus','2026-11-11','paid','2026-11-11'),
(1,2,1,180.00,'card', '2026-11-12','open', NULL),
(4,3,1,250.00,'cash', '2026-11-13','open', NULL),
(5,4,2,540.00,'card', '2026-11-14','open', NULL),
(6,5,1,260.00,'cash', '2026-11-15','open', NULL);

DROP TABLE IF EXISTS drinks_backup;
CREATE TABLE drinks_backup AS SELECT * FROM drinks;

CREATE OR REPLACE VIEW v_menu AS
SELECT name AS "Напиток",
       ROUND(price, 2) AS "Цена, ₽",
       volume_ml AS "Объём, мл"
FROM drinks;

CREATE OR REPLACE VIEW v_open_orders AS
SELECT o.order_id,
       COALESCE(c.full_name, 'Гость') AS client,
       d.name AS drink,
       o.qty,
       ROUND(o.amount, 2) AS total,
       o.order_date
FROM orders o
LEFT JOIN clients c ON c.client_id = o.client_id
JOIN drinks d ON d.drink_id = o.drink_id
WHERE o.status = 'open';

CREATE OR REPLACE VIEW v_daily_revenue AS
SELECT order_date AS "Дата",
       ROUND(SUM(amount), 2) AS "Выручка, ₽",
       COUNT(*) AS "Чеков"
FROM orders
WHERE paid_at IS NOT NULL
GROUP BY order_date;

CREATE OR REPLACE VIEW v_public_clients AS
SELECT client_id, full_name FROM clients;

CREATE INDEX IF NOT EXISTS ix_orders_client ON orders(client_id);
CREATE INDEX IF NOT EXISTS ix_orders_date ON orders(order_date);
CREATE INDEX IF NOT EXISTS ix_orders_drink ON orders(drink_id);