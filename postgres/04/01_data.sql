BEGIN;
SET LOCAL search_path TO v7_labs, pg_catalog;


CREATE TABLE v7_streets_alt (LIKE v7_streets INCLUDING ALL);


INSERT INTO v7_streets_alt (street_id, street_name)
VALUES (1, 'Ленина'), (2, 'Школьная'), (3, 'Парковая');

SELECT * FROM v7_streets ORDER BY street_id;
SELECT * FROM v7_streets_alt ORDER BY street_id;

COMMIT;
