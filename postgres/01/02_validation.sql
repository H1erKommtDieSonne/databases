BEGIN;
SET LOCAL search_path TO v7_labs, pg_catalog;

-- Каждый блок ожидает отказ. Если операция прошла, проверка завершится ошибкой.
DO $$
BEGIN
    BEGIN
        UPDATE v7_streets SET street_name = 'Lenina' WHERE street_id = 1;
        RAISE EXCEPTION 'Проверка улицы: ожидался отказ для латиницы';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_owners SET full_name = 'Иванов Иван2 Иванович' WHERE owner_id = 1;
        RAISE EXCEPTION 'Проверка ФИО: ожидался отказ для цифры';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_owners SET full_name = 'иванов Иван Иванович' WHERE owner_id = 1;
        RAISE EXCEPTION 'Проверка ФИО: ожидался отказ для строчной буквы в начале фамилии';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_owners SET birth_date = CURRENT_DATE + 1 WHERE owner_id = 1;
        RAISE EXCEPTION 'Проверка даты рождения: ожидался отказ для будущей даты';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_documents SET document_number = '12А456' WHERE document_id = 1;
        RAISE EXCEPTION 'Проверка паспорта: ожидался отказ для буквы в номере';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_documents SET document_number = '123' WHERE document_id = 1;
        RAISE EXCEPTION 'Проверка паспорта: ожидался отказ для короткого номера';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;

    BEGIN
        UPDATE v7_ownership SET ended_on = CURRENT_DATE + 1 WHERE ownership_id = 1;
        RAISE EXCEPTION 'Проверка окончания владения: ожидался отказ для будущей даты';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE '%', SQLERRM;
    END;
END;
$$;

UPDATE v7_streets SET street_name = '8 Марта' WHERE street_id = 1
RETURNING street_id, street_name;

UPDATE v7_owners SET full_name = 'Иванов-Петров Пётр Ильич' WHERE owner_id = 1
RETURNING owner_id, full_name;

ROLLBACK;
