-- ==============================================================
-- File:    sql/orphans_recent_share.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Share of current orphan wells drilled in or after a
--          cutoff year (parameter 1), compared with the same share
--          for all wells as a baseline. Wells with no known drill
--          year are excluded from both.
-- ==============================================================

WITH params AS (
  SELECT CAST(? AS INTEGER) AS cutoff
),
known AS (
  SELECT status, YEAR(spud_date) AS spud_year
  FROM wells
  WHERE spud_date IS NOT NULL
)
SELECT
  COUNT(*) FILTER (WHERE k.status = 'Orphan' AND k.spud_year >= p.cutoff) AS orphans_recent,
  COUNT(*) FILTER (WHERE k.status = 'Orphan')                             AS orphans_known,
  ROUND(
    100.0 * COUNT(*) FILTER (WHERE k.status = 'Orphan' AND k.spud_year >= p.cutoff)
      / NULLIF(COUNT(*) FILTER (WHERE k.status = 'Orphan'), 0),
    1
  ) AS pct_orphans_recent,
  ROUND(
    100.0 * COUNT(*) FILTER (WHERE k.spud_year >= p.cutoff) / NULLIF(COUNT(*), 0),
    1
  ) AS pct_all_recent
FROM known AS k
CROSS JOIN params AS p;