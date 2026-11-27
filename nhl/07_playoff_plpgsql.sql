-- Задание 6-2. Сетка плей-офф: рекурсивная функция, процедура с циклом,
-- зацикливание триггеров между двумя таблицами, транзакции и SAVEPOINT.

CREATE TABLE playoff (
    id         serial PRIMARY KEY,
    round      int NOT NULL CHECK (round BETWEEN 1 AND 4),
    conference varchar(100),
    team1      varchar(100),
    team2      varchar(100),
    wins1      int NOT NULL DEFAULT 0 CHECK (wins1 BETWEEN 0 AND 4),
    wins2      int NOT NULL DEFAULT 0 CHECK (wins2 BETWEEN 0 AND 4),
    winner     varchar(100),
    series     int REFERENCES playoff(id),   -- серия следующего раунда
    slot       char(1)                       -- место победителя в ней: A или B
);

-- Финал, финалы конференций, второй раунд
INSERT INTO playoff(round) VALUES (4);

INSERT INTO playoff(round, conference, series, slot) VALUES
    (3, 'west', 1, 'A'),
    (3, 'east', 1, 'B');

INSERT INTO playoff(round, conference, team1, series, slot) VALUES
    (2, 'west', 'Colorado Avalanche', 2, 'A'),
    (2, 'west', NULL, 2, 'B'),
    (2, 'east', NULL, 3, 'A'),
    (2, 'east', 'Carolina Hurricanes', 3, 'B');

-- Первый раунд
INSERT INTO playoff(round, conference, team1, team2, wins1, wins2, winner, series, slot) VALUES
    (1, 'west', 'Colorado Avalanche',   'Los Angeles Kings',   4, 0, 'Colorado Avalanche',  4, 'A'),
    (1, 'west', 'Dallas Stars',         'Minnesota Wild',      2, 2, NULL, 4, 'B'),
    (1, 'west', 'Vegas Golden Knights', 'Utah Mammoth',        2, 2, NULL, 5, 'A'),
    (1, 'west', 'Edmonton Oilers',      'Anaheim Ducks',       1, 3, NULL, 5, 'B'),
    (1, 'east', 'Buffalo Sabres',       'Boston Bruins',       3, 1, NULL, 6, 'A'),
    (1, 'east', 'Tampa Bay Lightning',  'Montreal Canadiens',  2, 2, NULL, 6, 'B'),
    (1, 'east', 'Carolina Hurricanes',  'Ottawa Senators',     4, 0, 'Carolina Hurricanes', 7, 'A'),
    (1, 'east', 'Pittsburgh Penguins',  'Philadelphia Flyers', 2, 3, NULL, 7, 'B');


-- Сколько раундов подряд выиграла команда, начиная с серии (рекурсивная функция)
CREATE OR REPLACE FUNCTION rounds_won(param_team varchar(100), param_series int)
RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
    var_winner varchar(100);
    var_series int;
BEGIN
    SELECT winner, series INTO var_winner, var_series
    FROM playoff WHERE id = param_series;

    IF var_winner IS DISTINCT FROM param_team THEN
        RETURN 0;
    END IF;
    IF var_series IS NULL THEN
        RETURN 1;
    END IF;

    RETURN 1 + rounds_won(param_team, var_series);
END;
$$;


-- Доиграть серию до 4 побед случайным образом и продвинуть победителя дальше
CREATE OR REPLACE PROCEDURE play_series(param_series int)
LANGUAGE plpgsql AS $$
DECLARE
    var_team1  varchar(100);
    var_team2  varchar(100);
    var_wins1  int;
    var_wins2  int;
    var_winner varchar(100);
    var_series int;
    var_slot   char(1);
BEGIN
    SELECT team1, team2, wins1, wins2, winner, series, slot
    INTO var_team1, var_team2, var_wins1, var_wins2, var_winner, var_series, var_slot
    FROM playoff WHERE id = param_series;

    IF var_winner IS NOT NULL THEN
        RAISE NOTICE 'series % already finished, winner=%', param_series, var_winner;
        RETURN;
    END IF;
    IF var_team1 IS NULL OR var_team2 IS NULL THEN
        RAISE EXCEPTION 'series % has no teams yet', param_series;
    END IF;

    LOOP
        EXIT WHEN var_wins1 = 4 OR var_wins2 = 4;
        IF random() < 0.5 THEN
            var_wins1 := var_wins1 + 1;
        ELSE
            var_wins2 := var_wins2 + 1;
        END IF;
    END LOOP;

    var_winner := CASE WHEN var_wins1 = 4 THEN var_team1 ELSE var_team2 END;

    UPDATE playoff
    SET wins1 = var_wins1, wins2 = var_wins2, winner = var_winner
    WHERE id = param_series;

    IF var_series IS NOT NULL THEN
        IF var_slot = 'A' THEN
            UPDATE playoff SET team1 = var_winner WHERE id = var_series;
        ELSE
            UPDATE playoff SET team2 = var_winner WHERE id = var_series;
        END IF;
    END IF;

    RAISE NOTICE '% (%) - % (%): winner = %',
        var_team1, var_wins1, var_team2, var_wins2, var_winner;
END;
$$;


-- Рейтинг команд и цепочка триггеров:
-- победа в серии → +100 к рейтингу → +1 сопернику, которого обыграли
CREATE TABLE team_rank (
    team   varchar(100) PRIMARY KEY,
    points int NOT NULL DEFAULT 1000
);

INSERT INTO team_rank(team) VALUES
    ('Colorado Avalanche'), ('Los Angeles Kings'), ('Dallas Stars'), ('Minnesota Wild'),
    ('Vegas Golden Knights'), ('Utah Mammoth'), ('Edmonton Oilers'), ('Anaheim Ducks'),
    ('Buffalo Sabres'), ('Boston Bruins'), ('Tampa Bay Lightning'), ('Montreal Canadiens'),
    ('Carolina Hurricanes'), ('Ottawa Senators'), ('Pittsburgh Penguins'), ('Philadelphia Flyers');

CREATE OR REPLACE FUNCTION on_series_finished() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF new.winner IS NOT NULL AND old.winner IS DISTINCT FROM new.winner THEN
        RAISE NOTICE 'series % won by % → +100 к рейтингу', new.id, new.winner;
        UPDATE team_rank SET points = points + 100 WHERE team = new.winner;
    END IF;
    RETURN new;
END;
$$;

CREATE TRIGGER trg_series_finished
AFTER UPDATE ON playoff
FOR EACH ROW EXECUTE FUNCTION on_series_finished();

CREATE OR REPLACE FUNCTION on_rank_changed() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_opponent varchar(100);
BEGIN
    SELECT CASE WHEN team1 = new.team THEN team2 ELSE team1 END
    INTO v_opponent
    FROM playoff
    WHERE winner IS NOT NULL
      AND (team1 = new.team OR team2 = new.team)
    LIMIT 1;

    IF v_opponent IS NOT NULL THEN
        RAISE NOTICE 'rank % изменился → пересчитываю соперника %', new.team, v_opponent;
        UPDATE team_rank SET points = points + 1 WHERE team = v_opponent;
    END IF;
    RETURN new;
END;
$$;

CREATE TRIGGER trg_rank_changed
AFTER UPDATE ON team_rank
FOR EACH ROW EXECUTE FUNCTION on_rank_changed();


-- Демонстрация зацикливания: trg_rank_changed обновляет рейтинг соперника,
-- это снова вызывает trg_rank_changed — и так по кругу, пока PostgreSQL
-- не прервёт выполнение с ошибкой «stack depth limit exceeded».
BEGIN;
CALL play_series(9);
ROLLBACK;


-- Исправление: срабатываем только на первом уровне вложенности триггеров
CREATE OR REPLACE FUNCTION on_rank_changed() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_opponent varchar(100);
BEGIN
    IF pg_trigger_depth() > 2 THEN
        RETURN new;
    END IF;

    SELECT CASE WHEN team1 = new.team THEN team2 ELSE team1 END
    INTO v_opponent
    FROM playoff
    WHERE winner IS NOT NULL
      AND (team1 = new.team OR team2 = new.team)
    LIMIT 1;

    IF v_opponent IS NOT NULL THEN
        RAISE NOTICE 'rank % изменился → пересчитываю соперника %', new.team, v_opponent;
        UPDATE team_rank SET points = points + 1 WHERE team = v_opponent;
    END IF;
    RETURN new;
END;
$$;


-- Транзакция: две серии, вторая откатывается до SAVEPOINT
BEGIN;
CALL play_series(9);
SELECT id, team1, team2, wins1, wins2, winner FROM playoff ORDER BY id;

SAVEPOINT sp1;
CALL play_series(10);
SELECT id, team1, team2, wins1, wins2, winner FROM playoff ORDER BY id;
ROLLBACK TO SAVEPOINT sp1;

SELECT id, team1, team2, wins1, wins2, winner FROM playoff ORDER BY id;
SELECT * FROM team_rank ORDER BY points DESC;
ROLLBACK;
