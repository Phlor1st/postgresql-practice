-- Часть 2. Агрегаты, GROUP BY / HAVING, CASE, FILTER, коррелированные подзапросы, VIEW.

-- 2-1. Для каждого исполнителя: три задачи с наименьшим и три с наибольшим приоритетом
WITH count_tasks AS (
    SELECT
        tasks.id AS task_id,
        tasks.titel,
        tasks.priority,
        tasks.solved_by,
        (SELECT count(*) FROM tasks t_less
          WHERE t_less.solved_by = tasks.solved_by
            AND t_less.priority < tasks.priority) AS count_less,
        (SELECT count(*) FROM tasks t_more
          WHERE t_more.solved_by = tasks.solved_by
            AND t_more.priority > tasks.priority) AS count_more
    FROM tasks
    WHERE tasks.solved_by IS NOT NULL
),
selected_task AS (
    SELECT
        task_id, titel, priority, solved_by,
        CASE
            WHEN count_less < 3 AND count_more < 3 THEN 'top3_and_low3'
            WHEN count_less < 3 THEN 'top3'
            ELSE 'low3'
        END AS task_group
    FROM count_tasks
    WHERE count_less < 3 OR count_more < 3
)
SELECT users.id, users.name, s.task_id, s.titel, s.priority, s.task_group
FROM selected_task s
JOIN users ON s.solved_by = users.id
ORDER BY users.id, s.priority;


-- 2-2. Число задач по автору, месяцу и году одной строкой «C-M-Y-ID»
SELECT
    concat_ws('-', count(*),
              extract(MONTH FROM create_date),
              extract(YEAR FROM create_date),
              created_by) AS "C-M-Y-ID"
FROM tasks
GROUP BY extract(MONTH FROM create_date), extract(YEAR FROM create_date), created_by
ORDER BY created_by, extract(YEAR FROM create_date), extract(MONTH FROM create_date);


-- 2-3. Недоработка («-») и переработка («+») по каждому исполнителю
-- Вариант с FILTER
SELECT
    solved_by AS id_executor,
    COALESCE(SUM(need_hours - spent_hours) FILTER (WHERE need_hours > spent_hours), INTERVAL '0') AS "-",
    COALESCE(SUM(spent_hours - need_hours) FILTER (WHERE spent_hours > need_hours), INTERVAL '0') AS "+"
FROM tasks
WHERE solved_by IS NOT NULL
GROUP BY solved_by
ORDER BY solved_by;

-- Вариант без CASE: max(x, 0) через GREATEST
SELECT
    solved_by AS id_executor,
    SUM(greatest(need_hours - spent_hours, INTERVAL '0')) AS "-",
    SUM(greatest(spent_hours - need_hours, INTERVAL '0')) AS "+"
FROM tasks
WHERE solved_by IS NOT NULL
GROUP BY solved_by
ORDER BY solved_by;


-- 2-4. Уникальные пары «автор — исполнитель» без учёта порядка
SELECT DISTINCT
    CASE WHEN u1.login <= u2.login THEN u1.login ELSE u2.login END AS login1,
    CASE WHEN u1.login <= u2.login THEN u2.login ELSE u1.login END AS login2
FROM tasks
JOIN users u1 ON tasks.created_by = u1.id
JOIN users u2 ON tasks.solved_by = u2.id
WHERE tasks.solved_by IS NOT NULL
  AND u1.id <> u2.id
ORDER BY login1, login2;


-- 2-5. Самый длинный логин
SELECT login, length(login)
FROM users
WHERE length(login) = (SELECT max(length(login)) FROM users);


-- 2-6. Сколько байт добавляет дополнение логина пробелами до 100 символов
SELECT
    login,
    rpad(login, 100, ' ') AS as_char,
    length(rpad(login, 100, ' ')::bytea) - length(login::bytea) AS delta_bytes
FROM users;


-- 2-7. Задачи с максимальным и минимальным приоритетом у каждого исполнителя
WITH max_priority AS (
    SELECT solved_by, max(priority) AS max_priority
    FROM tasks WHERE solved_by IS NOT NULL GROUP BY solved_by
),
min_priority AS (
    SELECT solved_by, min(priority) AS min_priority
    FROM tasks WHERE solved_by IS NOT NULL GROUP BY solved_by
),
max_tasks AS (
    SELECT t.solved_by, t.id AS task_id, t.titel, t.priority
    FROM tasks t
    JOIN max_priority mp ON mp.solved_by = t.solved_by AND mp.max_priority = t.priority
),
min_tasks AS (
    SELECT t.solved_by, t.id AS task_id, t.titel, t.priority
    FROM tasks t
    JOIN min_priority mn ON mn.solved_by = t.solved_by AND mn.min_priority = t.priority
)
SELECT
    u.id AS user_id, u.name,
    mt.task_id AS task_id_max, mt.titel AS titel_max, mt.priority AS max_priority,
    nt.task_id AS task_id_min, nt.titel AS titel_min, nt.priority AS min_priority
FROM users u
JOIN max_tasks mt ON mt.solved_by = u.id
JOIN min_tasks nt ON nt.solved_by = u.id
ORDER BY u.name;


-- 2-8. Исполнители, у которых суммарная оценка задач выше средней по незакрытым задачам
SELECT solved_by, SUM(need_hours)
FROM tasks
WHERE solved_by IS NOT NULL
GROUP BY solved_by
HAVING SUM(need_hours) > (
    SELECT avg(need_hours) FROM tasks WHERE status <> 'Закрыта'
)
ORDER BY solved_by;


-- 2-9. Представление со сводной статистикой по каждому пользователю
CREATE OR REPLACE VIEW users_info_view AS
SELECT
    users.login,
    count(tasks.id) AS "Всего задач",
    count(*) FILTER (WHERE tasks.status = 'Закрыта' AND tasks.spent_hours <= tasks.need_hours) AS "В срок",
    count(*) FILTER (WHERE tasks.status = 'Закрыта' AND tasks.spent_hours >  tasks.need_hours) AS "Задержано",
    count(*) FILTER (WHERE tasks.status = 'Новая')       AS "Новая",
    count(*) FILTER (WHERE tasks.status = 'Выполняется') AS "Выполняется",
    count(*) FILTER (WHERE tasks.status = 'Закрыта')     AS "Закрыта",
    count(*) FILTER (WHERE tasks.status = 'Переоткрыта') AS "Переоткрыта",
    COALESCE(SUM(tasks.spent_hours), INTERVAL '0') AS "Суммарно потрачено",
    COALESCE(max(h.plus),  INTERVAL '0') AS "Недоработка",
    COALESCE(max(h.minus), INTERVAL '0') AS "Переработка",
    count(DISTINCT tasks.project_id) AS "Проектов",
    min(tasks.create_date) AS "Первая задача",
    max(tasks.create_date) AS "Последняя задача"
FROM users
LEFT JOIN tasks ON users.id = tasks.solved_by
LEFT JOIN (
    SELECT
        solved_by,
        SUM(CASE WHEN need_hours > spent_hours THEN need_hours - spent_hours ELSE INTERVAL '0' END) AS plus,
        SUM(CASE WHEN spent_hours > need_hours THEN spent_hours - need_hours ELSE INTERVAL '0' END) AS minus
    FROM tasks
    WHERE solved_by IS NOT NULL
    GROUP BY solved_by
) h ON users.id = h.solved_by
GROUP BY users.id, users.login
ORDER BY users.login;

SELECT * FROM users_info_view;


-- 2-10. Суммарно потраченное время: три способа
-- LEFT JOIN + GROUP BY
SELECT users.login, COALESCE(SUM(tasks.spent_hours), INTERVAL '0') AS "Потрачено всего"
FROM users
LEFT JOIN tasks ON users.id = tasks.solved_by
GROUP BY users.id, users.login
ORDER BY users.login;

-- Подзапрос в FROM
SELECT users.login, COALESCE(t.total_spent, INTERVAL '0') AS "Потрачено всего"
FROM users
LEFT JOIN (
    SELECT solved_by, SUM(spent_hours) AS total_spent
    FROM tasks
    WHERE solved_by IS NOT NULL
    GROUP BY solved_by
) t ON users.id = t.solved_by
ORDER BY users.login;

-- Коррелированный подзапрос в SELECT
SELECT
    users.login,
    (SELECT COALESCE(SUM(tasks.spent_hours), INTERVAL '0')
       FROM tasks
      WHERE tasks.solved_by = users.id) AS "Потрачено всего"
FROM users
ORDER BY users.login;
