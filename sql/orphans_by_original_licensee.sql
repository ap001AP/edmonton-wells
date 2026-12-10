-- ==============================================================
-- File:    sql/orphans_by_original_licensee.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Current orphan wells by the licensee that left them,
--          with share of all current orphans.
-- ==============================================================

SELECT
  owa_licensee,
  COUNT(*) AS orphan_wells,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orphans
FROM wells
WHERE status = 'Orphan'
GROUP BY owa_licensee
ORDER BY orphan_wells DESC
LIMIT 10;