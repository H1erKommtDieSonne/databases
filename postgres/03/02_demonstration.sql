BEGIN;
SET LOCAL search_path TO v7_labs, pg_catalog;

SELECT * FROM v7_property ORDER BY building_id, apartment_number, ownership_id;
SELECT * FROM v7_owner_counts ORDER BY building_id;
SELECT * FROM v7_expired_documents ORDER BY full_name, owner_id;

SELECT table_name, is_updatable, is_insertable_into
FROM information_schema.views
WHERE table_schema = 'v7_labs'
  AND table_name IN ('v7_property', 'v7_owner_counts', 'v7_expired_documents')
ORDER BY table_name;

-- Соединение двух базовых таблиц исключает автоматическое обновление.
-- Группировка и агрегат COUNT также исключают автоматическое обновление.
DO $$
BEGIN
    BEGIN
        UPDATE v7_property SET ownership_share = 0.5 WHERE ownership_id = 1;
        RAISE EXCEPTION 'Ожидался отказ UPDATE для v7_property';
    EXCEPTION WHEN object_not_in_prerequisite_state THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        DELETE FROM v7_owner_counts WHERE building_id = 1;
        RAISE EXCEPTION 'Ожидался отказ DELETE для v7_owner_counts';
    EXCEPTION WHEN object_not_in_prerequisite_state THEN
        RAISE NOTICE '%', SQLERRM;
    END;
END;
$$;

-- Во внешнем FROM одна таблица, а все выводимые столбцы принадлежат ей.
-- Без WITH CHECK OPTION вставка проходит, даже если строка пока не видна.
INSERT INTO v7_expired_documents (owner_id, full_name, birth_date, gender)
VALUES (999999, 'Тестов Тест Тестович', DATE '1980-01-01', 'M');

SELECT * FROM v7_owners WHERE owner_id = 999999;
SELECT COUNT(*) AS visible_before_document
FROM v7_expired_documents WHERE owner_id = 999999;

INSERT INTO v7_documents
    (document_id, owner_id, document_type, document_series, document_number, issued_by, issued_on)
VALUES (999999, 999999, 'Паспорт', '9999', '999999', 'ОВД', DATE '1996-01-01');

SELECT * FROM v7_expired_documents WHERE owner_id = 999999;

UPDATE v7_expired_documents SET full_name = 'Тестов Иван Тестович' WHERE owner_id = 999999
RETURNING owner_id, full_name;

-- Строка видна, но удалению мешает внешний ключ из документов.
DO $$
BEGIN
    BEGIN
        DELETE FROM v7_expired_documents WHERE owner_id = 999999;
        RAISE EXCEPTION 'Ожидался отказ внешнего ключа для DELETE';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;
END;
$$;

-- Представление выбирает только владельцев со ссылкой из документов.
-- Удаление паспорта делает строку невидимой для DELETE через представление.
DELETE FROM v7_documents WHERE document_id = 999999;
DELETE FROM v7_expired_documents WHERE owner_id = 999999
RETURNING owner_id;

SELECT COUNT(*) AS remaining_in_owners FROM v7_owners WHERE owner_id = 999999;

ROLLBACK;
