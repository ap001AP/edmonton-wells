-- ==============================================================
-- File:    sql/wells_in_city.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Wells inside City of Edmonton limits, by status.
-- ==============================================================

SELECT
  status,
  COUNT(*) AS wells
FROM wells
WHERE in_city
GROUP BY status
ORDER BY wells DESC;