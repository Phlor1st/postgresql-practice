-- Типизированные таблицы (пустая строка в CSV -> NULL).
CREATE SCHEMA nhl_raw;

CREATE TABLE nhl_raw."team_statistics" (
  "Rk" smallint, -- место
  "team_name" varchar(100), 
  "AvAge" numeric(3,1), 
  "GP" smallint,
  "W" smallint,
  "L" smallint,
  "OL" smallint,
  "PTS" smallint,
  "PTS%" numeric(4,3),
  "GF" smallint, -- заброшено
  "GA" smallint, -- пропущено
  "SOW" smallint, -- победы в буллитах
  "SOL" smallint, -- поражения
  "SRS" numeric(3,2), -- рейтинг силы
  "SOS" numeric(3,2), -- сложность соперников
  "GF/G" numeric(3,2), -- голы за игру
  "GA/G" numeric(3,2), -- пропущено за игру
  "PP" smallint, -- голы в большинстве
  "PPO" smallint, -- ситуаций в большинстве
  "PP%" numeric(4,2), -- реализация большинства
  "PPA" smallint, -- пропущено в меньшинстве
  "PPOA" smallint, -- большинств соперника
  "PK%" numeric(4,2), -- нейтрализация большинства
  "SH" smallint, -- голы в меньшинстве
  "SHA" smallint, 
  "PIM/G" numeric(3,1),
  "oPIM/G" numeric(3,1),
  "S" smallint,
  "S%" numeric(3,1),
  "SA" smallint,
  "SV%" numeric(4,3),
  "SO" smallint -- сух
);

CREATE TABLE nhl_raw."capitans" (
  "team_name" varchar(100),
  "Name" varchar(100),
  "Age" smallint,
  "Pos" varchar(10),
  "Birthplace" varchar(100),
  "Nat." varchar(10),
  "Notes" varchar(100)
);

CREATE TABLE nhl_raw."players" (
  "Rk" smallint,
  "Player" varchar(10),
  "Age" smallint,
  "Team" varchar(100),
  "Pos" varchar(10),
  "GP" smallint,
  "G" smallint,
  "A" smallint,
  "PTS" smallint,
  "+/-" smallint,
  "PIM" smallint,
  "EVG" smallint, -- голы в равных
  "PPG" smallint, -- голы большинство
  "SHG" smallint, -- голы в меньшинстве
  "GWG" smallint, -- победные
  "EV" smallint, -- асисты в равных
  "PP" smallint,
  "SH" smallint,
  "SOG" smallint, -- броски в створ
  "SPCT" numeric(3,1), -- голы от бросков
  "TSA" smallint, -- попытки бросков
  "TOI" text, -- время на льду суммарное
  "ATOI" text, -- среднее за игру время
  "FOW" smallint, -- выигранные вбрасывания
  "FOL" smallint, -- проигранные
  "FO%" numeric(4,1), 
  "BLK" smallint, -- блоки
  "HIT" smallint, -- силовые
  "TAKE" smallint, -- отборы
  "GIVE" smallint, -- потери
  "Awards" varchar(200),
  "player_id" varchar(100)
);

CREATE TABLE nhl_raw."goalie" (
  "Rk" smallint,
  "Player" varchar(100),
  "Age" smallint,
  "Team" varchar(100),
  "Pos" varchar(10),
  "GP" smallint,
  "GS" smallint,
  "W" smallint,
  "L" smallint,
  "T/O" smallint,
  "GA" smallint,
  "Shots" smallint,
  "SV" smallint,
  "SV%" numeric(4,3),
  "GAA" numeric(3,1),
  "SO" smallint,
  "MIN" text,
  "QS" smallint,
  "QS%" numeric(4,3),
  "RBS" smallint,
  "GA%-" smallint,
  "GSAA" numeric(4,2),
  "GAA/A" numeric(4,2),
  "GPS" numeric(3,2),
  "G" smallint,
  "A" smallint,
  "PTS" smallint,
  "PIM" smallint,
  "Awards" varchar(100),
  "player_id" varchar(100)
);

CREATE TABLE nhl_raw."stadium" (
  "Arena Name" varchar(100),
  "From" smallint,
  "To" smallint,
  "GP" smallint,
  "City" varchar(100),
  "St/Prov" varchar(10),
  "Country" varchar(10),
  "Team(s)" varchar(300)
);

CREATE TABLE nhl_raw."draft2024" (
  "Overall" smallint,
  "Team" varchar(100),
  "Player" varchar(100),
  "Nat." varchar(10),
  "Pos" varchar(10),
  "Age" smallint,
  "To" smallint,
  "Amateur Team" varchar(100),
  "GP" smallint,
  "G" smallint,
  "A" smallint,
  "PTS" smallint,
  "+/-" smallint,
  "PIM" smallint,
  "GP__2" smallint,
  "W" smallint,
  "L" smallint,
  "T/O" smallint,
  "SV%" numeric(3,2),
  "GAA" numeric(3,2),
  "PS" numeric(3,2),
  "player_id" varchar(100)
);

