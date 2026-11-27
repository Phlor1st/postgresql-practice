-- Иерархия лиги (лига → конференции → дивизионы → команды) в одной таблице
-- со ссылкой на родителя. Рекурсивные запросы и процедуры работы с деревом.

CREATE TABLE nhl_52 (
    id     int PRIMARY KEY,
    name   varchar(100) NOT NULL,
    parent int REFERENCES nhl_52(id)
);

INSERT INTO nhl_52 (id, name, parent) VALUES
    (1, 'NHL', NULL),
    (2, 'Eastern', 1),
    (3, 'Western', 1),
    (4, 'Atlantic', 2),
    (5, 'Metropolitan', 2),
    (6, 'Central', 3),
    (7, 'Pacific', 3),
    (8,  'Buffalo Sabres', 4),
    (9,  'Tampa Bay Lightning', 4),
    (10, 'Montreal Canadiens', 4),
    (11, 'Carolina Hurricanes', 5),
    (12, 'Pittsburgh Penguins', 5),
    (13, 'Philadelphia Flyers', 5),
    (14, 'Colorado Avalanche', 6),
    (15, 'Dallas Stars', 6),
    (16, 'Minnesota Wild', 6),
    (17, 'Vegas Golden Knights', 7),
    (18, 'Edmonton Oilers', 7),
    (19, 'Anaheim Ducks', 7);


-- Число узлов на каждом уровне дерева
WITH RECURSIVE tree AS (
    SELECT n.id, n.name, n.parent, 1 AS nhl_level
    FROM nhl_52 AS n
    WHERE parent IS NULL

    UNION ALL

    SELECT h.id, h.name, h.parent, t.nhl_level + 1
    FROM nhl_52 AS h
    JOIN tree AS t ON t.id = h.parent
)
SELECT nhl_level, count(*) AS total
FROM tree
GROUP BY nhl_level
ORDER BY nhl_level;


-- Тип узла: папка (есть потомки) или элемент (лист)
ALTER TABLE nhl_52
    ADD COLUMN node_type varchar(10) NOT NULL DEFAULT 'folder'
    CHECK (node_type IN ('folder', 'item'));

UPDATE nhl_52 SET node_type = 'item'
WHERE NOT EXISTS (SELECT 1 FROM nhl_52 child WHERE child.parent = nhl_52.id);


-- Добавить узел в папку
CREATE OR REPLACE PROCEDURE insert_node(param_parent_id int, param_type varchar, param_name varchar)
LANGUAGE plpgsql AS $$
DECLARE
    var_parent_type varchar;
    var_new_id int;
BEGIN
    SELECT node_type INTO var_parent_type FROM nhl_52 WHERE id = param_parent_id;

    IF var_parent_type IS NULL THEN
        RAISE EXCEPTION 'родитель id=% не найден', param_parent_id;
    END IF;
    IF var_parent_type <> 'folder' THEN
        RAISE EXCEPTION 'родитель id=% не папка', param_parent_id;
    END IF;

    SELECT COALESCE(max(id), 0) + 1 INTO var_new_id FROM nhl_52;

    INSERT INTO nhl_52(id, name, parent, node_type)
    VALUES (var_new_id, param_name, param_parent_id, param_type);

    RAISE NOTICE 'добавлен % "%" id=%', param_type, param_name, var_new_id;
END;
$$;


-- Удалить узел вместе со всем поддеревом
CREATE OR REPLACE PROCEDURE delete_node(param_id int)
LANGUAGE plpgsql AS $$
BEGIN
    IF param_id = 1 THEN
        RAISE EXCEPTION 'нельзя удалить корень';
    END IF;

    WITH RECURSIVE subtree AS (
        SELECT id FROM nhl_52 WHERE id = param_id
        UNION ALL
        SELECT child.id FROM nhl_52 child
        JOIN subtree ON child.parent = subtree.id
    )
    DELETE FROM nhl_52 WHERE id IN (SELECT id FROM subtree);
END;
$$;


-- Переместить узел; запрещено перемещать в собственного потомка
CREATE OR REPLACE PROCEDURE move_node(param_id int, param_new_parent int)
LANGUAGE plpgsql AS $$
DECLARE
    var_parent_type varchar;
    var_is_child boolean;
BEGIN
    IF param_id = 1 THEN
        RAISE EXCEPTION 'нельзя переместить корень';
    END IF;
    IF param_id = param_new_parent THEN
        RAISE EXCEPTION 'узел не может быть родителем самого себя';
    END IF;

    SELECT node_type INTO var_parent_type FROM nhl_52 WHERE id = param_new_parent;

    IF var_parent_type <> 'folder' THEN
        RAISE EXCEPTION 'новый родитель id=% не папка', param_new_parent;
    END IF;

    WITH RECURSIVE subtree AS (
        SELECT id FROM nhl_52 WHERE id = param_id
        UNION ALL
        SELECT child.id FROM nhl_52 child
        JOIN subtree ON child.parent = subtree.id
    )
    SELECT EXISTS (SELECT 1 FROM subtree WHERE id = param_new_parent) INTO var_is_child;

    IF var_is_child THEN
        RAISE EXCEPTION 'нельзя переместить узел в его потомка';
    END IF;

    UPDATE nhl_52 SET parent = param_new_parent WHERE id = param_id;
END;
$$;


-- Поиск элементов по подстроке с полным путём от корня
CREATE OR REPLACE FUNCTION search_items(param_pattern varchar)
RETURNS TABLE(team_name varchar, full_path text)
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    WITH RECURSIVE up AS (
        SELECT id, parent, name, name::text AS path
        FROM nhl_52
        WHERE node_type = 'item'
          AND name LIKE '%' || param_pattern || '%'

        UNION ALL

        SELECT parent_row.id, parent_row.parent, up.name,
               parent_row.name || ' / ' || up.path
        FROM nhl_52 parent_row
        JOIN up ON parent_row.id = up.parent
    )
    SELECT name, path FROM up WHERE parent IS NULL;
END;
$$;


-- Демонстрация
SELECT * FROM search_items('Colorado');

CALL insert_node(2, 'folder', 'Russia');   -- id = 20
CALL insert_node(20, 'item', 'Sibir');     -- id = 21
SELECT * FROM search_items('Sibir');       -- NHL / Eastern / Russia / Sibir

CALL move_node(21, 6);
SELECT * FROM search_items('Sibir');       -- NHL / Western / Central / Sibir

CALL delete_node(20);
SELECT id, name, parent, node_type FROM nhl_52 ORDER BY id;
