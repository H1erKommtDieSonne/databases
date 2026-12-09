BEGIN;
SET LOCAL search_path TO v7_labs, pg_catalog;

-- Дополнение из ЛР № 3. У собственника ровно один паспорт, требующий замены.
INSERT INTO v7_owners (owner_id, full_name, birth_date, gender)
VALUES (5, 'Кузнецов Алексей Павлович', DATE '1975-06-15', 'M')
ON CONFLICT (owner_id) DO NOTHING;

INSERT INTO v7_documents
    (document_id, owner_id, document_type, document_series, document_number, issued_by, issued_on)
VALUES (5, 5, 'Паспорт', '4500', '100005', 'ОВД города Москвы', DATE '2000-07-01')
ON CONFLICT (document_id) DO NOTHING;

-- 1. Собственность без бывших собственников.
CREATE OR REPLACE VIEW v7_property AS
SELECT v.ownership_id, v.owner_id, o.full_name, o.birth_date, o.gender,
       v.building_id, v.apartment_number, v.ownership_share,
       v.started_on, v.ended_on
FROM v7_ownership v
JOIN v7_owners o ON o.owner_id = v.owner_id
WHERE v.started_on <= CURRENT_DATE
  AND v.ended_on IS NULL;

-- 2. Число различных текущих собственников по каждому дому.
CREATE OR REPLACE VIEW v7_owner_counts AS
SELECT b.building_id, s.street_name, b.house_number,
       COUNT(DISTINCT v.owner_id) AS owner_count
FROM v7_buildings b
JOIN v7_streets s ON s.street_id = b.street_id
LEFT JOIN v7_ownership v ON v.building_id = b.building_id
  AND v.started_on <= CURRENT_DATE
  AND v.ended_on IS NULL
GROUP BY b.building_id, s.street_name, b.house_number;

-- 3. Владельцы единственного документа — паспорта, который пора заменить.
CREATE OR REPLACE VIEW v7_expired_documents AS
SELECT o.owner_id, o.full_name, o.birth_date, o.gender
FROM v7_owners o
WHERE EXISTS (
    SELECT 1
    FROM v7_documents d
    WHERE d.owner_id = o.owner_id
      AND d.document_type = 'Паспорт'
      AND ((CURRENT_DATE >= (o.birth_date + INTERVAL '20 years')::date
            AND d.issued_on < (o.birth_date + INTERVAL '20 years')::date)
        OR (CURRENT_DATE >= (o.birth_date + INTERVAL '45 years')::date
            AND d.issued_on < (o.birth_date + INTERVAL '45 years')::date))
      AND NOT EXISTS (
          SELECT 1
          FROM v7_documents d2
          WHERE d2.owner_id = o.owner_id
            AND d2.document_id <> d.document_id
      )
);

COMMIT;
