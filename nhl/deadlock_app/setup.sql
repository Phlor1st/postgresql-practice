-- Таблица для демонстрации взаимной блокировки из приложения (6-1 б).
DROP TABLE IF EXISTS public.deadlock_wallets;

CREATE TABLE public.deadlock_wallets (
    id     int PRIMARY KEY,
    owner  varchar(100) NOT NULL,
    amount numeric(12, 2) NOT NULL
);

INSERT INTO public.deadlock_wallets (id, owner, amount) VALUES
    (1, 'Andrew', 1000.00),
    (2, 'Masha',  1000.00);
