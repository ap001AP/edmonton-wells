-- ==============================================================
-- File:    sql/orphans_by_decade.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Current orphan wells by decade drilled, with share of
--          orphans whose drill year is known.
-- ==============================================================

SELECT
  (YEAR(spud_date) // 10) * 10 AS decade,
  COUNT(*) AS orphan_wells,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM wells
WHERE status = 'Orphan'
  AND spud_date IS NOT NULL
GROUP BY decade
ORDER BY decade;