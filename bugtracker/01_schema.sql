-- Схема баг-трекера: пользователи, проекты, задачи.
-- ENUM-типы, IDENTITY-ключи, внешние ключи.

CREATE TYPE department AS ENUM (
    'Производство',
    'Поддержка пользователей',
    'Бухгалтерия',
    'Администрация'
);

CREATE TYPE task_status AS ENUM (
    'Новая',
    'Переоткрыта',
    'Выполняется',
    'Закрыта'
);

CREATE TABLE users (
    id    int PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    name  varchar(100) NOT NULL,
    login varchar(100) UNIQUE NOT NULL,
    email varchar(100) UNIQUE NOT NULL,
    host  department NOT NULL
);

CREATE TABLE projects (
    id          int PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    name        varchar(100) NOT NULL,
    description text,
    start_date  date NOT NULL,
    end_date    date
);

CREATE TABLE tasks (
    id          int PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    project_id  int NOT NULL REFERENCES projects(id),
    titel       varchar(100) NOT NULL,
    priority    int NOT NULL,
    description text,
    status      task_status NOT NULL,
    create_date date,
    need_hours  interval,
    spent_hours interval,
    created_by  int NOT NULL REFERENCES users(id),
    solved_by   int REFERENCES users(id)
);
