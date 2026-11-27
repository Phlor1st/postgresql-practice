-- Часть 1. SELECT, WHERE, IN, LIKE, подзапросы, работа со строками.

-- Все пользователи и проекты
SELECT * FROM users;

SELECT id, name, description, start_date, end_date
FROM projects;

-- Псевдонимы столбцов
SELECT name AS employee, host AS department
FROM users;

-- Задачи с высоким приоритетом
SELECT *
FROM tasks
WHERE priority > 50;

-- Пользователи, которые решали задачи (неявное соединение)
SELECT DISTINCT users.id, users.name, users.login, users.email, users.host
FROM users, tasks
WHERE tasks.solved_by = users.id;

-- Пользователи, которые создавали задачи (подзапрос с IN)
SELECT users.id, users.name, users.login, users.email, users.host
FROM users
WHERE users.id IN (
    SELECT DISTINCT created_by
    FROM tasks
    WHERE created_by IS NOT NULL
);

-- Задачи, созданные не Петровой и решённые Ивановой, Макенроем или Беркутом
SELECT *
FROM tasks
WHERE created_by NOT IN (
        SELECT id FROM users WHERE name LIKE 'Петорв%'
    )
  AND solved_by IN (
        SELECT id FROM users
        WHERE name LIKE 'Иванова%' OR name LIKE 'Макенрой%' OR name LIKE 'Беркут%'
    );

-- Задачи Касаткина за первые три дня 2024 года
SELECT *
FROM tasks
WHERE solved_by IN (SELECT id FROM users WHERE name LIKE 'Касаткин%')
  AND create_date >= '2024-01-01'::date
  AND create_date <= '2024-01-03'::date;

-- Задачи Петровой, созданные сотрудниками трёх отделов
SELECT *
FROM tasks
WHERE solved_by IN (SELECT id FROM users WHERE name LIKE 'Петорв%')
  AND created_by IN (
        SELECT id FROM users
        WHERE host IN ('Администрация', 'Бухгалтерия', 'Производство')
    );

-- Задачи без исполнителя и назначение исполнителя
SELECT * FROM tasks WHERE solved_by IS NULL;

UPDATE tasks SET solved_by = 2 WHERE solved_by IS NULL;

-- Копия таблицы
CREATE TABLE tasks_2 AS
SELECT * FROM tasks;

-- Поиск по позиции символов: фамилия на «а» или имя, оканчивающееся на «а»
SELECT *, position('а ' IN name), position('а' IN reverse(name))
FROM users
WHERE position('а ' IN name) > 0
   OR position('а' IN reverse(name)) = 1;

-- Логин начинается с «p» или содержит «r»
SELECT *, position('p' IN login), position('r' IN login)
FROM users
WHERE position('p' IN login) = 1
   OR position('r' IN login) > 0;
