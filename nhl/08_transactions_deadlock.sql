-- Взаимная блокировка (deadlock) трёх транзакций.
-- Запускать вручную в трёх разных сессиях psql: команды каждой сессии помечены.

CREATE TABLE bank (
    id      int PRIMARY KEY,
    owner   varchar(100),
    balance numeric(10, 2)
);

INSERT INTO bank (id, owner, balance) VALUES
    (1, 'Andrew', 500000),
    (2, 'Masha',  10000),
    (3, 'Sasha',  10000);

SHOW deadlock_timeout;   -- по умолчанию 1s

-- Шаг 1. Каждая сессия блокирует «свою» строку
-- [сессия 1]
--   BEGIN;
--   UPDATE bank SET balance = balance - 100 WHERE id = 1;
-- [сессия 2]
--   BEGIN;
--   UPDATE bank SET balance = balance - 100 WHERE id = 2;
-- [сессия 3]
--   BEGIN;
--   UPDATE bank SET balance = balance - 100 WHERE id = 3;

-- Шаг 2. Каждая сессия пытается изменить строку соседа — образуется цикл ожидания
-- [сессия 1]
--   UPDATE bank SET balance = balance + 100 WHERE id = 2;   -- ждёт сессию 2
-- [сессия 2]
--   UPDATE bank SET balance = balance + 100 WHERE id = 3;   -- ждёт сессию 3
-- [сессия 3]
--   UPDATE bank SET balance = balance + 100 WHERE id = 1;   -- замыкает цикл

-- Через deadlock_timeout PostgreSQL находит цикл и прерывает одну из транзакций:
--   ERROR: deadlock detected (SQLSTATE 40P01)
-- Остальные продолжают работу; в конце во всех сессиях:
--   ROLLBACK;
