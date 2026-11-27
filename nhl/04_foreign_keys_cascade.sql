-- Задания 4-1 – 4-3. Внешние ключи, каскадное удаление и обновление,
-- типы связей, избыточность данных.
SET search_path TO nhl_raw;

ALTER TABLE players
    ADD FOREIGN KEY ("team") REFERENCES team_statistics(team_abbr)
    ON DELETE CASCADE
    ON UPDATE CASCADE;

ALTER TABLE capitans
    ADD FOREIGN KEY (team_abbr) REFERENCES team_statistics(team_abbr)
    ON DELETE CASCADE
    ON UPDATE CASCADE;


-- Проверка ссылочной целостности: игрок несуществующей команды не вставится
-- INSERT INTO players ("Player", "Age", "team", "Pos", player_id)
-- VALUES ('Sergei Shirokov', 39, 'SIB', 'LW', 'shirokse01');  -- ошибка FK


-- ON DELETE CASCADE: удаление команды удаляет её игроков (в транзакции с откатом)
BEGIN;
SELECT count(*) AS players_before FROM players WHERE "team" = 'CBJ';
DELETE FROM team_statistics WHERE team_abbr = 'CBJ';
SELECT count(*) AS players_after  FROM players WHERE "team" = 'CBJ';
ROLLBACK;

-- ON UPDATE CASCADE: смена аббревиатуры меняется и у игроков
BEGIN;
UPDATE team_statistics SET team_abbr = 'WIN' WHERE team_abbr = 'TBL';
SELECT "Player", "team" FROM players WHERE "team" = 'WIN';
ROLLBACK;

-- Капитан новой команды: сначала команда, потом капитан
BEGIN;
INSERT INTO team_statistics (team_abbr, "team") VALUES ('SIB', 'Sibir Novosibirsk');
INSERT INTO capitans (team_abbr, "team", "Name", "Age", "Pos", "Birthplace", nat)
VALUES ('SIB', 'Sibir Novosibirsk', 'Sergei Shirokov', 39, 'LW', 'Moscow', 'RUS');

UPDATE team_statistics SET team_abbr = 'NEW' WHERE team_abbr = 'SIB';
SELECT team_abbr, "Name" FROM capitans WHERE "Name" = 'Sergei Shirokov';  -- team_abbr = NEW

DELETE FROM team_statistics WHERE team_abbr = 'NEW';
SELECT count(*) FROM capitans WHERE "Name" = 'Sergei Shirokov';           -- 0
ROLLBACK;


-- 4-2. Типы связей: команда — капитан (1:1), команда — игроки (1:N),
-- игроки — команды за сезон (M:N, таблица players_teams ниже)

-- Капитаны команд с очками команды
SELECT
    capitan."Name" AS capitan,
    capitan."Pos"  AS positions,
    capitan.nat    AS nationality,
    ts."team",
    ts."PTS"       AS points
FROM capitans AS capitan
JOIN team_statistics AS ts ON capitan.team_abbr = ts.team_abbr
ORDER BY ts."Rk";

-- Число игроков в каждой команде
SELECT ts."team", count(player.player_id) AS player_count
FROM team_statistics AS ts
JOIN players player ON player."team" = ts.team_abbr
GROUP BY ts."team", ts."Rk"
ORDER BY ts."Rk";


-- Игроки, сменившие клуб за сезон: отдельная таблица со связью M:N
CREATE TABLE players_teams (
    player_id        varchar(100),
    player_name      varchar(100),
    player_position  varchar(10),
    team_abbr        varchar(10),
    gp               smallint,
    pts              smallint,
    average_ice_time varchar(100),
    "+/-"            smallint,
    hit              smallint,
    PRIMARY KEY (player_id, team_abbr),
    FOREIGN KEY (team_abbr) REFERENCES team_statistics(team_abbr) ON DELETE CASCADE
);

INSERT INTO players_teams
    (player_id, player_name, player_position, team_abbr, gp, pts, average_ice_time, "+/-", hit)
SELECT player_id, "Player", "Pos", "team", "GP", "PTS", "ATOI", "+/-", "HIT"
FROM players
WHERE player_id IN (
    SELECT player_id FROM players GROUP BY player_id HAVING count(*) > 1
);

SELECT pt.player_name, ts."team" AS team_full, pt.gp, pt.pts, pt."+/-"
FROM players_teams pt
JOIN team_statistics ts ON pt.team_abbr = ts.team_abbr
ORDER BY pt.player_name;


-- 4-3. Избыточность данных

-- 1) Анализ затруднён: все награды игрока записаны одной строкой в "Awards"
--    (например «ASnhl-1Hart-1»), посчитать игроков с конкретной наградой простым запросом нельзя
SELECT "Player", "Awards"
FROM players
WHERE "Awards" IS NOT NULL
ORDER BY "Rk";

SELECT "Awards", count(*)
FROM players
WHERE "Awards" IS NOT NULL
GROUP BY "Awards"
ORDER BY count(*);

-- 2) Рассогласование: название команды хранится и в team_statistics, и в capitans
INSERT INTO team_statistics (team_abbr, "team") VALUES ('TST', 'Seattle');
INSERT INTO capitans (team_abbr, "team", "Name", "Age", "Pos", "Birthplace", nat)
VALUES ('TST', 'Seattle', 'Shirokov Sergei', 39, 'LW', 'Seattle', 'RUS');

-- Соединение по названию работает, пока названия совпадают
SELECT ts.team_abbr, ts."team", c."Name"
FROM team_statistics ts
JOIN capitans c ON c."team" = ts."team"
WHERE ts.team_abbr = 'TST';

-- Переименовали команду только в одной таблице — копии разошлись
UPDATE team_statistics SET "team" = 'Seattle Kraken Hockey Club' WHERE team_abbr = 'TST';

SELECT ts.team_abbr, ts."team" AS team_in_stats, c."team" AS team_in_captains
FROM team_statistics ts
JOIN capitans c ON c.team_abbr = ts.team_abbr
WHERE ts.team_abbr = 'TST';

-- и соединение по названию больше не находит капитана
SELECT ts.team_abbr, ts."team", c."Name"
FROM team_statistics ts
JOIN capitans c ON c."team" = ts."team"
WHERE ts.team_abbr = 'TST';

-- Удаление капитана: вместе с ним пропала бы и единственная копия его данных
DELETE FROM capitans WHERE team_abbr = 'TST';
DELETE FROM team_statistics WHERE team_abbr = 'TST';
