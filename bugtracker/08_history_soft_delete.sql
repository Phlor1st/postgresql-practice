-- История изменений задач, откат правок и «мягкое» удаление.
-- Триггер на INSERT/UPDATE/DELETE, функции и процедуры на PL/pgSQL.

ALTER TABLE tasks
    ADD COLUMN IF NOT EXISTS is_deleted boolean NOT NULL DEFAULT false;

CREATE TABLE IF NOT EXISTS tasks_history (
    hist_id     serial PRIMARY KEY,
    task_id     int NOT NULL,
    operations  char(1) NOT NULL CHECK (operations IN ('I', 'U', 'D')),
    project_id  int,
    titel       varchar(100),
    priority    int,
    description text,
    status      task_status,
    create_date date,
    need_hours  interval,
    spent_hours interval,
    created_by  int,
    solved_by   int,
    is_deleted  boolean
);


-- Триггер: при вставке пишем новую версию строки, при изменении и удалении — старую
CREATE OR REPLACE FUNCTION trg_tasks_history() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF tg_op = 'INSERT' THEN
        INSERT INTO tasks_history(task_id, operations, project_id, titel, priority,
                                  description, status, create_date,
                                  need_hours, spent_hours, created_by, solved_by, is_deleted)
        VALUES (new.id, 'I', new.project_id, new.titel, new.priority,
                new.description, new.status, new.create_date,
                new.need_hours, new.spent_hours, new.created_by, new.solved_by, new.is_deleted);
        RETURN new;

    ELSIF tg_op = 'UPDATE' THEN
        INSERT INTO tasks_history(task_id, operations, project_id, titel, priority,
                                  description, status, create_date,
                                  need_hours, spent_hours, created_by, solved_by, is_deleted)
        VALUES (old.id, 'U', old.project_id, old.titel, old.priority,
                old.description, old.status, old.create_date,
                old.need_hours, old.spent_hours, old.created_by, old.solved_by, old.is_deleted);
        RETURN new;

    ELSIF tg_op = 'DELETE' THEN
        INSERT INTO tasks_history(task_id, operations, project_id, titel, priority,
                                  description, status, create_date,
                                  need_hours, spent_hours, created_by, solved_by, is_deleted)
        VALUES (old.id, 'D', old.project_id, old.titel, old.priority,
                old.description, old.status, old.create_date,
                old.need_hours, old.spent_hours, old.created_by, old.solved_by, old.is_deleted);
        RETURN old;
    END IF;
END;
$$;

CREATE TRIGGER tasks_history_trigger
BEFORE INSERT OR UPDATE OR DELETE ON tasks
FOR EACH ROW EXECUTE FUNCTION trg_tasks_history();


-- История конкретной задачи
CREATE OR REPLACE FUNCTION show_history(param_task_id int)
RETURNS TABLE(hist_id int, operations char, titel varchar,
              status task_status, priority int, is_deleted boolean)
LANGUAGE sql AS $$
    SELECT hist_id, operations, titel, status, priority, is_deleted
    FROM tasks_history
    WHERE task_id = param_task_id
    ORDER BY hist_id;
$$;


-- Откат задачи к последней сохранённой версии
CREATE OR REPLACE PROCEDURE rollback_task(param_task_id int)
LANGUAGE plpgsql AS $$
DECLARE
    var_project_id  int;
    var_titel       varchar(100);
    var_priority    int;
    var_description text;
    var_status      task_status;
    var_need_hours  interval;
    var_spent_hours interval;
    var_solved_by   int;
    var_is_deleted  boolean;
BEGIN
    SELECT project_id, titel, priority, description, status,
           need_hours, spent_hours, solved_by, is_deleted
    INTO   var_project_id, var_titel, var_priority, var_description, var_status,
           var_need_hours, var_spent_hours, var_solved_by, var_is_deleted
    FROM tasks_history
    WHERE task_id = param_task_id
      AND operations = 'U'
    ORDER BY hist_id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'нет предыдущей редакции для задачи id=%', param_task_id;
    END IF;

    UPDATE tasks
       SET project_id  = var_project_id,
           titel       = var_titel,
           priority    = var_priority,
           description = var_description,
           status      = var_status,
           need_hours  = var_need_hours,
           spent_hours = var_spent_hours,
           solved_by   = var_solved_by,
           is_deleted  = var_is_deleted
     WHERE id = param_task_id;
END;
$$;


-- Мягкое удаление, просмотр удалённых и восстановление
CREATE OR REPLACE PROCEDURE delete_task(param_task_id int)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE tasks SET is_deleted = true
    WHERE id = param_task_id AND is_deleted = false;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'задача id=% не найдена или уже удалена', param_task_id;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION show_deleted()
RETURNS TABLE(id int, titel varchar, status task_status)
LANGUAGE sql AS $$
    SELECT id, titel, status FROM tasks WHERE is_deleted = true;
$$;

CREATE OR REPLACE PROCEDURE restore_task(param_task_id int)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE tasks SET is_deleted = false
    WHERE id = param_task_id AND is_deleted = true;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'задача id=% не найдена или не была удалена', param_task_id;
    END IF;
END;
$$;


-- Демонстрация (задача с id = 5)
UPDATE tasks SET status = 'Выполняется' WHERE id = 5;
SELECT * FROM show_history(5);

CALL rollback_task(5);
SELECT id, titel, status FROM tasks WHERE id = 5;

CALL delete_task(5);
SELECT * FROM show_deleted();

CALL restore_task(5);
SELECT id, titel, status, is_deleted FROM tasks WHERE id = 5;
