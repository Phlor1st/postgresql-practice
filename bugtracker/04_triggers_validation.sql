-- Триггеры проверки данных при вставке задач (PL/pgSQL).

-- Дата задачи должна попадать в период проекта
CREATE OR REPLACE FUNCTION check_task_date() RETURNS trigger AS $$
BEGIN
    PERFORM 1 FROM projects
    WHERE id = NEW.project_id
      AND NEW.create_date >= COALESCE(start_date, '1900-01-01'::date)
      AND NEW.create_date <= COALESCE(end_date, '2999-12-31'::date);

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Проект с id = % не найден или дата задачи (%) вне периода проекта',
            NEW.project_id, NEW.create_date;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tasks_before_insert
    BEFORE INSERT ON tasks
    FOR EACH ROW
    EXECUTE FUNCTION check_task_date();


-- У задачи обязательно должен быть автор
CREATE OR REPLACE FUNCTION check_creator_exist() RETURNS trigger AS $$
BEGIN
    IF NEW.created_by IS NULL THEN
        RAISE EXCEPTION 'created_by не может быть NULL';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tasks_before_insert_check_null
    BEFORE INSERT ON tasks
    FOR EACH ROW
    EXECUTE FUNCTION check_creator_exist();
