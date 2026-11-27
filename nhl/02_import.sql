-- Импорт CSV в типизированные таблицы; пустые ячейки -> NULL.
-- Запускать из psql в папке nhl/: CSV-файлы ожидаются в nhl/data/.
SET search_path TO nhl_raw;

\copy "team_statistics" FROM 'data/team_statistics.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

\copy "capitans" FROM 'data/capitans.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

\copy "players" FROM 'data/players.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

\copy "goalie" FROM 'data/goalie.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

\copy "stadium" FROM 'data/stadium.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

\copy "draft2024" FROM 'data/draft2024.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8', NULL '');

