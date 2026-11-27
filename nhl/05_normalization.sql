-- Нормализация таблицы игроков: 1НФ → 2НФ → 3НФ → 4НФ.
DROP SCHEMA IF EXISTS nhl_norm CASCADE;
CREATE SCHEMA nhl_norm;


-- 1НФ: столбец "Awards" содержит список наград в одной ячейке (например «ASnhl-1Hart-1»).
-- Выносим награды в отдельную таблицу: одна строка — одна награда.
CREATE TABLE nhl_norm.players_1nf AS
SELECT
    "Rk", "Player", "Age", "team", "Pos",
    "GP", "G", "A", "PTS", "+/-", "PIM",
    "EVG", "PPG", "SHG", "GWG",
    "EV", "PP", "SH",
    "SOG", "SPCT", "TSA",
    "TOI", "ATOI",
    "FOW", "FOL", "FO%",
    "BLK", "HIT", "TAKE", "GIVE",
    player_id
FROM nhl_raw.players;

ALTER TABLE nhl_norm.players_1nf ADD PRIMARY KEY (player_id, "team");

CREATE TABLE nhl_norm.player_awards_1nf AS
SELECT
    p.player_id,
    split_part(award_update, '-', 1) AS award_name,
    SUM(split_part(award_update, '-', 2)::smallint)::smallint AS award_value
FROM nhl_raw.players p,
     regexp_split_to_table(
         regexp_replace(p."Awards", '(\d)([A-Z])', E'\\1,\\2', 'g'),
         ','
     ) AS award_update
WHERE p."Awards" IS NOT NULL
GROUP BY p.player_id, award_name;

ALTER TABLE nhl_norm.player_awards_1nf ADD PRIMARY KEY (player_id, award_name);


-- 2НФ: имя, возраст и позиция зависят только от player_id, а не от пары (player_id, team).
-- Убираем частичную зависимость.
CREATE TABLE nhl_norm.player_info_2nf (
    player_id   varchar(100) PRIMARY KEY,
    player_name varchar(100) NOT NULL,
    age         smallint,
    pos         varchar(10)
);

INSERT INTO nhl_norm.player_info_2nf
SELECT DISTINCT ON (player_id) player_id, "Player", "Age", "Pos"
FROM nhl_norm.players_1nf;

CREATE TABLE nhl_norm.player_team_stats_2nf (
    player_id varchar(100) NOT NULL,
    team      varchar(10)  NOT NULL,
    rk  smallint, gp  smallint, g   smallint, a   smallint,
    pts smallint, sog smallint, fow smallint, fol smallint,
    PRIMARY KEY (player_id, team),
    FOREIGN KEY (player_id) REFERENCES nhl_norm.player_info_2nf(player_id)
);

INSERT INTO nhl_norm.player_team_stats_2nf
SELECT player_id, "team", "Rk", "GP", "G", "A", "PTS", "SOG", "FOW", "FOL"
FROM nhl_norm.players_1nf;


-- 3НФ: PTS = G + A — транзитивная зависимость от неключевых атрибутов.
-- Храним только G и A, а PTS считаем в представлении.
CREATE TABLE nhl_norm.player_team_stats_3nf (
    player_id varchar(100) NOT NULL,
    team      varchar(10)  NOT NULL,
    rk  smallint, gp  smallint, g   smallint, a   smallint,
    sog smallint, fow smallint, fol smallint,
    PRIMARY KEY (player_id, team),
    FOREIGN KEY (player_id) REFERENCES nhl_norm.player_info_2nf(player_id)
);

INSERT INTO nhl_norm.player_team_stats_3nf
SELECT player_id, team, rk, gp, g, a, sog, fow, fol
FROM nhl_norm.player_team_stats_2nf;

CREATE VIEW nhl_norm.v_player_stats_full AS
SELECT s.*, s.g + s.a AS pts
FROM nhl_norm.player_team_stats_3nf s;

SELECT player_id, team, g, a, pts
FROM nhl_norm.v_player_stats_full
ORDER BY rk
LIMIT 5;


-- 4НФ: команды игрока и его награды — независимые многозначные факты.
-- Раздельные таблицы вместо одной с декартовым произведением команд и наград.
CREATE TABLE nhl_norm.player_teams_4nf (
    player_id varchar(100),
    team      varchar(10),
    PRIMARY KEY (player_id, team),
    FOREIGN KEY (player_id) REFERENCES nhl_norm.player_info_2nf(player_id)
);

CREATE TABLE nhl_norm.player_awards_4nf (
    player_id   varchar(100),
    award_name  varchar(100),
    award_value smallint,
    PRIMARY KEY (player_id, award_name),
    FOREIGN KEY (player_id) REFERENCES nhl_norm.player_info_2nf(player_id)
);

INSERT INTO nhl_norm.player_teams_4nf (player_id, team)
SELECT player_id, team FROM nhl_norm.player_team_stats_3nf;

INSERT INTO nhl_norm.player_awards_4nf
SELECT player_id, award_name, award_value FROM nhl_norm.player_awards_1nf
WHERE player_id IN (SELECT player_id FROM nhl_norm.player_info_2nf);
