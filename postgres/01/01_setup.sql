BEGIN;

CREATE SCHEMA IF NOT EXISTS v7_labs;
SET LOCAL search_path TO v7_labs, pg_catalog;

CREATE TABLE v7_streets (
    street_id numeric(6,0) PRIMARY KEY,
    street_name varchar(100) NOT NULL UNIQUE
);

CREATE TABLE v7_buildings (
    building_id numeric(6,0) PRIMARY KEY,
    street_id numeric(6,0) NOT NULL REFERENCES v7_streets(street_id),
    house_number varchar(15) NOT NULL,
    CONSTRAINT v7_building_address_uq UNIQUE (street_id, house_number)
);

CREATE TABLE v7_owners (
    owner_id numeric(6,0) PRIMARY KEY,
    full_name varchar(150) NOT NULL,
    birth_date date NOT NULL,
    gender char(1) NOT NULL CHECK (gender IN ('M', 'F'))
);

CREATE TABLE v7_documents (
    document_id numeric(6,0) PRIMARY KEY,
    owner_id numeric(6,0) NOT NULL REFERENCES v7_owners(owner_id),
    document_type varchar(50) NOT NULL,
    document_series varchar(15),
    document_number varchar(30) NOT NULL,
    issued_by varchar(250) NOT NULL,
    issued_on date NOT NULL,
    CONSTRAINT v7_document_uq UNIQUE NULLS NOT DISTINCT
        (document_type, document_series, document_number)
);

CREATE TABLE v7_ownership (
    ownership_id numeric(6,0) PRIMARY KEY,
    owner_id numeric(6,0) NOT NULL REFERENCES v7_owners(owner_id),
    building_id numeric(6,0) NOT NULL REFERENCES v7_buildings(building_id),
    apartment_number numeric(4,0) NOT NULL CHECK (apartment_number > 0),
    ownership_share numeric(5,4) NOT NULL CHECK (ownership_share > 0 AND ownership_share <= 1),
    started_on date NOT NULL,
    ended_on date,
    CONSTRAINT v7_ownership_dates_ck CHECK (ended_on > started_on),
    CONSTRAINT v7_ownership_uq UNIQUE (owner_id, building_id, apartment_number, started_on)
);

CREATE FUNCTION v7_check_ownership_end() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.ended_on > CURRENT_DATE THEN
        RAISE check_violation USING MESSAGE = 'Дата окончания владения не может быть в будущем';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER v7_ownership_end_check
BEFORE INSERT OR UPDATE OF ended_on ON v7_ownership
FOR EACH ROW EXECUTE FUNCTION v7_check_ownership_end();

CREATE FUNCTION v7_check_street() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.street_name IS NULL
        OR NEW.street_name COLLATE "C" !~ '^[А-Яа-яЁё0-9 .-]+$'
        OR NEW.street_name COLLATE "C" !~ '[А-Яа-яЁё]' THEN
        RAISE check_violation USING MESSAGE = 'Улица: только русские буквы, цифры, пробел, точка и дефис';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER v7_streets_validate
BEFORE INSERT OR UPDATE ON v7_streets
FOR EACH ROW EXECUTE FUNCTION v7_check_street();

CREATE FUNCTION v7_check_owner() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.full_name IS NULL
        OR NEW.full_name COLLATE "C" !~ '^[А-ЯЁ][а-яё]+(-[А-ЯЁ][а-яё]+)?( [А-ЯЁ][а-яё]+(-[А-ЯЁ][а-яё]+)?){1,2}$' THEN
        RAISE check_violation USING MESSAGE = 'ФИО должно состоять из русских букв с заглавной буквой в каждой части';
    END IF;
    IF NEW.birth_date > CURRENT_DATE THEN
        RAISE check_violation USING MESSAGE = 'Дата рождения не может быть в будущем';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER v7_owners_validate
BEFORE INSERT OR UPDATE ON v7_owners
FOR EACH ROW EXECUTE FUNCTION v7_check_owner();

CREATE FUNCTION v7_check_document() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    kind text;
BEGIN
    -- Приведение регистра для русских названий независимо от локали базы.
    kind := translate(btrim(NEW.document_type),
        'АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ', 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя');

    IF nullif(kind, '') IS NULL OR nullif(btrim(NEW.issued_by), '') IS NULL
        OR nullif(btrim(NEW.document_number), '') IS NULL THEN
        RAISE check_violation USING MESSAGE = 'Заполните тип, номер документа и кем он выдан';
    END IF;

    IF kind IN ('паспорт', 'заграничный паспорт') THEN
        IF NEW.document_series IS NULL OR NEW.document_series COLLATE "C" !~ '^[0-9]+$'
            OR NEW.document_number COLLATE "C" !~ '^[0-9]+$' THEN
            RAISE check_violation USING MESSAGE = 'Серия и номер паспорта должны содержать только цифры';
        END IF;

        IF (kind = 'паспорт' AND (length(NEW.document_series) <> 4 OR length(NEW.document_number) <> 6))
            OR (kind = 'заграничный паспорт' AND (length(NEW.document_series) <> 2 OR length(NEW.document_number) <> 9)) THEN
            RAISE check_violation USING MESSAGE = 'Формат: паспорт серия 4 и номер 6 цифр, загранпаспорт серия 2 и номер 9 цифр';
        END IF;
    END IF;

    IF NEW.issued_on > CURRENT_DATE THEN
        RAISE check_violation USING MESSAGE = 'Дата выдачи не может быть в будущем';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER v7_documents_validate
BEFORE INSERT OR UPDATE ON v7_documents
FOR EACH ROW EXECUTE FUNCTION v7_check_document();

-- Учебные данные из ЛР № 1.
INSERT INTO v7_streets VALUES
    (1, 'Ленина'),
    (2, 'Садовая');

INSERT INTO v7_buildings VALUES
    (1, 1, '10'),
    (2, 2, '5А');

INSERT INTO v7_owners VALUES
    (1, 'Иванов Иван Иванович', DATE '1940-05-12', 'M'),
    (2, 'Петрова Анна Сергеевна', DATE '1985-03-20', 'F'),
    (3, 'Сидоров Пётр Андреевич', DATE '1990-07-15', 'M'),
    (4, 'Смирнова Мария Ивановна', DATE '1970-02-10', 'F');

INSERT INTO v7_documents VALUES
    (1, 1, 'Паспорт', '4501', '100001', 'ОВД города Москвы', DATE '2001-06-10'),
    (2, 2, 'Паспорт', '4505', '100002', 'ОВД города Москвы', DATE '2005-04-10'),
    (3, 4, 'Паспорт', '4515', '100003', 'УФМС России', DATE '2015-03-20'),
    (4, 4, 'Заграничный паспорт', '75', '100000004', 'МВД России', DATE '2022-04-01');

INSERT INTO v7_ownership VALUES
    (1, 1, 1, 1, 1, DATE '2000-01-01', NULL),
    (2, 2, 1, 2, 0.5, DATE '2010-01-01', NULL),
    (3, 3, 1, 2, 0.5, DATE '2010-01-01', NULL),
    (4, 4, 1, 3, 1, DATE '2010-01-01', DATE '2020-01-01'),
    (5, 2, 2, 1, 0.25, DATE '2012-01-01', NULL),
    (6, 2, 2, 1, 0.3, DATE '2014-01-01', NULL),
    (7, 4, 2, 1, 0.45, DATE '2014-01-01', NULL),
    (8, 3, 2, 2, 0.7, DATE '2015-01-01', NULL),
    (9, 4, 2, 2, 0.6, DATE '2015-01-01', NULL);

COMMIT;
