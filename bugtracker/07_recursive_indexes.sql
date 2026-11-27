-- Рекурсивные CTE, индексы и EXPLAIN ANALYZE.

-- Месяцы, в которые начался или закончился хотя бы один проект
CREATE INDEX IF NOT EXISTS idx_proj_start ON projects (start_date);
CREATE INDEX IF NOT EXISTS idx_proj_end   ON projects (end_date);

EXPLAIN ANALYZE
WITH RECURSIVE month_range AS (
    SELECT
        date_trunc('month', min(start_date))::date AS m,
        date_trunc('month', max(COALESCE(end_date, start_date)))::date AS max_m
    FROM projects

    UNION ALL

    SELECT (m + INTERVAL '1 month')::date, max_m
    FROM month_range
    WHERE m < max_m
)
SELECT m AS "Месяц"
FROM month_range
WHERE EXISTS (
        SELECT 1 FROM projects
        WHERE start_date >= m AND start_date < m + INTERVAL '1 month'
      )
   OR EXISTS (
        SELECT 1 FROM projects
        WHERE end_date >= m AND end_date < m + INTERVAL '1 month'
      )
ORDER BY m;


-- Дни, в которые создавались задачи: «скачок» по индексу (loose index scan)
-- вместо полного чтения таблицы. Каждый шаг рекурсии берёт следующую дату через LIMIT 1.
CREATE INDEX IF NOT EXISTS idx_tasks_create_date ON tasks (create_date);

WITH RECURSIVE day_with_task AS (
    SELECT (
        SELECT create_date FROM tasks
        WHERE create_date > DATE '2024-01-01'
          AND create_date < DATE '2025-02-01'
        ORDER BY create_date
        LIMIT 1
    ) AS dat

    UNION ALL

    SELECT (
        SELECT create_date FROM tasks
        WHERE create_date > day_with_task.dat
          AND create_date < DATE '2025-02-01'
        ORDER BY create_date
        LIMIT 1
    )
    FROM day_with_task
    WHERE day_with_task.dat IS NOT NULL
)
SELECT dat
FROM day_with_task
WHERE dat IS NOT NULL
ORDER BY dat;

-- То же самое через DISTINCT — для сравнения планов
SELECT DISTINCT create_date
FROM tasks
WHERE create_date >= DATE '2024-01-01'
  AND create_date <  DATE '2025-02-01'
ORDER BY create_date;
