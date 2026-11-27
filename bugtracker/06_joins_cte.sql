-- Часть 3. Виды JOIN, CTE, EXISTS, оконные функции.

-- 3-1. Все виды соединений на двух выборках:
-- слева — сотрудники бухгалтерии, справа — исполнители новых задач.

-- FULL JOIN
WITH put_left AS (
    SELECT * FROM users WHERE host = 'Бухгалтерия'
),
put_right AS (
    SELECT * FROM users
    WHERE id IN (SELECT solved_by FROM tasks WHERE status = 'Новая')
)
SELECT a.*, b.email
FROM put_left a
FULL JOIN put_right b ON a.id = b.id;

-- INNER JOIN — только пересечение
WITH put_left AS (
    SELECT * FROM users WHERE host = 'Бухгалтерия'
),
put_right AS (
    SELECT * FROM users
    WHERE id IN (SELECT solved_by FROM tasks WHERE status = 'Новая')
)
SELECT a.*, b.email
FROM put_left a
INNER JOIN put_right b ON a.id = b.id;

-- LEFT JOIN с исключением — только левая часть без пары
WITH put_left AS (
    SELECT * FROM users WHERE host = 'Бухгалтерия'
),
put_right AS (
    SELECT * FROM users
    WHERE id IN (SELECT solved_by FROM tasks WHERE status = 'Новая')
)
SELECT a.*, b.email
FROM put_left a
LEFT JOIN put_right b ON a.id = b.id
WHERE b.id IS NULL;

-- RIGHT JOIN с исключением — только правая часть без пары
WITH put_left AS (
    SELECT * FROM users WHERE host = 'Бухгалтерия'
),
put_right AS (
    SELECT * FROM users
    WHERE id IN (SELECT solved_by FROM tasks WHERE status = 'Новая')
)
SELECT a.*, b.email
FROM put_left a
RIGHT JOIN put_right b ON a.id = b.id
WHERE a.id IS NULL;

-- FULL JOIN с исключением — симметрическая разность
WITH put_left AS (
    SELECT * FROM users WHERE host = 'Бухгалтерия'
),
put_right AS (
    SELECT * FROM users
    WHERE id IN (SELECT solved_by FROM tasks WHERE status = 'Новая')
)
SELECT a.*, b.email
FROM put_left a
FULL JOIN put_right b ON a.id = b.id
WHERE a.id IS NULL OR b.id IS NULL;


-- 3-2. Задачи с максимальным приоритетом у каждого автора: три способа
-- Self-join (anti-join)
SELECT my_out.id AS "идентификатор задачи", my_out.titel AS "название задачи"
FROM tasks AS my_out
LEFT JOIN tasks AS my_in
       ON my_in.created_by = my_out.created_by
      AND my_in.priority > my_out.priority
WHERE my_in.id IS NULL;

-- NOT EXISTS
SELECT my_out.id AS "идентификатор задачи", my_out.titel AS "название задачи"
FROM tasks AS my_out
WHERE NOT EXISTS (
    SELECT 1
    FROM tasks my_in
    WHERE my_in.created_by = my_out.created_by
      AND my_in.priority > my_out.priority
);

-- Коррелированный подзапрос с MAX
SELECT primer_out.id AS "идентификатор задачи", primer_out.titel AS "название задачи"
FROM tasks AS primer_out
WHERE primer_out.priority = (
    SELECT max(primer_in.priority)
    FROM tasks AS primer_in
    WHERE primer_in.created_by = primer_out.created_by
);


-- 3-3. Авторы задач за 2024 год: IN, EXISTS, JOIN
SELECT id, name
FROM users
WHERE id IN (
    SELECT DISTINCT created_by FROM tasks
    WHERE create_date >= '2024-01-01' AND create_date < '2025-01-01'
)
ORDER BY name;

SELECT id, name
FROM users
WHERE EXISTS (
    SELECT 1 FROM tasks
    WHERE tasks.created_by = users.id
      AND tasks.create_date >= '2024-01-01'
      AND tasks.create_date < '2025-01-01'
)
ORDER BY name;

SELECT DISTINCT users.id, users.name
FROM users
INNER JOIN tasks ON users.id = tasks.created_by
WHERE tasks.create_date >= '2024-01-01'
  AND tasks.create_date < '2025-01-01'
ORDER BY users.name;


-- 3-4. CROSS JOIN — декартово произведение
SELECT p.name AS project_name, t.description AS task_description
FROM tasks AS t
CROSS JOIN projects AS p;


-- 3-5. Статистика по авторам с оконными функциями, STRING_AGG и FILTER
WITH task_week AS (
    SELECT DISTINCT
        created_by,
        count(*) AS quantity,
        sum(count(*))         OVER () AS total,
        max(count(*))         OVER () AS max_quantity,
        min(count(*))         OVER () AS min_quantity,
        min(min(create_date)) OVER () AS oldest,
        max(max(create_date)) OVER () AS newest
    FROM tasks
    WHERE create_date >= '2023-01-01'
      AND create_date <= '2025-12-31'
    GROUP BY created_by, create_date
),
user_list AS (
    SELECT id, name FROM users
)
SELECT
    max(task_week.total)  AS "всего задач",
    max(task_week.oldest) AS "первая",
    max(task_week.newest) AS "последняя",
    string_agg(user_list.name, ', ' ORDER BY user_list.name)
        FILTER (WHERE task_week.quantity = task_week.max_quantity) AS "больше всего задач",
    max(task_week.max_quantity)
        FILTER (WHERE task_week.quantity = task_week.max_quantity) AS "кол-во (макс)",
    string_agg(user_list.name, ', ' ORDER BY user_list.name)
        FILTER (WHERE task_week.quantity = task_week.min_quantity) AS "меньше всего задач",
    min(task_week.min_quantity)
        FILTER (WHERE task_week.quantity = task_week.min_quantity) AS "кол-во (мин)"
FROM task_week
JOIN user_list ON task_week.created_by = user_list.id;
