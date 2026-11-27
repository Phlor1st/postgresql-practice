-- Очистка импортированных данных и первичные ключи.
SET search_path TO nhl_raw;

-- Единые имена столбцов
ALTER TABLE players         ALTER COLUMN "Player" TYPE varchar(100);
ALTER TABLE team_statistics RENAME COLUMN "team_name"    TO "team";
ALTER TABLE capitans        RENAME COLUMN "team_name"    TO "team";
ALTER TABLE capitans        RENAME COLUMN "Nat."         TO "nat";
ALTER TABLE draft2024       RENAME COLUMN "Team"         TO "team";
ALTER TABLE draft2024       RENAME COLUMN "Nat."         TO "nat";
ALTER TABLE draft2024       RENAME COLUMN "Amateur Team" TO "amateur_team";
ALTER TABLE players         RENAME COLUMN "Team"         TO "team";
ALTER TABLE goalie          RENAME COLUMN "Team"         TO "team";

-- Строки со средними по лиге — не команда и не игрок
DELETE FROM team_statistics WHERE "team" = 'League Average';
DELETE FROM players WHERE "Player" = 'League Average';
DELETE FROM goalie  WHERE "Player" = 'League Average';

-- Звёздочка в названии означает выход в плей-офф — убираем
UPDATE team_statistics SET "team" = replace("team", '*', '');

-- Аббревиатура команды как ключ
ALTER TABLE team_statistics ADD COLUMN team_abbr varchar(10);

UPDATE team_statistics SET team_abbr = v.abbr
FROM (VALUES
    ('ANA', 'Anaheim Ducks'),       ('BOS', 'Boston Bruins'),         ('BUF', 'Buffalo Sabres'),
    ('CGY', 'Calgary Flames'),      ('CAR', 'Carolina Hurricanes'),   ('CHI', 'Chicago Blackhawks'),
    ('COL', 'Colorado Avalanche'),  ('CBJ', 'Columbus Blue Jackets'), ('DAL', 'Dallas Stars'),
    ('DET', 'Detroit Red Wings'),   ('EDM', 'Edmonton Oilers'),       ('FLA', 'Florida Panthers'),
    ('LAK', 'Los Angeles Kings'),   ('MIN', 'Minnesota Wild'),        ('MTL', 'Montreal Canadiens'),
    ('NSH', 'Nashville Predators'), ('NJD', 'New Jersey Devils'),     ('NYI', 'New York Islanders'),
    ('NYR', 'New York Rangers'),    ('OTT', 'Ottawa Senators'),       ('PHI', 'Philadelphia Flyers'),
    ('PIT', 'Pittsburgh Penguins'), ('SJS', 'San Jose Sharks'),       ('SEA', 'Seattle Kraken'),
    ('STL', 'St. Louis Blues'),     ('TBL', 'Tampa Bay Lightning'),   ('TOR', 'Toronto Maple Leafs'),
    ('UTA', 'Utah Hockey Club'),    ('VAN', 'Vancouver Canucks'),     ('VEG', 'Vegas Golden Knights'),
    ('WSH', 'Washington Capitals'), ('WPG', 'Winnipeg Jets')
) AS v(abbr, name)
WHERE team_statistics."team" = v.name;

-- Аббревиатура у капитанов — по полному названию команды
ALTER TABLE capitans ADD COLUMN team_abbr varchar(10);

UPDATE capitans c
SET team_abbr = ts.team_abbr
FROM team_statistics ts
WHERE ts."team" = c."team";

-- Строки-суммы за несколько клубов (2TM, 3TM) дублируют данные
DELETE FROM players WHERE "team" IN ('2TM', '3TM');
DELETE FROM goalie  WHERE "team" IN ('2TM', '3TM');

-- Первичные ключи
ALTER TABLE team_statistics ADD PRIMARY KEY (team_abbr);
ALTER TABLE capitans        ADD PRIMARY KEY (team_abbr);
ALTER TABLE players         ADD PRIMARY KEY (player_id, "team");
ALTER TABLE goalie          ADD PRIMARY KEY (player_id, "team");
ALTER TABLE draft2024       ADD PRIMARY KEY ("Overall");
