-- Лабораторная работа № 4. Вариант 7. PostgreSQL.
-- Реализовать средствами SQL операции реляционной алгебры без деления.
-- Для разности и пересечения сравнить кортежи двух односхемных отношений
-- без встроенных операторов EXCEPT и INTERSECT.

BEGIN READ ONLY;
SET LOCAL search_path TO v7_labs, pg_catalog;

-- 1. Проекция «Собственников» на пол. DISTINCT исключает повторы.
SELECT DISTINCT gender
FROM v7_owners
ORDER BY gender;

-- 2. Селекция «Домов». Оставляем все атрибуты домов на улице с номером 1.
SELECT *
FROM v7_buildings
WHERE street_id = 1
ORDER BY building_id;

-- 3. Декартово произведение «Улиц» и «Собственников».
-- Каждая улица сочетается с каждым собственником, сохраняются все атрибуты.
SELECT *
FROM v7_streets
CROSS JOIN v7_owners
ORDER BY street_id, owner_id;

-- 4. Объединение двух списков улиц. Совпадающие кортежи выдаются один раз.
SELECT * FROM v7_streets
UNION
SELECT * FROM v7_streets_alt
ORDER BY street_id, street_name;

-- 5. Разность. Кортеж из первого списка без полного совпадения во втором.
SELECT s.*
FROM v7_streets s
WHERE NOT EXISTS (
    SELECT 1
    FROM v7_streets_alt a
    WHERE a.street_id = s.street_id AND a.street_name = s.street_name
)
ORDER BY s.street_id;

-- 6. Пересечение. Кортеж из первого списка с полным совпадением во втором.
SELECT s.*
FROM v7_streets s
WHERE EXISTS (
    SELECT 1
    FROM v7_streets_alt a
    WHERE a.street_id = s.street_id AND a.street_name = s.street_name
)
ORDER BY s.street_id;

-- 7. Естественное соединение «Улиц» и «Домов» по общему атрибуту street_id.
-- В результате общий атрибут встречается один раз.
SELECT *
FROM v7_streets
JOIN v7_buildings USING (street_id)
ORDER BY street_id, building_id;

COMMIT;
