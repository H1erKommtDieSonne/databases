BEGIN;
SET LOCAL search_path TO v7_labs, pg_catalog;

ANALYZE v7_ownership;
ANALYZE v7_buildings;
ANALYZE v7_streets;

-- Задание 4, второй вариант. Проверка того же результата через группировку.
SELECT s.street_name, b.house_number, v.apartment_number
FROM v7_ownership v
JOIN v7_buildings b ON b.building_id = v.building_id
JOIN v7_streets s ON s.street_id = b.street_id
GROUP BY s.street_name, b.house_number, v.apartment_number
HAVING COUNT(*) FILTER (WHERE v.started_on <= CURRENT_DATE
    AND (v.ended_on IS NULL OR v.ended_on > CURRENT_DATE)) = 0
ORDER BY s.street_name, b.house_number, v.apartment_number;

-- Фактический план первого варианта.
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.street_name, b.house_number, a.apartment_number
FROM (SELECT DISTINCT building_id, apartment_number FROM v7_ownership) a
JOIN v7_buildings b ON b.building_id = a.building_id
JOIN v7_streets s ON s.street_id = b.street_id
WHERE NOT EXISTS (
    SELECT 1
    FROM v7_ownership v
    WHERE v.building_id = a.building_id
      AND v.apartment_number = a.apartment_number
      AND v.started_on <= CURRENT_DATE
      AND (v.ended_on IS NULL OR v.ended_on > CURRENT_DATE)
)
ORDER BY s.street_name, b.house_number, a.apartment_number;

-- Фактический план второго варианта.
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.street_name, b.house_number, v.apartment_number
FROM v7_ownership v
JOIN v7_buildings b ON b.building_id = v.building_id
JOIN v7_streets s ON s.street_id = b.street_id
GROUP BY s.street_name, b.house_number, v.apartment_number
HAVING COUNT(*) FILTER (WHERE v.started_on <= CURRENT_DATE
    AND (v.ended_on IS NULL OR v.ended_on > CURRENT_DATE)) = 0
ORDER BY s.street_name, b.house_number, v.apartment_number;

COMMIT;
